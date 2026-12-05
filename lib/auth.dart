part of 'main.dart';

bool _sbOk = false;
bool _sbListenerAttached = false;
String? _authBusyUid;
SupabaseClient? get sb => _sbOk ? Supabase.instance.client : null;

Future<void> initAuth() async {
  if (!supabaseReady) return;
  try {
    if (!_sbOk) {
      await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseAnonKey);
      _sbOk = true;
    }
    if (!_sbListenerAttached) {
      _sbListenerAttached = true;
      sb!.auth.onAuthStateChange.listen((data) {
        final u = data.session?.user;
        if (data.event == AuthChangeEvent.passwordRecovery) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = navKey.currentContext ?? shellCtx;
            if (ctx != null && ctx.mounted) {
              showSheet(ctx, const NewPasswordSheet(isRecovery: true));
            }
          });
          return;
        }
        if (u == null) return;
        if (data.event == AuthChangeEvent.signedIn || (data.event == AuthChangeEvent.initialSession && !app.signedIn)) {
          _onAuthUser(u);
        }
      });
    }
  } catch (e) {
    debugPrint('Supabase init failed: $e');
  }
}

Future<SupabaseClient?> _ensureSupabase() async {
  if (!_sbOk) await initAuth();
  return sb;
}

const _migrationKey = 'sakto-pending-local-migration-v1';

Future<void> _onAuthUser(User u) async {
  if (_authBusyUid == u.id) return;
  _authBusyUid = u.id;
  try {
    final m = u.userMetadata ?? {};
    final provider = (u.appMetadata['provider'] as String?) ?? 'email';
    final mode = provider == 'google' ? 'google' : 'email';
    final displayName = (m['full_name'] ?? m['name'] ?? u.email?.split('@').first ?? 'Friend').toString();

    Map<String, dynamic>? localSnapshot;
    if (app.authMode == 'local' && app.hasData) {
      localSnapshot = app.toJson();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingRaw = prefs.getString(_migrationKey);
      if (pendingRaw != null) {
        localSnapshot ??= jsonDecode(pendingRaw) as Map<String, dynamic>;
        await prefs.remove(_migrationKey);
      }
    } catch (_) {}

    final keep = app.isCloudAuth && app.userEmail == u.email && app.userName != null;
    final wasIn = app.signedIn && app.isCloudAuth;
    Future<void> applyProfile() async {
      await app.setProfile(
          id: mode == 'google' ? 'google_${u.id}' : 'email_${u.id}',
          name: keep ? app.userName! : displayName,
          email: u.email,
          avatar: (m['avatar_url'] ?? m['picture']) as String?,
          mode: mode);
      var migrated = false;
      if (localSnapshot != null) {
        migrated = await app.mergeDataMap(localSnapshot);
      }
      syncProfile();
      if (!wasIn) {
        toast(migrated ? 'Signed in & migrated your offline data!' : 'Signed in as ${app.userName}');
      }
    }
    if (!app.signedIn) {
      await playAuthReveal(applyProfile);
    } else {
      await applyProfile();
    }
  } finally {
    _authBusyUid = null;
  }
}

