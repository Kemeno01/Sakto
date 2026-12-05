<p align="center">
  <img src="assets/docs/banner.svg" alt="Sakto — Philippine Peso Budgeting & Bill-Splitting" width="100%" />
</p>

<p align="center">
  <img src="assets/icon/sakto_logo_transparent.png" alt="Sakto Logo" width="84" />
</p>

<p align="center">
  <a href="https://github.com/Kemeno01/Sakto/releases/latest">
    <img src="https://img.shields.io/github/v/release/Kemeno01/Sakto?label=Download%20Latest%20APK&color=7B4DEB&style=for-the-badge&logo=android&logoColor=white" alt="Download Latest APK" />
  </a>
  <img src="https://img.shields.io/badge/Currency-PHP%20%E2%82%B1-D99B00?style=for-the-badge" alt="Currency PHP" />
  <img src="https://img.shields.io/badge/Mode-Offline%20%2B%20Cloud%20Sync-2D1B69?style=for-the-badge" alt="Offline and Cloud Sync" />
</p>

<p align="center">
  <a href="#introduction"><b>Introduction</b></a> &nbsp;·&nbsp;
  <a href="#download--install-android"><b>Download</b></a> &nbsp;·&nbsp;
  <a href="#features"><b>Features</b></a> &nbsp;·&nbsp;
  <a href="#how-to-use-sakto"><b>How to Use</b></a> &nbsp;·&nbsp;
  <a href="#privacy--troubleshooting"><b>FAQ</b></a> &nbsp;·&nbsp;
  <a href="#project-structure"><b>Structure</b></a> &nbsp;·&nbsp;
  <a href="#about-the-team"><b>About the Team</b></a>
</p>

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## Introduction

In Filipino, ***sakto*** means *"exact"* or *"just right"*—and that is the exact feeling this app is designed to bring to your daily finances.

Managing money in the Philippines rarely happens in just one place. Between physical cash in your wallet, transfers on **GCash** and **Maya**, bank balances, recurring monthly bills, grocery runs, and dining out with friends where someone asks *"magkano ambag ko?"*—keeping everything straight quickly gets messy.

**Sakto** brings your daily wallets, tagged shopping lists, AI receipt scanning, and Philippine-ready group bill splitting into one fast, clean, offline-first mobile app—so every peso is accounted for without spreadsheets or mental math.

```mermaid
flowchart LR
    A["1. Set Wallets & Cap<br/>Cash · GCash · Maya · Bank"] --> B["2. Log Expenses<br/>Manual Entry or AI Receipt Scan"]
    B --> C["3. Organize & Split<br/>Tag Budgets · PH SC/PWD Splits"]
    C --> D["4. Save & Track<br/>Analytics · Reminders · Cloud Sync"]
```

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## Download & Install (Android)