Future<void> syncProfile() async {
  final c = sb, u = c?.auth.currentUser;
  if (c == null || u == null || !app.isCloudAuth) return;
  try {
    await c.from('profiles').upsert({
      'id': u.id, 'full_name': app.userName, 'email': u.email, 'avatar_url': app.avatarUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  } catch (e) {
    debugPrint('Profile sync failed: $e');
  }
}

class CloudSnapshot {
  final Map<String, dynamic> data;
  final DateTime? updatedAt;
  const CloudSnapshot(this.data, this.updatedAt);
}

Future<bool> syncCloudData(Map<String, dynamic> data, String updatedAtIso) async {
  final c = sb, u = c?.auth.currentUser;
  if (c == null || u == null || !app.isCloudAuth) return false;
  try {
    await c.from('user_data').upsert({
      'id': u.id,
      'data': data,
      'updated_at': updatedAtIso,
    });
    return true;
  } catch (e) {
    debugPrint('Cloud data sync failed: $e');
    return false;
  }
}

Future<CloudSnapshot?> fetchCloudData() async {
  final c = sb, u = c?.auth.currentUser;
  if (c == null || u == null) return null;
  try {
    final row = await c.from('user_data').select('data, updated_at').eq('id', u.id).maybeSingle();
    final d = row?['data'];
    if (d is! Map<String, dynamic>) return null;
    final ts = DateTime.tryParse((row?['updated_at'] as String?) ?? '') ?? DateTime.tryParse((d['updatedAt'] as String?) ?? '');
    return CloudSnapshot(d, ts);
  } catch (e) {
    debugPrint('Cloud data fetch failed: $e');
    return null;
  }
}

Future<bool> deleteCloudAccount() async {
  final c = sb, u = c?.auth.currentUser;
  if (c == null || u == null) return true;
  var ok = true;
  try {
    await c.from('user_data').delete().eq('id', u.id);
    await c.from('profiles').delete().eq('id', u.id);
  } catch (e) {
    debugPrint('Cloud table deletion failed: $e');
    ok = false;
  }
  try {
    await c.functions.invoke('delete-account');
  } catch (e) {
    // Edge Function may not be deployed yet; user_data & profiles were already deleted via RLS.
    debugPrint('delete-account edge function skipped: $e');
  }
  return ok;
}

String _friendlyAuthError(Object e, String fallback) {
  final raw = e is AuthException ? e.message : e.toString();
  final low = raw.toLowerCase();
  if (low.contains('invalid login credentials')) return 'Incorrect email or password.';
  if (low.contains('email not confirmed')) return 'Please confirm your email first, or tap Resend below.';
  if (low.contains('already registered') || low.contains('already exists')) return 'An account with this email already exists. Try signing in.';
  if (low.contains('rate limit') || low.contains('for security purposes')) return 'Too many attempts. Please wait a minute and try again.';
  if (low.contains('socketexception') || low.contains('failed host lookup') || low.contains('clientexception')) {
    return 'No internet connection. Check your Wi-Fi or data.';
  }
  if (e is AuthException && e.message.trim().isNotEmpty) return e.message.trim();
  return fallback;
}

Future<void> signInWithGoogle() async {
  final c = await _ensureSupabase();
  if (c == null) {
    toast('Google sign-in is unavailable. Check your connection.');
    return;
  }
  if (app.authMode == 'local' && app.hasData) {
    try {
      await (await SharedPreferences.getInstance()).setString(_migrationKey, jsonEncode(app.toJson()));
    } catch (_) {}
  }
  try {
    await c.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : authRedirect,
      queryParams: const {'prompt': 'select_account'},
    );
  } catch (e) {
    debugPrint('Google sign-in failed: $e');
    toast(_friendlyAuthError(e, 'Google sign-in failed. Check your connection.'));
  }
}

Future<({String? error, bool unconfirmed})> signInWithEmail(String email, String password) async {
  final c = await _ensureSupabase();
  if (c == null) return (error: 'No internet connection. Check your Wi-Fi or data.', unconfirmed: false);
  try {
    final res = await c.auth.signInWithPassword(email: email.trim(), password: password);
    if (res.user != null) {
      await _onAuthUser(res.user!);
      return (error: null, unconfirmed: false);
    }
    return (error: 'Could not sign in. Try again.', unconfirmed: false);
  } on AuthException catch (e) {
    final unconf = e.message.toLowerCase().contains('email not confirmed');
    return (error: _friendlyAuthError(e, 'Sign-in failed.'), unconfirmed: unconf);
  } catch (e) {
    debugPrint('Email sign-in failed: $e');
    return (error: _friendlyAuthError(e, 'Sign-in failed. Check your connection.'), unconfirmed: false);
  }
}

Future<({String? error, bool needsConfirm})> signUpWithEmail(String name, String email, String password) async {
  final c = await _ensureSupabase();
  if (c == null) return (error: 'No internet connection. Check your Wi-Fi or data.', needsConfirm: false);
  try {
    final res = await c.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim()},
      emailRedirectTo: kIsWeb ? null : authRedirect,
    );
    if (res.session != null && res.user != null) {
      await _onAuthUser(res.user!);
      return (error: null, needsConfirm: false);
    }
    if (res.user != null) {
      // Supabase returns empty identities when the email is already registered (when email confirm is on).
      if (res.user!.identities != null && res.user!.identities!.isEmpty) {
        return (error: 'An account with this email already exists. Try signing in.', needsConfirm: false);
      }
      return (error: null, needsConfirm: true);
    }
    return (error: 'Could not create account. Try again.', needsConfirm: false);
  } on AuthException catch (e) {
    return (error: _friendlyAuthError(e, 'Could not create account.'), needsConfirm: false);
  } catch (e) {
    debugPrint('Email sign-up failed: $e');
    return (error: _friendlyAuthError(e, 'Sign-up failed. Check your connection.'), needsConfirm: false);
  }
}

Future<String?> resendConfirmationEmail(String email) async {
  final c = await _ensureSupabase();
  if (c == null) return 'No internet connection.';
  try {
    await c.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: kIsWeb ? null : authRedirect,
    );
    return null;
  } catch (e) {
    debugPrint('Resend confirmation failed: $e');
    return _friendlyAuthError(e, 'Could not resend confirmation email.');
  }
}

Future<String?> sendPasswordReset(String email) async {
  final c = await _ensureSupabase();
  if (c == null) return 'No internet connection.';
  try {
    await c.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: kIsWeb ? null : authRedirect,
    );
    return null;
  } catch (e) {
    debugPrint('Password reset failed: $e');
    return _friendlyAuthError(e, 'Could not send reset email.');
  }
}

Future<String?> updateAccountPassword(String newPassword) async {
  final c = await _ensureSupabase();
  if (c == null) return 'No internet connection.';
  try {
    await c.auth.updateUser(UserAttributes(password: newPassword));
    final u = c.auth.currentUser;
    if (u != null && !app.signedIn) {
      await _onAuthUser(u);
    }
    return null;
  } catch (e) {
    debugPrint('Update password failed: $e');
    return _friendlyAuthError(e, 'Could not update password.');
  }
}

Future<void> signOut({bool erase = false}) async {
  if (erase && app.isCloudAuth) {
    await deleteCloudAccount();
  }
  try { await sb?.auth.signOut(); } catch (_) {}
  navKey.currentState?.popUntil((r) => r.isFirst);
  await app.clearProfile(erase: erase);
}

Future<void> deleteAccountAndSignOut() async {
  final ok = await deleteCloudAccount();
  try { await sb?.auth.signOut(); } catch (_) {}
  navKey.currentState?.popUntil((r) => r.isFirst);
  await app.clearProfile(erase: true);
  toast(ok ? 'Account and cloud data deleted' : 'Local data erased; check connection for cloud');
}

Widget userAvatar(double z) {
  final bytes = app.personPhotoBytes('Me');
  final url = app.avatarUrl;
  final fallback = Icon(Icons.person_rounded, size: z * 0.56, color: kMut);
  Widget child;
  if (bytes != null) {
    child = Image.memory(bytes, width: z, height: z, fit: BoxFit.cover, gaplessPlayback: true);
  } else if (url != null) {
    child = Image.network(url, width: z, height: z, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
  } else {
    child = fallback;
  }
  return Container(
      width: z, height: z, alignment: Alignment.center, clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: Color(0xFFE9E7F0), shape: BoxShape.circle),
      child: child);
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app,
      builder: (_, _) => app.signedIn ? const Shell() : const LandingPage());
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});
  @override
  State<LandingPage> createState() => _LandingState();
}