Sakto is available as a signed Android APK directly from [**GitHub Releases**](https://github.com/Kemeno01/Sakto/releases/latest).

<table>
  <tr>
    <td align="center" width="25%">
      <b>Step 1</b><br/>
      Open <a href="https://github.com/Kemeno01/Sakto/releases/latest"><b>Latest Release</b></a> on your Android phone.
    </td>
    <td align="center" width="25%">
      <b>Step 2</b><br/>
      Scroll to <b>Assets</b> and tap the latest <code>.apk</code> file (e.g., <code>Sakto-v4.apk</code>).
    </td>
    <td align="center" width="25%">
      <b>Step 3</b><br/>
      Open the downloaded file and allow <b>Install from this source</b> if prompted.
    </td>
    <td align="center" width="25%">
      <b>Step 4</b><br/>
      Tap <b>Install</b>, open <b>Sakto</b>, and start tracking right away.
    </td>
  </tr>
</table>

> [!TIP]
> **Upgrading from an older version?** Download and install the newer APK directly over your existing Sakto app—no need to uninstall first. Your saved data and account stay intact.

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## Features

<table>
  <tr>
    <td valign="top" width="50%">
      <h3>Multi-Wallet Home Dashboard</h3>
      Track separate balances across <b>Cash</b>, <b>GCash</b>, <b>Maya</b>, and <b>Bank</b>. Swipe through past or future days on the interactive <b>date carousel</b>, hide amounts in public with <b>Hide Balances</b>, and get <b>recurring bill reminders</b> right when bills are due.
    </td>
    <td valign="top" width="50%">
      <h3>Smart Lists &amp; Tag Budgets</h3>
      Group expenses into custom <b>tag buckets</b> (like <i>Groceries</i>, <i>Food</i>, or <i>Bills</i>) with individual spending caps, reusable tag templates, live search and sorting, bulk check-all, and swipe-to-delete with instant <b>Undo</b>.
    </td>
  </tr>
  <tr>
    <td valign="top" width="50%">
      <h3>Philippine Bill Splitting</h3>
      Split group bills equally or per item with saved friends and friend photos. Built-in support for <code>₱</code> / <code>%</code> discounts, <b>20% SC/PWD VAT-exempt</b> math, <code>%</code> service charges, counter cash &amp; change tracking, and one-tap shareable summaries with your <b>GCash / Maya</b> details.
    </td>
    <td valign="top" width="50%">
      <h3>AI Receipt Scanner</h3>
      Tap the center <b><code>+</code></b> button to snap a receipt photo or upload one from your gallery. Sakto automatically reads line items, quantities, discounts, and fees so you can review and save them in seconds.
    </td>
  </tr>
  <tr>
    <td valign="top" width="50%">
      <h3>Interactive Analytics &amp; History</h3>
      Switch between <b>Expenses</b> and categorized <b>Income</b> across custom date ranges. Tap interactive bar and donut charts to drill into spending breakdowns, and edit or backdate any past day.
    </td>
    <td valign="top" width="50%">
      <h3>Offline-First + Cloud Sync</h3>
      Start immediately with <b>Offline Mode</b> or sign in with <b>Email &amp; Password</b> or <b>Google</b> to sync across devices. Includes Light &amp; Dark themes, <b>CSV export</b>, and <b>JSON backup &amp; restore</b>.
    </td>
  </tr>
</table>

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## How to Use Sakto

### 1. Sign In or Start Offline
When you launch Sakto, pick the setup that fits you best:
- **Email & Password** — Create a cloud account to sync your data across devices (confirm your email via the verification link after signing up).
- **Continue with Google** — One-tap sign-in with automatic cloud sync.
- **Continue Offline** — Enter your name and start tracking immediately on your device with no account required. You can upgrade to a cloud account anytime from the **Profile Drawer** without losing your local data.

### 2. Set Your Wallets & Spending Cap
1. On the **Home** tab, tap the **Cash / Budget** card or the top **Bell** icon.
2. Enter your available balances for **Cash**, **GCash**, **Maya**, or **Bank**—Sakto totals them automatically into your spending cap.
3. Tap the **eye icon** in the top-right header whenever you want to mask amounts on screen.

### 3. Log Expenses (Manually or with Receipt Scan)
Tap the purple **`+`** button in the center of the bottom bar:
- **Add manually** — Enter the item name, price, quantity, and choose a tag bucket.
- **Scan receipt** — Take a photo or pick a receipt from your gallery, review the detected items/discounts/fees, and save straight into a tag bucket.

### 4. Manage Lists & Save Your Day
1. Open the **Lists** tab to check off paid items, search or sort your list, or swipe left on an item to delete (with an instant **Undo** banner at the top).
2. Tap a tag's budget badge to set a **per-tag spending limit**.
3. Tap **Save list** to record your list to that day's history—you can save multiple lists in a single day, and any unchecked items carry forward automatically at midnight.
4. Swipe the **date carousel** on **Home** to inspect, backdate, or edit earlier days.

### 5. Split a Group Bill
1. Go to the **Split** tab (or tap **Split** inside any tag bucket).
2. Select friends from your saved contacts (or add new names).
3. Choose **Equal** or **By Item**, toggle **20% SC/PWD (VAT-exempt)**, enter any **service charge** or **discount**, and select who paid at the counter.
4. Mark each person as **Paid** (Cash or GCash) as they settle, then tap **Copy / Share Summary** to send a clean breakdown with your GCash/Maya details.

### 6. Track Recurring Bills, Income & Backups
- **Recurring Bills:** Add monthly bills on **Home** to get due reminders and log them into today's expenses with a single tap.
- **Analytics:** Switch between **Expenses** and **Income** on the **Analytics** tab and tap bars or donut slices to inspect category totals.
- **Settings & Backups:** Open the **Profile Drawer** (top-left menu) to switch **Light / Dark mode**, save your **GCash / Maya details**, add friend photos, **Export CSV**, or **Backup / Restore JSON**.

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## Privacy & Troubleshooting

> [!NOTE]
> **Your data stays yours.** Sakto works completely offline out of the box. Cloud sync is optional, and you can export **CSV**, back up/restore **JSON**, or delete your account anytime inside **Profile Drawer → Settings**.

<details>
  <summary><b>Android Play Protect says "Blocked" or "App not installed"</b></summary>
  <br/>
  Because Sakto is distributed directly via GitHub Releases rather than the Google Play Store, Android may show a standard unknown-source prompt. Enable <b>Allow from this source</b> for your browser or file manager, and if Play Protect prompts you, tap <b>More details → Install anyway</b>.
</details>

<details>
  <summary><b>I signed up with email but didn't receive the confirmation link</b></summary>
  <br/>
  Check your <b>Spam / Junk</b> folder first. If it hasn't arrived, tap <b>Resend confirmation email</b> directly on the sign-in screen.
</details>

<details>
  <summary><b>Will updating to a newer APK erase my saved expenses?</b></summary>
  <br/>
  No. Install the newer APK directly on top of your existing Sakto installation—do not uninstall first—and all your local lists, wallets, and history will remain intact.
</details>

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## Project Structure

A quick look at how Sakto is organized under the hood:

```text
Sakto/
├── assets/
│   ├── fonts/                   # Bundled Poppins font family
│   ├── icon/                    # App icon, transparent logo & gold wordmark
│   └── docs/                    # README banner and divider graphics
├── lib/
│   ├── main.dart                # App entry point, Shell navigation & flush bottom bar
│   ├── splash.dart              # Launch splash, interactive Sakto hand rig & auth reveal
│   ├── theme.dart               # Light/Dark tokens, motion primitives, dialogs & top banners
│   ├── models.dart              # Data models (Item, SplitCfg, Income, HistDay, RecurringBill)
│   ├── app_state.dart           # App state, midnight rollover & Supabase cloud sync
│   ├── storage.dart             # Partitioned local storage (v2) & offline migration
│   ├── auth.dart                # Landing page, Email/Password & Google auth, password recovery
│   ├── home_tab.dart            # Home dashboard, date carousel, wallets, buckets & bills
│   ├── lists_tab.dart           # Expense lists, search/sort, tag budgets & DayPage history
│   ├── split_tab.dart           # PH bill splitter (SC/PWD, service charge & shareable summaries)
│   ├── analytics_tab.dart       # Interactive expense/income bar & donut charts
│   ├── scanner.dart             # AI receipt scanner UI & OCR integration
│   ├── drawer.dart              # Profile drawer, settings, CSV export & JSON backup/restore
│   ├── notifications.dart       # Local recurring bill reminder notifications
│   ├── supabase_config.dart     # Supabase endpoint & mobile deep-link configuration
│   └── ai_config.dart           # Receipt scanner routing configuration
├── supabase/
│   ├── schema.sql               # Database tables & Row-Level Security (RLS) policies
│   └── functions/               # Server-side Edge Functions (scan-receipt, delete-account)
└── test/
    └── widget_test.dart         # Automated widget & integration test suite (24 tests)
```

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

## About the Team

Sakto is built with care by a dedicated three-person team focused on making everyday Filipino budgeting simple, accurate, and enjoyable to use.

<table>
  <tr>
    <td align="center" valign="top" width="33%">
      <img src="https://img.shields.io/badge/LEAD%20DEVELOPER-7B4DEB?style=for-the-badge" alt="Lead Developer" /><br/><br/>
      <b>Jimuel Perez</b><br/>
      <sub>Core Architecture, Coding, and Implementation</sub>
    </td>
    <td align="center" valign="top" width="33%">
      <img src="https://img.shields.io/badge/DOCUMENTATION-D99B00?style=for-the-badge" alt="Documentation" /><br/><br/>
      <b>John Danver Manalo</b><br/>
      <sub>Documentation &amp; Setup Support</sub>
    </td>
    <td align="center" valign="top" width="33%">
      <img src="https://img.shields.io/badge/QUALITY%20ASSURANCE-14683A?style=for-the-badge" alt="Quality Assurance" /><br/><br/>
      <b>Myke Angelo Tosino</b><br/>
      <sub>Quality Assurance (QA) &amp; Bug Testing</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="assets/docs/divider.svg" alt="" width="100%" />
</p>

<p align="center">
  <sub>Made for everyday Philippine Peso budgeting · <a href="https://github.com/Kemeno01/Sakto/releases/latest">Download Sakto for Android</a></sub>
</p>