class _LandingState extends State<LandingPage> {
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  final nameF = FocusNode();
  final emailF = FocusNode();
  final passF = FocusNode();
  final confirmF = FocusNode();
  bool isSignUp = false;
  bool hidePass = true;
  bool hideConfirm = true;
  bool busy = false;
  bool googleBusy = false;
  bool showResend = false;
  bool resending = false;
  String? formError;
  String? infoBanner;
  HandMood handMood = HandMood.idle;
  int handCount = 0;
  int keystrokeSeq = 0;

  @override
  void initState() {
    super.initState();
    for (final f in [nameF, emailF, passF, confirmF]) {
      f.addListener(_syncHandMood);
    }
    _landingDoneTrigger = _playDoneGesture;
  }

  void _syncHandMood() {
    if (!mounted || handMood == HandMood.done) return;
    HandMood next = HandMood.idle;
    int cnt = handCount;
    if (passF.hasFocus || confirmF.hasFocus) {
      next = HandMood.password;
    } else if (nameF.hasFocus) {
      next = HandMood.counting;
      cnt = nameC.text.length;
    } else if (emailF.hasFocus) {
      next = HandMood.counting;
      cnt = emailC.text.length;
    }
    if (next != handMood || cnt != handCount) {
      setState(() {
        handMood = next;
        handCount = cnt;
      });
    }
  }

  Future<void> _playDoneGesture() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(() {
      handMood = HandMood.done;
      keystrokeSeq++;
    });
    await Future<void>.delayed(const Duration(milliseconds: 780));
  }

  @override
  void dispose() {
    if (_landingDoneTrigger == _playDoneGesture) _landingDoneTrigger = null;
    for (final f in [nameF, emailF, passF, confirmF]) {
      f.removeListener(_syncHandMood);
      f.dispose();
    }
    nameC.dispose();
    emailC.dispose();
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  bool _validEmail(String s) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s.trim());

  Future<void> _submitAuth() async {
    FocusScope.of(context).unfocus();
    setState(() {
      formError = null;
      infoBanner = null;
      showResend = false;
    });
    final email = emailC.text.trim();
    final pass = passC.text;

    if (isSignUp) {
      final name = nameC.text.trim();
      if (name.isEmpty) { setState(() => formError = 'Enter your name'); return; }
      if (!_validEmail(email)) { setState(() => formError = 'Enter a valid email address'); return; }
      if (pass.length < 6) { setState(() => formError = 'Password must be at least 6 characters'); return; }
      if (pass != confirmC.text) { setState(() => formError = 'Passwords do not match'); return; }

      setState(() => busy = true);
      final res = await signUpWithEmail(name, email, pass);
      if (!mounted) return;
      setState(() => busy = false);
      if (res.error != null) {
        setState(() => formError = res.error);
      } else if (res.needsConfirm) {
        setState(() {
          isSignUp = false;
          passC.clear();
          confirmC.clear();
          showResend = true;
          infoBanner = 'Confirmation link sent to $email. Tap the link in your email, then sign in.';
        });
      }
      return;
    }

    if (!_validEmail(email)) { setState(() => formError = 'Enter a valid email address'); return; }
    if (pass.isEmpty) { setState(() => formError = 'Enter your password'); return; }

    setState(() => busy = true);
    final res = await signInWithEmail(email, pass);
    if (!mounted) return;
    setState(() => busy = false);
    if (res.error != null) {
      setState(() {
        formError = res.error;
        showResend = res.unconfirmed;
      });
    }
  }

  Future<void> _resendConfirmation() async {
    final email = emailC.text.trim();
    if (!_validEmail(email)) { toast('Enter your email address first'); return; }
    setState(() => resending = true);
    final err = await resendConfirmationEmail(email);
    if (!mounted) return;
    setState(() => resending = false);
    if (err != null) {
      setState(() => formError = err);
    } else {
      setState(() {
        formError = null;
        infoBanner = 'Confirmation email resent to $email.';
      });
      toast('Confirmation email sent');
    }
  }

  Future<void> _forgotPassword() async {
    FocusScope.of(context).unfocus();
    final target = await showAnimDialog<String>(
        context: context,
        builder: (_) => _ResetPasswordDialog(initialEmail: emailC.text.trim()));
    if (!mounted || target == null || target.isEmpty) return;
    if (!_validEmail(target)) { toast('Enter a valid email address'); return; }
    final err = await sendPasswordReset(target);
    toast(err ?? 'Password reset link sent to $target');
  }

  Future<void> _goGoogle() async {
    setState(() => googleBusy = true);
    await signInWithGoogle();
    if (mounted) setState(() => googleBusy = false);
  }

  void _openOfflineSheet() {
    FocusScope.of(context).unfocus();
    showSheet(context, const _OfflineNameSheet());
  }

  InputDecoration _fieldDeco(String hint, IconData icon, {Widget? suffix}) => InputDecoration(
      hintText: hint,
      hintStyle: ts(14, c: kMut),
      prefixIcon: Icon(icon, size: 19, color: kMut),
      suffixIcon: suffix,
      filled: true,
      fillColor: kBg,
      counterText: '',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: kLn)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: kLn)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: kPr, width: 1.6)));

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final kbOpen = mq.viewInsets.bottom > 80;
    final logoSize = kbOpen ? 104.0 : (isSignUp ? 136.0 : 182.0);
    final ringSize = kbOpen ? 138.0 : (isSignUp ? 174.0 : 232.0);

    return Scaffold(
        backgroundColor: const Color(0xFF0E0A1D),
        body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Stack(children: [
          const Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.58],
                          colors: [Color(0xFF0E0A1D), Color(0xFF2B175A)])))),
          Positioned.fill(
              child: CustomPaint(
                  painter: _BlueprintGridPainter(opacity: 0.85, lineColor: Colors.white))),
          LayoutBuilder(
              builder: (_, box) => SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        SafeArea(
                            bottom: false,
                            child: AnimatedContainer(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                                padding: EdgeInsets.symmetric(vertical: kbOpen ? 10 : (isSignUp ? 14 : 26)),
                                alignment: Alignment.center,
                                child: Stack(alignment: Alignment.center, children: [
                                  AnimatedContainer(
                                      duration: const Duration(milliseconds: 280),
                                      curve: Curves.easeOutCubic,
                                      width: ringSize,
                                      height: ringSize,
                                      child: CustomPaint(painter: _GuideRingsPainter(opacity: 0.9, progress: 1.0))),
                                  AnimatedSaktoLogo(
                                      size: logoSize,
                                      mood: handMood,
                                      count: handCount,
                                      keystrokeSeq: keystrokeSeq),
                                ]))),
                        FadeSlideIn(
                            delayMs: 120,
                            durationMs: 400,
                            offsetY: 36,
                            startScale: 1.0,
                            child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.fromLTRB(22, 22, 22, 20 + mq.padding.bottom),
                                decoration: BoxDecoration(
                                  color: kCard,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                                  boxShadow: [
                                    BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 28, offset: const Offset(0, -6)),
                                  ],
                                ),
                                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  SlidingSegment<bool>(
                                      items: const [(false, 'Sign in'), (true, 'Create account')],
                                      value: isSignUp,
                                      height: 40,
                                      radius: 14,
                                      fontSize: 13,
                                      onChanged: (v) {
                                        FocusScope.of(context).unfocus();
                                        setState(() {
                                          isSignUp = v;
                                          formError = null;
                                          infoBanner = null;
                                          showResend = false;
                                        });
                                      }),
                                  gap(16),
                                  AnimatedSize(
                                      duration: const Duration(milliseconds: 260),
                                      curve: Curves.easeOutCubic,
                                      alignment: Alignment.topCenter,
                                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        if (isSignUp) ...[
                                          TextField(
                                              key: const ValueKey('auth-name'),
                                              controller: nameC,
                                              focusNode: nameF,
                                              maxLength: 32,
                                              textCapitalization: TextCapitalization.words,
                                              textInputAction: TextInputAction.next,
                                              style: ts(14, w: FontWeight.w500),
                                              onChanged: (v) => setState(() {
                                                if (formError != null) formError = null;
                                                handMood = HandMood.counting;
                                                handCount = v.length;
                                                keystrokeSeq++;
                                              }),
                                              decoration: _fieldDeco('Full name', Icons.person_outline_rounded)),
                                          gap(10),
                                        ],
                                        TextField(
                                            key: const ValueKey('auth-email'),
                                            controller: emailC,
                                            focusNode: emailF,
                                            keyboardType: TextInputType.emailAddress,
                                            autocorrect: false,
                                            textInputAction: TextInputAction.next,
                                            style: ts(14, w: FontWeight.w500),
                                            onChanged: (v) => setState(() {
                                              if (formError != null) formError = null;
                                              handMood = HandMood.counting;
                                              handCount = v.length;
                                              keystrokeSeq++;
                                            }),
                                            decoration: _fieldDeco('Email address', Icons.mail_outline_rounded)),
                                        gap(10),
                                        TextField(
                                            key: const ValueKey('auth-pass'),
                                            controller: passC,
                                            focusNode: passF,
                                            obscureText: hidePass,
                                            textInputAction: isSignUp ? TextInputAction.next : TextInputAction.done,
                                            style: ts(14, w: FontWeight.w500),
                                            onChanged: (_) => setState(() {
                                              if (formError != null) formError = null;
                                              handMood = HandMood.password;
                                              keystrokeSeq++;
                                            }),
                                            onSubmitted: (_) { if (!isSignUp) _submitAuth(); },
                                            decoration: _fieldDeco(
                                                'Password',
                                                Icons.lock_outline_rounded,
                                                suffix: IconButton(
                                                    onPressed: () => setState(() => hidePass = !hidePass),
                                                    icon: Icon(hidePass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: kMut)))),
                                        if (isSignUp) ...[
                                          gap(10),
                                          TextField(
                                              key: const ValueKey('auth-confirm'),
                                              controller: confirmC,
                                              focusNode: confirmF,
                                              obscureText: hideConfirm,
                                              textInputAction: TextInputAction.done,
                                              style: ts(14, w: FontWeight.w500),
                                              onChanged: (_) => setState(() {
                                                if (formError != null) formError = null;
                                                handMood = HandMood.password;
                                                keystrokeSeq++;
                                              }),
                                              onSubmitted: (_) => _submitAuth(),
                                              decoration: _fieldDeco(
                                                  'Confirm password',
                                                  Icons.lock_outline_rounded,
                                                  suffix: IconButton(
                                                      onPressed: () => setState(() => hideConfirm = !hideConfirm),
                                                      icon: Icon(hideConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: kMut)))),
                                        ] else ...[
                                          Align(
                                              alignment: Alignment.centerRight,
                                              child: TextButton(
                                                  onPressed: _forgotPassword,
                                                  style: TextButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                                  child: Text('Forgot password?', style: ts(12, w: w6, c: kPrText)))),
                                        ],
                                        if (infoBanner != null) ...[
                                          gap(8),
                                          Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                              decoration: BoxDecoration(color: kSel, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLn)),
                                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                                Icon(Icons.mark_email_read_outlined, size: 16, color: kPrText),
                                                const SizedBox(width: 8),
                                                Expanded(child: Text(infoBanner!, style: ts(12, w: FontWeight.w500, c: kInk))),
                                              ])),
                                        ],
                                        if (formError != null) ...[
                                          gap(8),
                                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Icons.error_outline_rounded, size: 15, color: kWr)),
                                            const SizedBox(width: 6),
                                            Expanded(child: Text(formError!, style: ts(12, w: w6, c: kWr))),
                                          ]),
                                        ],
                                        if (showResend) ...[
                                          gap(4),
                                          Align(
                                              alignment: Alignment.centerLeft,
                                              child: TextButton(
                                                  onPressed: resending ? null : _resendConfirmation,
                                                  style: TextButton.styleFrom(
                                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                                  child: Text(resending ? 'Sending...' : 'Resend confirmation email', style: ts(12, w: w6, c: kPrText)))),
                                        ],
                                      ])),
                                  gap(14),
                                  MorphAuthButton(
                                      label: isSignUp ? 'Create account' : 'Sign in',
                                      loading: busy,
                                      onTap: _submitAuth),
                                  gap(16),
                                  Row(children: [
                                    Expanded(child: Divider(color: kLn, thickness: 1)),
                                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('or', style: ts(11, w: FontWeight.w500, c: kMut))),
                                    Expanded(child: Divider(color: kLn, thickness: 1)),
                                  ]),
                                  gap(14),
                                  Row(children: [
                                    Expanded(
                                        child: LayoutBuilder(
                                            builder: (bctx, bbox) => Center(
                                                child: ScaleTap(
                                                    scale: 0.96,
                                                    haptic: true,
                                                    onTap: googleBusy
                                                        ? null
                                                        : () {
                                                            final rb = bctx.findRenderObject() as RenderBox?;
                                                            if (rb != null && rb.hasSize) {
                                                              _lastAuthOrigin = rb.localToGlobal(rb.size.center(Offset.zero));
                                                            }
                                                            _goGoogle();
                                                          },
                                                    child: AnimatedContainer(
                                                        duration: const Duration(milliseconds: 280),
                                                        curve: Curves.easeOutCubic,
                                                        width: googleBusy ? 48 : bbox.maxWidth,
                                                        height: 48,
                                                        alignment: Alignment.center,
                                                        decoration: BoxDecoration(
                                                          color: googleBusy ? kPr : kBg,
                                                          borderRadius: BorderRadius.circular(googleBusy ? 24 : 14),
                                                          border: Border.all(color: googleBusy ? kPr : kLn, width: 1.2),
                                                        ),
                                                        child: AnimatedSwitcher(
                                                            duration: const Duration(milliseconds: 180),
                                                            child: googleBusy
                                                                ? const SizedBox(
                                                                    key: ValueKey('gspin'),
                                                                    width: 20,
                                                                    height: 20,
                                                                    child: CircularProgressIndicator(strokeWidth: 2.3, color: Colors.white))
                                                                : Row(key: const ValueKey('glabel'), mainAxisAlignment: MainAxisAlignment.center, children: [
                                                              Container(
                                                                  width: 22, height: 22, alignment: Alignment.center,
                                                                  decoration: BoxDecoration(color: kCard, shape: BoxShape.circle, border: Border.all(color: kLn)),
                                                                  child: Text('G', style: ts(13, w: FontWeight.w800, c: const Color(0xFF4285F4)))),
                                                              const SizedBox(width: 8),
                                                              Text('Google', style: ts(13, w: w6, c: kInk)),
                                                            ]))))))),
                                    const SizedBox(width: 10),
                                    Expanded(
                                        child: ScaleTap(
                                            scale: 0.96,
                                            haptic: true,
                                            onTap: _openOfflineSheet,
                                            child: Container(
                                                height: 48,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: kBg,
                                                  borderRadius: BorderRadius.circular(14),
                                                  border: Border.all(color: kLn, width: 1.2),
                                                ),
                                                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                                  Icon(Icons.phone_android_rounded, size: 16, color: kMut),
                                                  const SizedBox(width: 6),
                                                  Flexible(child: Text('Continue offline', style: ts(13, w: w6, c: kInk), overflow: TextOverflow.ellipsis)),
                                                ])))),
                                  ]),
                                ]))),
                      ])))),
        ])));
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ResetPasswordDialog({required this.initialEmail});
  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final ctrl = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
      backgroundColor: kCard,
      title: Text('Reset password', style: ts(18, w: w7)),
      content: TextField(
          controller: ctrl,
          autofocus: widget.initialEmail.isEmpty,
          keyboardType: TextInputType.emailAddress,
          decoration: deco('Email address'),
          onSubmitted: (_) => Navigator.pop(context, ctrl.text.trim())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kPr),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Send link')),
      ]);
}

class _OfflineNameSheet extends StatefulWidget {
  const _OfflineNameSheet();
  @override
  State<_OfflineNameSheet> createState() => _OfflineNameState();
}

class _OfflineNameState extends State<_OfflineNameSheet> {
  final c = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final n = c.text.trim();
    if (n.isEmpty) { toast('Type your name first'); return; }
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 340));
    if (!mounted) return;
    final origin = _lastAuthOrigin;
    Navigator.pop(context);
    await playAuthReveal(
      () => app.setProfile(id: 'local_${n.toLowerCase()}', name: n, mode: 'local'),
      origin: origin,
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text('Continue offline', style: ts(20, w: w7)),
      closeBtn(context),
    ]),
    label('What should we call you?'),
    TextField(
        controller: c,
        autofocus: true,
        maxLength: 24,
        textCapitalization: TextCapitalization.words,
        decoration: deco('e.g. Juan'),
        onSubmitted: (_) => _go()),
    gap(14),
    MorphAuthButton(label: 'Continue', loading: busy, onTap: _go),
  ]);
}

class NewPasswordSheet extends StatefulWidget {
  final bool isRecovery;
  const NewPasswordSheet({super.key, this.isRecovery = false});
  @override
  State<NewPasswordSheet> createState() => _NewPasswordState();
}

class _NewPasswordState extends State<NewPasswordSheet> {
  final passC = TextEditingController();
  final confirmC = TextEditingController();
  bool hide1 = true, hide2 = true, busy = false;
  String? err;

  @override
  void dispose() {
    passC.dispose();
    confirmC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => err = null);
    if (passC.text.length < 6) { setState(() => err = 'Password must be at least 6 characters'); return; }
    if (passC.text != confirmC.text) { setState(() => err = 'Passwords do not match'); return; }
    setState(() => busy = true);
    final res = await updateAccountPassword(passC.text);
    if (!mounted) return;
    setState(() => busy = false);
    if (res != null) {
      setState(() => err = res);
      return;
    }
    Navigator.pop(context);
    toast('Password updated');
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(widget.isRecovery ? 'Set new password' : 'Change password', style: ts(20, w: w7)),
      closeBtn(context),
    ]),
    label('New password'),
    TextField(
        controller: passC,
        obscureText: hide1,
        autofocus: true,
        decoration: deco('At least 6 characters').copyWith(
            suffixIcon: IconButton(
                onPressed: () => setState(() => hide1 = !hide1),
                icon: Icon(hide1 ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: kMut)))),
    label('Confirm new password'),
    TextField(
        controller: confirmC,
        obscureText: hide2,
        onSubmitted: (_) => _save(),
        decoration: deco('Re-enter password').copyWith(
            suffixIcon: IconButton(
                onPressed: () => setState(() => hide2 = !hide2),
                icon: Icon(hide2 ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18, color: kMut)))),
    if (err != null) ...[
      gap(8),
      Text(err!, style: ts(12, w: w6, c: kWr)),
    ],
    gap(14),
    bigBtn(busy ? 'Saving...' : 'Save password', busy ? () {} : _save),
  ]);
}
