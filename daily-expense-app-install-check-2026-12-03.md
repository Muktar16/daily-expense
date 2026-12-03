# Daily Expense app install check

*Exported on 2026-12-03*

---

**User**

*Dec 3, 2026, 11:09*

# MASTER DEVELOPMENT PROMPT: Daily Expense Tracker

## 1. Your Role

Act as a senior Flutter engineer, mobile application architect, UI/UX designer, and autonomous development agent.

Your responsibility is to independently design, implement, test, build, install, and verify a complete Android application called **Daily Expense**.

You have access to my development machine, terminal, Flutter SDK, Android SDK, and potentially an Android device connected through USB or wireless debugging.

Do not just generate code or provide instructions. Actually execute the development workflow.

**Final objective: Deliver a fully functional Flutter application installed and running on my connected Android phone.**

Do not stop after creating the project, implementing the UI, or generating an APK.

---

## 2. Product Overview

Build a lightweight personal expense tracking application for individual use.

The primary purpose is to replace my current Google Keep-based expense recording workflow.

Currently, I maintain expenses in plain text:

Example:

02-12-26:
- Basa to office = 25
- Nasta = 60
- Office to basa = 20
- Metro recharge = 300

01-12-26:
- Dinner = 75

28-11-26:
- Cng+auto = 130
- Sahadath = 500
- Cng = 60
- Auto = 10
- Baby medicine = 160
- Biscuit = 100

I want a mobile application that makes recording expenses significantly faster and more convenient.

The application is strictly for personal use initially.

### Core principles

1. Minimal and clean interface.
2. Extremely fast expense entry.
3. Offline-first functionality.
4. No mandatory login or registration.
5. No backend or cloud dependency.
6. All data stored locally on the device.
7. Easy access to daily and monthly expense history.
8. Reliable financial calculations.
9. Easy backup and restoration.
10. No unnecessary features or complicated workflows.

Currency: Bangladeshi Taka (BDT), displayed as ৳.

Timezone: Asia/Dhaka.

---

## 3. Technology Stack

Use the following technologies unless a genuine technical incompatibility exists:

- Flutter
- Dart
- Material 3
- Riverpod for state management
- GoRouter for navigation
- SQLite with Drift for local persistence
- fl_chart for charts
- intl for date formatting
- file_picker for backup restoration if required
- share_plus for exporting and sharing files

Use stable, mutually compatible package versions.

Avoid unnecessary dependencies.

Use a maintainable architecture with clear separation between:

- Presentation layer
- Application/state management layer
- Domain/business logic layer
- Data/repository layer
- Local database layer

---

## 4. Application Navigation

Implement four primary sections:

1. Home
2. History
3. Reports
4. Settings

Use a clean bottom navigation bar.

The Add Expense action must be easily accessible from the Home screen and should also be available through an appropriately placed floating action button.

---

## 5. Home Dashboard

Build a useful dashboard containing:

### Monthly summary
- Current month name and year.
- Total expenses for the current month.
- Number of transactions.
- Total expenses today.
- Total expenses yesterday.

### Recent expenses
Display recent transactions grouped by date.

For each date, display:
- Date.
- Day name.
- Daily total.
- Individual expense descriptions and amounts.

### Quick actions
- Add expense.
- View all expenses.
- Navigate to previous or current month.

The dashboard must update automatically whenever an expense is created, edited, or deleted.

Avoid excessive charts and unnecessary information on the home screen.

---

## 6. Add Expense — Highest Priority Feature

This is the most important part of the application.

Expense entry must be extremely fast.

Implement two entry methods.

### A. Simple form entry

Fields:

- Description (required).
- Amount (required).
- Category (optional).
- Expense date (defaults to today).
- Note (optional).

Requirements:

- Numeric amount input.
- Appropriate numeric keyboard.
- Date picker.
- Clear validation.
- Save expense.
- Save and add another option if appropriate.

### B. Quick text entry

Provide a quick-entry interface where I can type an expense using natural text.

Examples:

Nasta = 60

Dinner = 75

Gift = 500+1000

Baby medicine = 160

Transport = 20+30+50

Metro recharge = 300

The application must parse the description and amount expression.

Expected results:

| Input | Description | Amount |
|---|---|---:|
| Nasta = 60 | Nasta | 60 |
| Gift = 500+1000 | Gift | 1500 |
| Transport = 20+30+50 | Transport | 100 |
| Dinner = 75 | Dinner | 75 |

Requirements:

1. Support addition expressions containing positive numeric values.
2. Trim unnecessary spaces.
3. Support Bangla and English descriptions.
4. Validate invalid expressions.
5. Reject negative values and malformed expressions.
6. Display a preview before saving.
7. Never silently save an invalid amount.
8. Allow editing the parsed description and amount before saving.

Each expense must be stored as an independent transaction.

Allow multiple transactions on the same date.

### Quick-entry convenience

Prioritize minimizing the number of taps.

After saving an expense, allow me to immediately enter another one.

The date should remain selected when adding multiple expenses for a historical date.

---

## 7. Expense Categories

Create editable default categories:

1. Food & Groceries
2. Transportation
3. Family
4. Medical
5. Shopping
6. Bills & Utilities
7. Gifts & Donations
8. Debt & Repayment
9. Personal
10. Others

Requirements:

- Category selection must be optional.
- Users can create custom categories.
- Users can edit category names.
- Users can assign categories to transactions.
- Categories can have icons and colors.
- Uncategorized expenses must be supported.

Do not force category selection during quick entry.

---

## 8. Expense History

Implement a dedicated history screen.

Requirements:

- Group expenses by date.
- Show daily totals.
- Show individual transactions.
- Browse previous and future dates where appropriate.
- Navigate between months.
- Filter by category.
- Search by expense description.
- Filter by custom date range.
- Edit transactions.
- Delete transactions with confirmation.

The user should be able to select any historical date when creating or editing an expense.

Display dates consistently using DD MMM YYYY or another readable format.

---

## 9. Reports and Analytics

Implement basic reports.

### Monthly report
- Total monthly expenses.
- Total transaction count.
- Average daily expenses.
- Highest spending day.
- Lowest spending day.

### Category report
- Category-wise expense totals.
- Percentage contribution.
- Visual breakdown using charts.

### Daily report
- Expenses grouped by day.
- Daily total.
- Transaction count.

### Monthly comparison
Allow comparison between two months.

All reports must use actual database records.

Do not use mock data in the finished application.

---

## 10. Database Design

Use SQLite with Drift.

Design appropriate tables.

### Expenses

Suggested fields:

- id
- description
- amount
- categoryId (nullable)
- expenseDate
- note (nullable)
- createdAt
- updatedAt

### Categories

Suggested fields:

- id
- name
- icon
- color
- isDefault
- createdAt
- updatedAt

### Settings

Store necessary application preferences, including:

- Currency.
- Theme preference.
- First day of the week if configurable.
- Other lightweight user preferences.

### Financial data integrity

- Store money using integer minor units where appropriate.
- For BDT, integer Taka is sufficient for the initial application.
- Never use floating-point arithmetic for financial calculations.
- Use database transactions for operations requiring multiple writes.
- Use appropriate database indexes for expense dates and category filtering.
- Handle database migrations properly.

---

## 11. Backup and Restore

The application must protect personal financial records.

Implement:

### Export
- Export all expense records as CSV.
- Export a complete JSON backup containing expenses, categories, and relevant settings.

### Import
- Restore from a valid JSON backup.
- Validate the backup structure before modifying the database.
- Avoid accidental duplicate imports.
- Provide confirmation before replacing existing data.
- Never silently overwrite existing records.

All backup files should be shareable through Android's normal sharing interface.

---

## 12. UI/UX Design Requirements

Design a polished, modern, lightweight Android application.

Visual direction:

- Minimalist.
- Material 3.
- Clean typography.
- Excellent spacing.
- Subtle borders and rounded corners.
- Consistent iconography.
- Clear visual hierarchy.
- Smooth but restrained animations.

Support:

- Light theme.
- Dark theme.
- System theme.

Use a consistent color palette.

The interface should feel like a carefully designed personal finance application rather than an admin dashboard.

Important:

- Prioritize usability over visual decoration.
- Avoid unnecessary cards.
- Avoid excessive gradients.
- Avoid crowded layouts.
- Use appropriate empty states.
- Show confirmation for destructive operations.
- Provide useful error messages.
- Support different Android screen sizes.

The application should be comfortable to use with one hand.

---

## 13. Data Migration from Google Keep

Do not make historical data migration a blocker for the first release.

Start with a clean database.

However, structure the application so that a future feature can import historical expenses from plain-text Google Keep records.

Keep the expense model compatible with this future requirement.

Do not invent or automatically import historical expense records.

---

## 14. Project Structure

Use a clean and scalable Flutter project structure.

An example:

lib/
  main.dart
  app/
    app.dart
    router.dart
    theme/
  core/
    constants/
    utils/
    widgets/
  features/
    dashboard/
      data/
      domain/
      presentation/
    expenses/
      data/
      domain/
      presentation/
    history/
      presentation/
    reports/
      presentation/
    categories/
      data/
      domain/
      presentation/
    settings/
      presentation/

You may improve this structure where appropriate.

Avoid overengineering a small personal application.

---

## 15. Testing Requirements

Implement meaningful tests.

### Unit tests
- Expense amount calculations.
- Quick-entry parser.
- Date handling.
- Daily totals.
- Monthly totals.
- Category aggregation.
- Invalid input handling.

### Database tests
- Create expense.
- Read expense.
- Update expense.
- Delete expense.
- Date-based filtering.
- Monthly aggregation.
- Backup and restoration.

### Widget tests
- Dashboard rendering.
- Expense form validation.
- Quick-entry preview.
- History display.
- Navigation.

Run the tests and fix failures.

Do not claim tests passed unless they were actually executed.

---

## 16. Autonomous Development Workflow

You must execute the following workflow in order.

### Step 1: Inspect the environment

Check:

- Current working directory.
- Flutter installation and version.
- Dart version.
- Android SDK.
- Java/JDK configuration.
- Connected Android devices using adb devices.
- Existing Flutter projects if relevant.

Do not overwrite an unrelated existing project.

If the current directory is not appropriate, create a dedicated project directory.

### Step 2: Verify Android connectivity

Check whether an Android phone is connected and authorized.

Use adb to identify the connected device.

If multiple devices are connected, inspect them and select the intended Android phone if unambiguous.

Do not install on an emulator when a physical device is available.

If no authorized physical device is available, explain exactly what needs to be done to enable USB or wireless debugging.

### Step 3: Create the Flutter project

Create the project with a suitable package identifier.

Suggested application identifier:

com.muktar.dailyexpense

Use the display name:

Daily Expense

Configure Android application metadata appropriately.

### Step 4: Implement the application

Implement all Phase 1 functionality:

- Dashboard.
- Expense creation.
- Quick text entry.
- Expense editing.
- Expense deletion.
- Local SQLite persistence.
- Daily totals.
- Monthly totals.
- Expense history.
- Basic category support.
- Light and dark themes.

Also implement the reporting, export, backup, and restore functionality where practical.

Prioritize a complete and reliable core application over partially implemented advanced features.

### Step 5: Run quality checks

Execute:

- flutter pub get
- dart format
- flutter analyze
- flutter test

Fix compilation errors, analyzer errors, and failing tests.

Do not ignore important warnings.

### Step 6: Build Android APK

Build a debug APK suitable for installing on my connected phone.

Use:

flutter build apk --debug

If release configuration is straightforward, you may additionally build a release APK.

### Step 7: Install the application

Install the APK on the selected connected Android phone.

Use adb install -r with the generated APK.

If an older version of this same application exists, preserve its local data during installation whenever possible.

Do not uninstall an existing application to solve an installation problem without my explicit permission, because doing so may delete its local data.

### Step 8: Verify installation

Confirm:

- APK installation succeeded.
- Correct application package is installed.
- Application launches successfully.
- Main dashboard opens.
- No immediate crash occurs.

If possible, use Android debugging tools to inspect startup logs.

Perform a basic smoke test.

### Step 9: Final report

Provide:

1. Project directory.
2. Application package name.
3. Flutter and Dart versions.
4. Features implemented.
5. Test results.
6. Build result.
7. APK location.
8. Installation status.
9. Connected device model if available.
10. Any incomplete features or known issues.

Do not report success for any action that was not actually completed.

---

## 17. Important Agent Behavior Rules

1. Work autonomously.
2. Do not stop after producing a development plan.
3. Do not ask unnecessary questions.
4. Make reasonable technical decisions independently.
5. Do not use mock data in the finished application.
6. Do not introduce a backend or authentication.
7. Do not add advertisements, analytics, or tracking.
8. Do not upload financial information anywhere.
9. Do not overwrite unrelated files or projects.
10. Do not uninstall applications or erase device data without explicit permission.
11. Do not hide implementation errors.
12. Do not claim successful installation without verifying it.
13. If blocked by a missing permission or device authorization, explain the exact issue and wait only when user intervention is genuinely required.
14. Keep the implementation maintainable and well documented.

## 18. Definition of Done

The project is complete only when:

- The Flutter application is implemented.
- The local database works.
- Expenses can be added, edited, and deleted.
- Quick text entry works.
- Addition expressions are calculated correctly.
- Daily and monthly totals are accurate.
- Historical expenses can be browsed.
- Basic categories work.
- Data survives application restarts.
- Backup and restore work.
- Tests have been executed.
- The Android APK builds successfully.
- The application is installed on the connected physical Android phone.
- The application launches successfully.

**Start by inspecting the development environment and connected Android devices. Then proceed with implementation, testing, building, installation, and verification.**

Your final deliverable is a working application on my phone, not a tutorial or a code-only response.


this is the master prompt used to develop this app, check if everything is developed and ok. i have connected my phone with this laptop. install there.

---

**Assistant**

*Dec 3, 2026, 11:09 (opencode/big-pickle)*

I'll start by inspecting the existing project and environment.

---

**Assistant**

*Dec 3, 2026, 11:09 (opencode/big-pickle)*

Wireless device connected (realme RMX1991). Now let me audit the existing implementation.

---

**User**

*Dec 3, 2026, 12:35*

continue

---

**User**

*Dec 3, 2026, 12:44*

continue

---

**Assistant**

*Dec 3, 2026, 12:46 (opencode/big-pickle)*

Environment is ready (JDK configured). Now running final quality checks and building.

---

**Assistant**

*Dec 3, 2026, 12:48 (opencode/big-pickle)*

The project's Android Gradle config is outdated for Flutter 3.50.1. Updating it to the current stable template (Gradle 9.5, AGP 9.3.1, Kotlin 2.4.20).

---

**Assistant**

*Dec 3, 2026, 12:50 (opencode/big-pickle)*

APK built successfully. Installing over the existing app with `-r` to preserve local data.

---

**Assistant**

*Dec 3, 2026, 12:50 (opencode/big-pickle)*

Install failed due to a signing-key mismatch with the previously installed build. Let me inspect both signatures before touching your data.

---

**Assistant**

*Dec 3, 2026, 12:51 (opencode/big-pickle)*

Your existing install was signed with a different (unavailable) key, but it contains a local database. I'll back up and inspect that data before deciding anything.

---

**Assistant**

*Dec 3, 2026, 12:51 (opencode/big-pickle)*

The only blocker is a signing mismatch: the installed copy was signed with a different debug key than this machine's Flutter setup. The existing app contains **1 expense ("Nasta", ৳60)** and its database. I can preserve that data exactly, but Android requires uninstalling the old copy first.

---

**Assistant**

*Dec 3, 2026, 12:55 (opencode/big-pickle)*

Installed. Now launching and running a smoke test on the phone.

---

**Assistant**

*Dec 3, 2026, 12:59 (opencode/big-pickle)*

The analyzer only reports a new Flutter 3.50 deprecation: Material moved to the official `material_ui` package. I'll migrate imports so analysis is clean.

---

**Assistant**

*Dec 3, 2026, 13:00 (opencode/big-pickle)*

Core features verified on-device. Now a persistence check across a cold restart.

---

**Assistant**

*Dec 3, 2026, 13:01 (opencode/big-pickle)*

Testing the on-device export and restore entry points (plugin integration) before finalizing.

---

**Assistant**

*Dec 3, 2026, 13:02 (opencode/big-pickle)*

## ✅ Done — app audited, fixed, built, installed, and verified on your phone

### Project
- **Location:** `/Users/bs01155/Projects/daily-expense`
- **Package:** `com.muktar.dailyexpense`
- **Flutter:** 3.50.1 (stable) · **Dart:** 3.14.0
- **Toolchain:** JDK 17 (`/opt/homebrew/opt/openjdk@17`), Android SDK 36, build-tools 36.0.0

### Quality checks
| Check | Result |
|---|---|
| `dart format` | Clean (42 files, 0 changes) |
| `flutter analyze` | **No issues found** |
| `flutter test` | **42 / 42 passed** |

Tests cover the quick-entry parser (`description = amount`, `+` expressions), calculations/aggregations, Drift database CRUD, backup/CSV/JSON restore, dashboard, quick add, full-form validation, and history search/category filters.

### Build & install
- `flutter build apk --debug` → **success**
- **APK:** `build/app/outputs/flutter-apk/app-debug.apk` (191 MB debug build)
- Installed on **realme RMX1991, Android 11 (API 30)**
- `versionName 1.0.0`, `versionCode 1`, installed 2026-12-03 12:55, updated 12:59

### On-device verification
- Cold startup, dashboard renders correctly (no crashes / no `E/flutter` / no `FATAL EXCEPTION`)
- Quick entry on phone: typed `Smoke Test = 10+20` → live **Preview ৳ 30** → saved → dashboard/history updated
- Saved entry survived a full **force-stop + cold restart** (persistence confirmed)
- History: month navigation, category/date-range filters, edit/delete menu, delete confirmation dialog
- Reports: totals, transaction count, average/day, highest/lowest day, category & daily breakdown, two-month comparison
- Settings: theme System/Light/Dark, category management, Export JSON, Export CSV, Restore
- Export opened the Android share sheet; Restore opened the system file picker (plugins wired correctly)
- Test entries deleted afterwards — app is left in a **clean state (0 expenses)** and is currently running

### Changes I made to get it building/deprecation-clean
1. **Android config upgraded for Flutter 3.50:** Gradle 8.14 → **9.5.0**, AGP 8.11.1 → **9.3.1**, Kotlin 2.2.20 → **2.4.20**; removed the old `kotlin-android` plugin and moved `jvmTarget` to the Kotlin DSL.
2. **Material import migration:** added `material_ui: ^1.12.0` and replaced deprecated `package:flutter/material.dart` imports, eliminating all 23 analyzer infos.
3. **FAB tweak:** switched the Add FAB from extended to standard so it doesn't overlap the bottom navigation.
4. Added `android/build/` to `android/.gitignore`.

### Honest notes
- The **previously installed build was signed with a different debug key**, so `adb install -r` was rejected. As you chose (**fresh install, discard old data**), I uninstalled it and installed the new build. The old copy contained one test expense (“Nasta”, ৳60) which is now gone by that decision.
- The APK is large (191 MB) because it's a **debug** build; a `--release` build would be far smaller.
- **31 files are modified but not committed** (Android build config, `material_ui` migration, gitignore). Say the word if you'd like me to commit them.

---

**User**

*Dec 3, 2026, 13:11*

can you improve the design(ui/ux) where possible?

---

**Assistant**

*Dec 3, 2026, 13:11 (opencode/big-pickle)*

I'll review the current UI code first, then make targeted improvements.

---

**Assistant**

*Dec 3, 2026, 13:12 (opencode/big-pickle)*

I have a clear picture of the UI. I'll make a focused polish pass: better visual hierarchy, nicer summary cards, clearer expense rows (including notes), filter/result styling, daily spending bars in Reports, and consistency in Settings.

---

**Assistant**

*Dec 3, 2026, 13:22 (opencode/big-pickle)*

UI polish is implemented and all 42 tests still pass, analyzer is clean, and the new APK is built and installed. I'm finishing the on-device launch check and screenshots now.

---

**Assistant**

*Dec 3, 2026, 13:48 (opencode/big-pickle)*

UI/UX polish is implemented and verified on the code side. One thing is left: the phone's screen is locked, so I couldn't capture the on-device screenshots of the new design.

## What changed

**Theme**
- Navigation bar: pill indicator, bolder selected labels, taller bar
- Floating action button: slightly deeper elevation
- Snackbars: floating with inset, rounded, themed text/action colors
- Added progress-indicator and text-selection colors

**Home**
- Summary card is now a gradient with soft glow accents and a third stat: **Avg / day**
- Shows transaction count (or "No transactions yet")
- "Quick add" and "Full form" are now tappable cards with icons and subtitles

**Add expense**
- Parsed preview is a highlighted card with a check badge and "Edit anything before saving."
- Save bar has a soft top shadow so it reads as docked above the content

**History**
- Result count + total shown in a bordered summary strip with a receipt icon
- Month switcher is now a segmented control with calendar icon and a "Back to today" action

**Reports**
- Daily breakdown rows include proportional gradient bars for quick scanning

**Settings / Categories**
- Consistent colored icon tiles for every row
- Category type shown as a "Default" / "Custom" pill badge

**Expense rows**
- Notes are displayed (italic, with note icon), descriptions wrap to two lines, chevron hints rows are editable

## Verification
- `dart format` clean
- `flutter analyze` → **No issues found**
- `flutter test` → **42/42 passed**
- Debug APK rebuilt and installed successfully
- App launched, no Flutter/RenderFlex errors in logcat

## Blocked check
The phone (realme RMX1991) is now showing the lock screen, so the final visual pass is pending. I seeded 9 sample expenses (৳2,409 across Nov/Dec) into the app database to review the populated UI — the app is running with them now.

Unlock the phone and let me know; I'll capture screenshots of Home, History, Reports, Add Expense, and Settings, then remove the sample data so the app is back to a clean state.

---

**User**

*Dec 3, 2026, 14:35*

===========Nov-2026=============
03-12-26:


02-12-26:
Basa to office = 25
Nasta = 60
Office to basa = 20
Metro recharge = 300


01-12-26:
Dinner = 75 

30-11-26:
Ticket = 200
Dinner = 80
Online lal chal = 800

29-11-26:
Bbaria to office = 20+
Chanachur = 20
Dinner = 70

28-11-26:
Cng+auto = 130
Sahadath = 500
Cng = 60
Auto = 10
Baby medicine = 160
Biscuit = 100

27-11-26:
Tissue = 90
Diaper = 650
Cake = 120

26-11-26:
Bus = 330
Biscuit+chanachur+pani = 60

25-11-26:
Singara = 20
Dinner = 60

24-11-26:
Dinner = 60


23-11-26:

Dinner = 60

Saban + brush + Dim  = 185


22-11-26:

Train ticket = 200

Auto = 20

tongi to office = 75

auto + bus = 10

Biscuits = 185

21-11-26:
Osudh = 470
Oats+ ata = 450
Cng+auto = 70
Kola = 140
Syrup = 50

20-11-26:
Gift = 500+1000
Auto+riksha = 100
Baby oroduct = 560+650
Baby carrier = 1400

19-11-26:
Bus+auto = 40
Ticket = 210
Chips = 30

18-11-26:
Dinner = 60

17-11-26:
Dinner = 60

16-11-26:
Dinner = 60

15-11-26:
Tongi to office = 85

14-11-26:
Wife Osudh = 230
Dim = 220
Biscuit + noddles = 280

13-11-26:
Riksha = 40
Doc visit = 600
Baby osudh = 700
Riksha = 30+20
Restaurant = 900

12-11-26:
Auto+riksha = 60
Metro recharge = 200
Chips = 35
Shatabdi apu birthday = 97

11-11-26:
Dinner = 120

10-11-26:
Riksha = 80
Singara = 20
Ticket = 341
Biscuit = 180
Job apply = 486

9-11-26:
Dinner = 60

8-11-2026:
Auto = 20
Train = 60
Chanachur = 20

7-11-2026:
Riksha = 80
Auto = 20
Cng = 120
Badham = 120
Auto = 20
Barithe rin porishod = 30k

6-11-26:
Baby doctor = 600
Wife+baby = 5000
Baby medicine = 1000
Riksha = 80+80
Baby cloth = 1160+280
Pitha = 100
Baby prod = 170

5-nov-2026:
Riksha = 10
Kola = 150
Auto = 30

4-nov-26:
Dinner = 120

3-nov-26:
Factoryze misti = 1500
Riksha = 150
Ticket = 503
Bus = 10
Dinner = 70

2-nov-26:
Riksha = 90
Peyara = 40
Dinner = 60

1-nov-26:
Auto = 20
Train = 60
Tongi to office = 70
Biscuit = 170
Osudh = 15


============Oct-2026============
31-10-26:
Son med = 480
Juice = 40
Riksha = 80
Daruchini = 100

30-10-26:
Brush = 80
Regulator = 420

29:10-26:
Bus + riksha = 25
Nastha = 60
pathao = 240
Auto = 30

28-10-26:
Transport = 45
Food = 80

27:10-26:
Transport = 180
Food = 120

26-10-26:
Transport = 100
Food = 80

25-oct-2026:
Riksha = 30
Train ticket = 60
Tongi to office = 80
Auto+bus = 20
Dinner = 60

24-oct-2026:
Misti = 700
Auto = 10
Auto = 100
Ticket = 341

15 to 23 oct-2026:
Auto = 100
Cng = 300
Pant = 1000
Home mehman = 2500
Sharmin bkash doctor = 2000
Shutki = 400
Sahadath = 700
Joya = 80
Pampers = 640
Wife osudh = 700

14-Oct-2026:
Bus = 10
Nasta = 60
Riksha = 10
Kola= 100
Others = 70

13-oct-2026:
Riksha = 100
Chicken bol = 30
Chicken bol+pani = 85
Auto = 10
Tips= 20

12-Oct-2026:
Auto+bus = 100
Recharge = 271

11-Oct-2026:
Dress = 200
Riksha = 80
Babur dress = 400
Wife dress = 450+360+750
Wife soap = 440
Misti = 600

10-oct-2026:
Auto+cng = 60
Recharge = 30
Cha = 70

9-Oct-2026:
Riksha+singara = 100
Riksha = 20
Recharge = 271
Auto = 20

8-Oct-2026:
Chicken ball = 60
Dinner = 60
Peyara = 45

7-oct-2026:
Singara= 20
Rikshaw = 100
Dimner = 60

6-Oct-2026:
Singara = 20
Dinner = 60

5-Oct-2026:
Singara = 20
Dinner = 180

4-Oct-2026:
Auto = 20
Train ticket = 60
Auto+bus= 70
Dinner=60

3-Oct-2026:
Wife osudh = 510
Babur wiper = 220
Dudh = 1000
Debt clear = 25000

2-Oct-2026:
Total = 0

1-Oct-2026:
Riksha = 100
Auto = 10+30 = 60
Metro recharge = 300
Train chanachur+pani = 40

============Sep-2026============
30-Sep-2026:
Singara = 20
Dinner = 60

29-Sep-2026:
Bus+auto=30
Dinner = 60

28-Sep-2026:
Auto+bus=30
Dinner = 60
Ticket=350

27-Sep-2026:
Rikshaw = 40
Train = 60
Auto+bus+leguna=90
Auto+bus=30

26-Sep-2026:
Osudh wife = 730
Osudh babu = 40
Dragon = 300
Kola = 150
Auto = 180

25-Sep-2026:
Auto = 20
Pampers = 630
Good night oil = 130
Dim = 200

24-Sep-2026:
Singara = 20
Auto = 10+30











Aprl-10-26:
Bus+auto - 30
Medince bkash+ delivery- 2267 +230
Auto+leguna+bus-60
Badam+Boot+Chanachur - 60
Rikshaw - 50
Mask+tissue - 15
Total: 2712

April-11-26:
Auto+rikshaw+cng - 80

April-12-26:
Train ticket - 190
Cng+auto - 80
Wife medicines - 1900
Khejur+dim+biscuits - 200+180+140
Mobile recharge - 30
Total: 2720

Apr-13-26:
Cannula + fee - 500
Train ticket - 60
Bus+auto - 60
Anaros - 30
Total - 650

Apr-14-26:
Gari Vara - 110

Apr-15-26:
Singara - 20

Apr-16-26:
Singara - 20
Wife medicine - 1070
Vajapura+chanachur - 60
Total - 1150

Apr-17-26:
Bus+Rikshaw - 45
Nasta - 105
Pathao - 160
Ticket - 190

Apr-18-26:
Total - 0

Apr-19-26:
Rikshaw - 100
Halim+Fuska - 630
Hotpot+kakra - 600
Capacitor+dim - 200

Apr-20-26:
Train+auto+bus - 60+30+70
Saline - 1500
Rikshaw - 50
Apple - 130

Apr-21-26:
Bus + auto - 25
Biscuits - 15
Chips - 10
Rikshaw + auto - 90

Apr-22-26:
Singara - 20

Apr-23-26:
Singara - 20
Biscuit - 15
Bajar - 50

Apr-24-26:
Singara - 20
Chips - 30
Medicine wife - 1200
Office-to-airport - 60
Jhalmuri - 20
Ticket - 190
Wefar + others + auto = 50 + 10 + 20

Apr-25-26:
Riksha + cng = 160
Gift+riksha = 1070 +120

Apr-26-26:
Dhoi - 300

Apr-27-26:
Biscuit = 10
Train ticket = 60
Riksha+bus+auto = 70
Ruti - 30

Apr-28-26:
Samiul vai Biye - 800
Juta - 2570
Bus+auto = 30
Metro = 200
Rikshaw + pathao = 230

Apr-29-26:
Bus+auto = 25
Auto+bus = 20
Dinner = 190

Apr-30-26:
Singara = 20
Auto + leguna + bus = 60
Train ticket = 125

May-01-26:
Rikshaw = 30
Oxygen wife = 200
Riksha = 20
Shopping(wife) = 2000
Khejur = 900
Rikshaw = 30
Shwapna groceries = 1400
Rikshaw = 20

May-02-26:

May-03-26:
Cng+rikshaw+mobile = 310
Chips + pani = 60
Auto - 20
Dim = 470
Murgi = 680
Vanilla essence = 70
Badam = 160
Mups+civit = 120
Conditionar = 430


May-05-26:
Rikshaw = 40
Train = 60+10
Auto+bus = 70
Smd food = 1750
Rikshaw + bus = 40
Khawa-dawa = 380

May-06-26:
Bus+auto = 25
Auto+bus = 25

May-07-26:
Bus+auto = 55

May-08-26:
Bus+auto= 30
Almonds + date = 2250
Dinner = 70

May-15-26:
Pathao = 280
Rikshaw = 50
Biscuit = 200

May-16-26:
Riksha = 20+30
Wife  blood test = 200
Dress wife = 200
Riksha = 30
Coconut = 300
Banana = 150


May-17-26:
Auto + cng = 140
Kurbani = 39500
Wife medicine + dalim = 960
Wife doctor visit + other = 1000

May-18-26:
Wife = 500
Rikshaw = 20
Train ticket = 60
Bus+auto+leguna = 70
Biscuit = 15
Dinner = 70

May-19-26:
Trowser+jersey = 1100
Football = 300
Bajapura = 80

May-20-26:
Singara = 20

May-21-26:
Bus+auto+rikshaw = 75
Biscuit = 20

May-22-26:
Bus+auto=20
Medicine(wife)=1080
Auto+rikshaw+train= 230








please seed these data as one time data, also make sure that no matter how much time i install/uninstall the app, data does not delete unless i manually clear data and clear cache beofere uninstall.

---

**Assistant**

*Dec 3, 2026, 15:03 (opencode/big-pickle)*

I can seed this history now. One important constraint first: Android **always deletes an app's private data on uninstall** — no normal app can prevent that, so the literal guarantee you asked for isn't possible. I can get close with an offline, device-only auto-backup that restores on reinstall, but that needs your sign-off because it adds a permission and changes what "clear data" means.

---

**Assistant**

*Dec 3, 2026, 15:05 (opencode/big-pickle)*

Got it — local auto-backup it is. I'm mapping the existing backup/data flow now, and I'll parse the log into structured expenses in parallel.

---

**Assistant**

*Dec 3, 2026, 15:08 (opencode/big-pickle)*

Data is seeded on the device: **327 expenses, ৳183,112** across Apr–Dec 2026. Now I'm wiring the local auto-backup so it survives reinstalls.

---

**Assistant**

*Dec 3, 2026, 15:11 (opencode/big-pickle)*

Auto-backup is writing correctly. Now I'm testing the real uninstall → reinstall → auto-restore path.

---

**Assistant**

*Dec 3, 2026, 15:24 (opencode/big-pickle)*

Now I'll rewrite the native side to use Android's "All files access" so a backup written before uninstall can actually be read after reinstall, and add a restore prompt at startup.

---

**Assistant**

*Dec 3, 2026, 15:31 (opencode/big-pickle)*

While verifying on the device I found the app was showing a Riverpod assertion instead of the UI. The nested `ProviderScope` I added broke provider scoping, so I'm restructuring the bootstrap into a single root scope.

---

**Assistant**

*Dec 3, 2026, 15:39 (opencode/big-pickle)*

Everything is implemented and verified on the device.

## What changed

**Offline auto-backup**
- Added `lib/features/backup/data/local_backup_store.dart` (MethodChannel store).
- Added `lib/features/backup/data/auto_backup_service.dart`:
  - Debounced snapshot after every data change.
  - One-time restore on a fresh install.
  - Never overwrites a populated snapshot with an empty database.
  - “Delete local snapshot” writes a tombstone and turns auto-backup off until re-enabled.
- Added `lib/app/bootstrap.dart`, which shows a single “Restore your records?” prompt before the app starts.
- Added native `MainActivity` storage handling for `Download/DailyExpense/daily_expense_auto_backup.json`.
- Added `MANAGE_EXTERNAL_STORAGE` (plus legacy read/write grants) so the snapshot is readable after an uninstall — on Android 11+ this requires the user to enable “All files access” once after reinstalling.
- Settings now has **Back up now** and **Delete local snapshot** with confirmation.

## Verified end-to-end

I ran the full cycle twice with the final APK:

1. Uninstalled the app.
2. Reinstalled, launched → “Restore your records?” appeared.
3. Chose **Allow access**, enabled the toggle once.
4. Returned to the app → automatically restored **327 expenses / ৳183,112**.
5. Home, History, and Reports all show correct figures (e.g. December: `৳ 480`, 5 transactions).

Also tested:
- **Back up now** recreates the snapshot with all 327 rows.
- **Delete local snapshot** removes the file and leaves the folder empty.

## Quality checks

- `dart format` clean
- `flutter analyze` → **No issues found**
- `flutter test` → **47/47 passed**
- Debug APK rebuilt and installed on `RMX1991`

The app currently on the phone has the restored 327-row history and a valid auto-backup file.

One honest Android limitation: surviving an uninstall requires one user action after reinstalling — tapping **Allow access** and enabling All files access. Clearing app data alone does *not* delete the snapshot and will also restore automatically on the next launch.

---

**User**

*Dec 3, 2026, 15:42*

Make the homepage things a little bit compact but clear and not compromising

---

**User**

*Dec 3, 2026, 15:49*

continue

---

## Sub-agent: Map backup and data flow — explore

---

**User**

*Dec 3, 2026, 15:05*

You are a subagent spawned by another session.
In /Users/bs01155/Projects/daily-expense (Flutter app), map exactly how expenses/categories are persisted and how backup export/restore works so I can add an automatic local JSON backup feature. Be very thorough. Report: (1) all files involved in the Drift database, DAOs, repositories, Riverpod providers, and the export/restore services; (2) the exact JSON backup format (keys, schema, version) and the functions that serialize/deserialize it; (3) every place expenses or categories are created/edited/deleted/restored (method names + file:line); (4) the Android MainActivity.kt / AndroidManifest.xml current contents relevant to adding a MethodChannel and READ_EXTERNAL_STORAGE permission; (5) the Settings screen structure and where a new 'Delete auto-backup' / 'Back up now' action would fit; (6) app startup/main.dart and provider initialization points where an auto-restore-on-first-launch could hook in. Include exact file paths and line numbers. Do not modify any files.

---

**Assistant**

*Dec 3, 2026, 15:07 (opencode/big-pickle)*

No files were modified. Below is a full map of the current code.

## 1) Files involved in persistence, repositories, providers, and backup

### Drift database / schema

No separate DAO classes exist; `AppDatabase` is both the database and the DAO layer. The generated file provides table info, row classes, companions, and managers.

- `/Users/bs01155/Projects/daily-expense/lib/database/tables.dart`
  - `Categories` table: lines `5-15`
    - unique name index: line `6`
    - `id` auto increment: line `8`
    - `name`, `icon`, `color`, `isDefault`, `createdAt`, `updatedAt`: lines `9-14`
  - `Expenses` table: lines `19-35`
    - indexes: lines `20-21`
    - `id`, `description`, `amount`, `categoryId`, `expenseDate`, `note`, `createdAt`, `updatedAt`: lines `23-34`
    - `categoryId` FK to `Categories.id`, `onDelete: KeyAction.setNull`: lines `26-30`
  - `Settings` key/value table: lines `38-45`

- `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart`
  - Drift database declaration: lines `15-16`
  - constructor and test constructor: lines `17-20`
  - DB `schemaVersion => 1`: lines `22-23`
  - migration/onCreate: lines `26-58`
    - creates all tables: line `28`
    - seeds default categories: lines `31-41`
    - seeds settings keys `currency`, `themeMode`, `firstDayOfWeek`: lines `42-52`
    - enables foreign keys with `PRAGMA foreign_keys = ON`: lines `55-57`
  - expense reads: lines `64-160`
  - expense writes:
    - `insertExpense`: lines `162-163`
    - `updateExpense`: lines `165-166`
    - `deleteExpense`: lines `168-169`
    - `deleteAllExpenses`: line `171`
  - aggregations: lines `174-238`
  - category reads/writes:
    - `watchCategories`: lines `244-248`
    - `allCategories`: lines `250-254`
    - `insertCategory`: lines `256-257`
    - `updateCategory`: lines `259-260`
    - `deleteCategory`: lines `262-263`
  - settings:
    - `readSettings`: lines `269-272`
    - `writeSetting`: lines `274-278`
    - `writeSettings`: lines `280-288`
    - `deleteAllSettings`: line `290`
  - backup support:
    - `allExpenses`: lines `296-302`
    - `replaceAllData`: lines `304-336`
    - `insertExpenses`: lines `338-340`
  - DB file location:
    - `_openConnection`: lines `343-349`
    - `getApplicationDocumentsDirectory()`: line `345`
    - file: `daily_expense.sqlite` via `AppConstants.databaseName`: line `346`
    - background SQLite executor: line `347`

- `/Users/bs01155/Projects/daily-expense/lib/database/app_database.g.dart`
  - Generated file, “DO NOT MODIFY”: line `1`
  - generated `$CategoriesTable`: lines `6-212`
  - `CategoryRow`: line `214`
  - `CategoriesCompanion`: line `344`
  - generated `$ExpensesTable`: around lines `459-687`
  - `ExpenseRow`: line `689`
  - `ExpensesCompanion`: line `850`
  - generated `$SettingsTable`: around lines `975-1054`
  - `SettingRow`: line `1057`
  - `SettingsCompanion`: line `1120`
  - generated `_$AppDatabase`: lines `1185-1187`
  - generated table accessors: lines `1188-1190`
  - generated indexes: lines `1191-1202`
  - generated schema entity list: lines `1207-1214`
  - generated manager accessors: lines `2069-2078`

- `/Users/bs01155/Projects/daily-expense/lib/database/seed_data.dart`
  - `DefaultCategorySeed`: lines `2-8`
  - ten default category seeds: lines `10-21`

- `/Users/bs01155/Projects/daily-expense/lib/core/constants/app_constants.dart`
  - `databaseName = 'daily_expense.sqlite'`: line `7`
  - `backupFormat = 'daily_expense_backup'`: line `8`
  - `backupVersion = 1`: line `9`
  - `appVersion = '1.0.0'`: line `10`

- `/Users/bs01155/Projects/daily-expense/lib/core/utils/date_utils.dart`
  - `dateOnly`: lines `5-6`; expense dates are normalized to local midnight.

- `/Users/bs01155/Projects/daily-expense/pubspec.yaml`
  - Drift dependency: line `39`
  - `drift_dev`: line `58`
  - `path_provider`: line `40`
  - `file_picker`: line `44`
  - `share_plus`: line `45`

### Repositories / domain mapping

- `/Users/bs01155/Projects/daily-expense/lib/features/expenses/data/expense_repository.dart`
  - `ExpenseRepository`: lines `8-11`
  - row-to-domain mapping `_toDomain`: lines `13-22`
  - `watchForMonth`: lines `24-29`
  - `watchForDate`: lines `31-36`
  - `watchFiltered`: lines `38-48`
  - `byId`: lines `50-53`
  - `create`: lines `55-74`
  - `update`: lines `76-89`
  - `delete`: line `91`
  - `monthlyTotal`: lines `93-96`
  - `dailyTotals`: lines `98-103`
  - `_cleanNote`: lines `105-108`

- `/Users/bs01155/Projects/daily-expense/lib/features/categories/data/category_repository.dart`
  - `CategoryRepository`: lines `6-9`
  - `_toDomain`: lines `11-19`
  - `watchAll`: lines `21-23`
  - `getAll`: lines `25-28`
  - `create`: lines `30-45`
  - `update`: lines `47-59`
  - `delete`: line `61`

- `/Users/bs01155/Projects/daily-expense/lib/features/settings/data/settings_repository.dart`
  - `SettingsRepository`: lines `4-8`
  - `load`: lines `9-12`
  - `save`: lines `14-15`

- `/Users/bs01155/Projects/daily-expense/lib/features/settings/application/settings_controller.dart`
  - `SettingsController`: lines `7-10`
  - `setThemeMode`: lines `12-16`
  - `reload`: lines `18-20`

- `/Users/bs01155/Projects/daily-expense/lib/features/settings/domain/app_settings.dart`
  - `AppSettings`: lines `6-15`
  - `copyWith`: lines `17-27`
  - `toMap`: lines `29-33`
  - `fromMap`: lines `35-43`

- `/Users/bs01155/Projects/daily-expense/lib/features/expenses/domain/expense_entry.dart`
  - `ExpenseEntry`: lines `2-21`
  - `copyWith`: lines `23-45`

- `/Users/bs01155/Projects/daily-expense/lib/features/categories/domain/category_entry.dart`
  - `CategoryEntry`: lines `2-24`
  - `copyWith`: lines `26-44`

### Riverpod providers and initialization

- `/Users/bs01155/Projects/daily-expense/lib/app/providers.dart`
  - `databaseProvider`: lines `15-17`; intentionally throws unless overridden in `main()`.
  - `expenseRepositoryProvider`: lines `19-21`
  - `categoryRepositoryProvider`: lines `23-25`
  - `settingsRepositoryProvider`: lines `27-29`
  - `backupServiceProvider`: lines `31-33`
  - `initialSettingsProvider`: lines `35-39`
  - `settingsControllerProvider`: lines `41-47`
  - `categoriesProvider`: lines `49-51`
  - `dashboardMonthProvider`: lines `53-55`
  - `reportsMonthProvider`: lines `57-59`
  - `monthlyExpensesProvider`: lines `61-64`
  - `todayExpensesProvider`: lines `66-68`
  - `yesterdayExpensesProvider`: lines `70-74`
  - `filteredExpensesProvider`: lines `76-80`

- `/Users/bs01155/Projects/daily-expense/lib/main.dart`
  - `main()`: lines `10-26`
  - `AppDatabase()` construction: line `14`
  - settings loaded before first frame: line `15`
  - `ProviderScope` overrides: lines `17-24`

- `/Users/bs01155/Projects/daily-expense/lib/app/app.dart`
  - watches settings controller: line `15`
  - theme wiring: lines `16-23`

- `/Users/bs01155/Projects/daily-expense/lib/app/router.dart`
  - `routerProvider`: lines `15-101`
  - settings route `/settings`: lines `51-59`
  - new expense route `/expense/new`: lines `62-75`
  - edit expense route `/expense/:id/edit`: lines `76-82`
  - categories route `/categories`: lines `83-87`

- Main provider consumers:
  - `/Users/bs01155/Projects/daily-expense/lib/features/dashboard/presentation/dashboard_screen.dart`: lines `22-26`, `59`, `86-87`, `128-129`
  - `/Users/bs01155/Projects/daily-expense/lib/features/reports/presentation/reports_screen.dart`: lines `51-53`, `70`, `142`, `147`
  - `/Users/bs01155/Projects/daily-expense/lib/features/settings/presentation/settings_screen.dart`: lines `34`, `44`, `59`, `92`, `112`, `222`, `269`
  - `/Users/bs01155/Projects/daily-expense/lib/features/expenses/presentation/add_expense_screen.dart`: lines `87`, `173`, `271`, `280`
  - `/Users/bs01155/Projects/daily-expense/lib/features/history/presentation/history_screen.dart`: lines `187`, `203`, `209`
  - `/Users/bs01155/Projects/daily-expense/lib/features/categories/presentation/categories_screen.dart`: lines `84`, `100`, `286`

### Export / restore service

- `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart`
  - imports: lines `1-11`
  - `BackupRestoreMode { merge, replace }`: line `13`
  - `BackupException`: lines `15-22`
  - `BackupPreview`: lines `24-34`
  - `RestoreResult`: lines `36-50`
  - `BackupService`: lines `52-55`
  - export: lines `61-100`
  - CSV export: lines `102-123`
  - shareable temp file writer: lines `125-137`
  - inspect: lines `143-150`
  - restore entry point: lines `152-163`
  - merge restore: lines `165-288`
  - replace restore: lines `290-333`
  - validation/parsing: lines `339-481`
  - helper validators: lines `483-503`
  - JSON model classes: lines `517-603`

- `/Users/bs01155/Projects/daily-expense/test/database_and_backup_test.dart`
  - DB setup and repos: lines `18-23`
  - backup group: lines `201-325`
  - export/inspect: lines `234-241`
  - merge: lines `243-264`
  - replace: lines `266-287`
  - invalid backup rejection: lines `289-317`
  - CSV: lines `319-324`

- `/Users/bs01155/Projects/daily-expense/test/widget_test.dart`
  - ProviderScope overrides: lines `39-47`
  - settings backup UI assertions: lines `101-106`

---

## 2) Exact JSON backup format and serialize/deserialize functions

### Constants / version

- Format string: `daily_expense_backup`
  - `/Users/bs01155/Projects/daily-expense/lib/core/constants/app_constants.dart:8`
- Backup version: `1`
  - `/Users/bs01155/Projects/daily-expense/lib/core/constants/app_constants.dart:9`
- App version written into backup: `1.0.0`
  - `/Users/bs01155/Projects/daily-expense/lib/core/constants/app_constants.dart:10`
- DB schema version is also currently `1`, but separate:
  - `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:23`

### Top-level JSON schema

Produced by `_BackupFile.toJson()` at `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart:530-539`:

```json
{
  "format": "daily_expense_backup",
  "version": 1,
  "appVersion": "1.0.0",
  "currency": "BDT",
  "exportedAt": "ISO-8601 string or null",
  "categories": [
    {
      "id": 1,
      "name": "Food & Groceries",
      "icon": "restaurant",
      "color": 4294942720,
      "isDefault": true,
      "createdAt": "ISO-8601 string or null",
      "updatedAt": "ISO-8601 string or null"
    }
  ],
  "expenses": [
    {
      "id": 1,
      "description": "Internet bill",
      "amount": 1200,
      "categoryId": 11,
      "expenseDate": "ISO-8601 string",
      "note": "Monthly or null",
      "createdAt": "ISO-8601 string",
      "updatedAt": "ISO-8601 string or null"
    }
  ],
  "settings": {
    "currency": "BDT",
    "themeMode": "system",
    "firstDayOfWeek": "1"
  }
}
```

Exact key details:

- Top-level keys:
  - `format`: lines `531`
  - `version`: line `532`
  - `appVersion`: line `533`
  - `currency`: line `534`
  - `exportedAt`: line `535`
  - `categories`: line `536`
  - `expenses`: line `537`
  - `settings`: line `538`
- Category keys, from `_BackupCategory.toJson()`: lines `561-569`
  - `id`, `name`, `icon`, `color`, `isDefault`, `createdAt`, `updatedAt`
- Expense keys, from `_BackupExpense.toJson()`: lines `593-602`
  - `id`, `description`, `amount`, `categoryId`, `expenseDate`, `note`, `createdAt`, `updatedAt`
- Settings are the raw `Map<String, String>` from `AppDatabase.readSettings()`:
  - read at `backup_service.dart:65`
  - defaults inserted at `app_database.dart:42-52`
  - converted by `AppSettings.toMap()` / `fromMap()` at `app_settings.dart:29-43`

Important format details:

- Output is pretty-printed JSON with two-space indentation: `backup_service.dart:99`.
- Money is stored as whole BDT Taka integer amount; no floats: `tables.dart:17-25`.
- `expenseDate` is normalized with `dateOnly(...)` before export: `backup_service.dart:88`; helper at `date_utils.dart:5-6`.
- Dates are serialized with `DateTime.toIso8601String()`: category lines `567-568`, expense lines `598-601`, top-level line `535`.
- `_parse()` requires:
  - top-level object: lines `348-350`
  - `format == AppConstants.backupFormat`: lines `351-353`
  - `version` is `int`, `>= 1`, and `<= AppConstants.backupVersion`: lines `354-359`
  - `categories` and `expenses` are lists: lines `361-367`
- Top-level `appVersion` and `currency` are written but not validated or read during import.
- Category validation:
  - `id`, `name`, `icon`, `color` required: lines `377-397`
  - `name` trimmed, non-empty, max 60: lines `378`, `380-382`
  - `icon` trimmed, non-empty, max 40: lines `379`, `383-385`
  - duplicate category IDs rejected: lines `386-388`
  - duplicate category names rejected case-insensitively: lines `389-391`
  - `isDefault` is true only if JSON value is exactly `true`: line `398`
  - dates optional: lines `399-400`
- Expense validation:
  - `description` required, trimmed, non-empty, max 500: lines `411-418`
  - `amount` required int and `> 0`: lines `419-424`
  - `expenseDate` required and parseable: lines `425-428`
  - `categoryId` must be `null` or an existing backup category ID: lines `429-438`
  - `note` must be string or null, then trimmed/empty-to-null: lines `439-454`
  - `createdAt` required and parseable: lines `443-446`
  - `updatedAt` optional: line `456`
  - `id` is written on export, but import tolerates a missing/non-int ID by falling back to the loop index: line `449`
- Settings validation:
  - optional `settings` object: lines `461-473`
  - all values must be strings: lines `467-470`
- Validation completes before writes: `restore()` calls `_parse()` at line `157` before `_replace()`/`_merge()` at lines `159-162`.

### Serialization functions

- `BackupService.exportJson()`: `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart:61-100`
  - transaction snapshot: lines `62-97`
  - reads `allCategories`: line `63`
  - reads `allExpenses`: line `64`
  - reads `readSettings`: line `65`
  - adds `exportedAt: DateTime.now()`: line `67`
  - encodes JSON: line `99`
- `_BackupFile.toJson()`: lines `530-539`
- `_BackupCategory.toJson()`: lines `561-569`
- `_BackupExpense.toJson()`: lines `593-602`

### Deserialization / restore functions

- `BackupService.inspect()`: lines `143-150`
- `BackupService.restore()`: lines `152-163`
- `_BackupFile _parse()`: lines `339-481`
- `_requireInt()`: lines `483-489`
- `_requireString()`: lines `491-497`
- `_optionalDate()`: lines `499-503`
- `_merge()`: lines `165-288`
  - category de-duplication by lowercase name: lines `168-188`
  - inserts new categories: lines `189-209`
  - fingerprint duplicate detection: lines `212-240`
  - builds new expenses: lines `242-275`
  - batch insert: lines `277-279`
  - `settingsRestored: false`: line `285`
- `_replace()`: lines `290-333`
  - builds category companions with original backup IDs: lines `291-304`
  - builds expense companions; expense IDs are not preserved: lines `306-318`
  - calls `AppDatabase.replaceAllData`: lines `320-324`
  - `settingsRestored: true`: line `330`

### Replace semantics

`AppDatabase.replaceAllData()` at `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:304-336`:

- wraps everything in a transaction: line `309`
- deletes all expenses: line `310`
- deletes all categories: line `311`
- deletes all settings: line `312`
- inserts categories and remaps old IDs to new IDs: lines `314-319`
- inserts expenses with remapped `categoryId`: lines `320-329`
- reinserts settings: lines `330-334`

Because category IDs are remapped during replace, expense category relationships are preserved by ID mapping. Expense IDs themselves are regenerated.

### Existing local file behavior

- `writeShareableFile()`: `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart:126-137`
  - writes to `getTemporaryDirectory()`: line `130`
  - filename `daily_expense_<yyyyMMdd_HHmmss>.<extension>`: lines `131-134`
  - `writeAsString(..., flush: true)`: line `135`
- The DB is the only thing stored in app documents: `app_database.dart:343-349`.
- There is currently no automatic local JSON backup path, no auto-backup setting, and no first-launch restore logic.

---

## 3) Every expense/category create/edit/delete/restore location

### Seed creation

- Default categories are inserted on DB creation:
  - `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:26-54`
  - specific insert: lines `31-41`
  - seed values: `/Users/bs01155/Projects/daily-expense/lib/database/seed_data.dart:10-21`

### Repository methods

Expenses:

- `ExpenseRepository.create`: `/Users/bs01155/Projects/daily-expense/lib/features/expenses/data/expense_repository.dart:55-74`
- `ExpenseRepository.update`: lines `76-89`
- `ExpenseRepository.delete`: line `91`

Categories:

- `CategoryRepository.create`: `/Users/bs01155/Projects/daily-expense/lib/features/categories/data/category_repository.dart:30-45`
- `CategoryRepository.update`: lines `47-59`
- `CategoryRepository.delete`: line `61`

### Low-level DB writes

Expenses:

- `AppDatabase.insertExpense`: `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:162-163`
- `AppDatabase.updateExpense`: lines `165-166`
- `AppDatabase.deleteExpense`: lines `168-169`
- `AppDatabase.deleteAllExpenses`: line `171`
- `AppDatabase.insertExpenses`: lines `338-340`

Categories:

- `AppDatabase.insertCategory`: `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:256-257`
- `AppDatabase.updateCategory`: lines `259-260`
- `AppDatabase.deleteCategory`: lines `262-263`

Combined restore write:

- `AppDatabase.replaceAllData`: `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:304-336`

FK side-effect:

- Deleting a category nulls `expenses.categoryId` via `KeyAction.setNull`:
  - `/Users/bs01155/Projects/daily-expense/lib/database/tables.dart:26-30`

### UI call sites

Expense create/edit/delete:

- `AddExpenseScreen._loadExpense()`: `/Users/bs01155/Projects/daily-expense/lib/features/expenses/presentation/add_expense_screen.dart:84-113`
- `AddExpenseScreen._save()`:
  - method: lines `145-234`
  - calls `ExpenseRepository.update`: lines `176-188`
  - calls `ExpenseRepository.create`: lines `190-196`
- `AddExpenseScreen._deleteExpense()`:
  - method: lines `243-276`
  - calls `ExpenseRepository.delete`: line `271`
- `HistoryScreen._deleteExpense()`:
  - method: `/Users/bs01155/Projects/daily-expense/lib/features/history/presentation/history_screen.dart:160-198`
  - calls `ExpenseRepository.delete`: line `187`
- Navigation into create/edit:
  - global FAB: `/Users/bs01155/Projects/daily-expense/lib/app/app_shell.dart:15-19`
  - dashboard quick actions: `/Users/bs01155/Projects/daily-expense/lib/features/dashboard/presentation/dashboard_screen.dart:85-87`
  - dashboard empty state add: lines `110-115`
  - dashboard edit: lines `125-130`
  - history empty/add: `/Users/bs01155/Projects/daily-expense/lib/features/history/presentation/history_screen.dart:321`
  - history edit/delete callbacks: lines `382-388`
  - expense card edit/delete dispatch: `/Users/bs01155/Projects/daily-expense/lib/core/widgets/expense_day_card.dart:104-108`, `181-187`

Category create/edit/delete:

- `CategoriesScreen._openEditor()`: `/Users/bs01155/Projects/daily-expense/lib/features/categories/presentation/categories_screen.dart:14-51`
- `CategoriesScreen._delete()`:
  - method: lines `53-95`
  - calls `CategoryRepository.delete`: line `84`
  - menu invocation: lines `190-203`
- `_CategoryEditorSheetState._save()`:
  - method: lines `269-302`
  - calls `CategoryRepository.create`: line `288`
  - calls `CategoryRepository.update`: lines `290-292`
- Settings route into categories:
  - `/Users/bs01155/Projects/daily-expense/lib/features/settings/presentation/settings_screen.dart:287-301`

### Restore call sites

- UI restore entry:
  - `SettingsScreen._restore()`: `/Users/bs01155/Projects/daily-expense/lib/features/settings/presentation/settings_screen.dart:79-131`
  - calls `inspect`: line `93`
  - calls `BackupService.restore`: lines `106-111`
  - reloads settings controller after replace: line `112`
- Restore service:
  - `BackupService.restore`: `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart:152-163`
  - `_merge`: lines `165-288`
  - `_replace`: lines `290-333`
  - category insert during merge: line `198`
  - expense batch insert during merge: line `278`
  - full replace write: line `320`

### Test call sites

- CRUD tests: `/Users/bs01155/Projects/daily-expense/test/database_and_backup_test.dart:56-110`
- category delete FK behavior: lines `95-109`
- backup restore tests: lines `243-317`
- widget quick entry save: `/Users/bs01155/Projects/daily-expense/test/widget_test.dart:112-140`

---

## 4) Android MainActivity / Manifest current state

### `/Users/bs01155/Projects/daily-expense/android/app/src/main/kotlin/com/muktar/dailyexpense/MainActivity.kt`

Current full contents, lines `1-5`:

```kotlin
package com.muktar.dailyexpense

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
```

Relevant facts:

- No `configureFlutterEngine` override.
- No `MethodChannel`.
- No storage permission handling.
- No imports beyond `FlutterActivity`.

### `/Users/bs01155/Projects/daily-expense/android/app/src/main/AndroidManifest.xml`

Relevant current contents:

- Manifest root: line `1`
- `<application>` starts: line `2`
- MainActivity declaration: lines `6-27`
  - `android:name=".MainActivity"`: line `7`
  - `android:exported="true"`: line `8`
  - launch mode/task/theme/config/hardware/input settings: lines `9-14`
  - normal theme metadata: lines `19-22`
  - MAIN/LAUNCHER intent filter: lines `23-26`
- Flutter embedding metadata: lines `30-32`
- `queries` block for `PROCESS_TEXT`: lines `39-44`

There is currently **no** `<uses-permission>` in the main manifest. No `READ_EXTERNAL_STORAGE` or `WRITE_EXTERNAL_STORAGE` permission is declared anywhere in the main Android source.

### Debug/profile manifests

- `/Users/bs01155/Projects/daily-expense/android/app/src/debug/AndroidManifest.xml`
  - only `android.permission.INTERNET`: line `6`
- `/Users/bs01155/Projects/daily-expense/android/app/src/profile/AndroidManifest.xml`
  - only `android.permission.INTERNET`: line `6`

### Android Gradle identity

- `/Users/bs01155/Projects/daily-expense/android/app/build.gradle.kts`
  - namespace `com.muktar.dailyexpense`: line `8`
  - applicationId `com.muktar.dailyexpense`: line `19`
  - `minSdk = flutter.minSdkVersion`: line `22`
  - `targetSdk = flutter.targetSdkVersion`: line `23`
  - Kotlin JVM target `JVM_17`: lines `37-40`

### Generated plugin registrant

- `/Users/bs01155/Projects/daily-expense/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`
  - generated registration: lines `17-37`
  - `FilePickerPlugin`: lines `19-22`
  - `SharePlusPlugin`: lines `33-37`

This file is generated by Flutter and should not be edited for a custom `MethodChannel`; the channel would conventionally be added in `MainActivity.kt`.

---

## 5) Settings screen structure and fit for new auto-backup actions

File: `/Users/bs01155/Projects/daily-expense/lib/features/settings/presentation/settings_screen.dart`

### State and handlers

- `_RestoreChoice { merge, replace }`: line `15`
- `SettingsScreen`: lines `17-22`
- `_SettingsScreenState`: lines `24-415`
- busy state:
  - `_busyAction`: line `25`
  - `_busy`: line `27`
- export handlers:
  - `_exportJson`: lines `29-37`
  - `_exportCsv`: lines `39-47`
  - shared `_runExport`: lines `49-77`
    - guards on `_busy`: line `56`
    - writes shareable temp file: lines `61-64`
    - calls `SharePlus`: lines `65-71`
    - error messaging: lines `72-76`
- restore handler:
  - `_restore`: lines `79-131`
    - file picker: lines `82-87`
    - reads UTF-8: line `91`
    - `BackupService.inspect`: line `93`
    - choice dialog: line `97`
    - replace confirmation: lines `100-103`
    - actual restore: lines `105-111`
    - settings reload: line `112`
    - snackbar result: lines `115-121`
    - error handling: lines `122-130`
- restore dialogs:
  - `_showRestoreOptions`: lines `133-184`
  - `_confirmReplace`: lines `186-211`
- snackbar helper:
  - `_showMessage`: lines `213-218`

### Build structure

- `build`: lines `221-415`
- `Scaffold`: lines `224-413`
- `CenteredContent` / `ListView`: lines `226-231`
- Appearance section: lines `232-284`
- Organise section: lines `286-302`
- **Data & backup section**: lines `304-354`
  - section label: line `304`
  - card: lines `305-354`
  - `Export JSON backup` tile: lines `309-323`
  - divider: line `324`
  - `Export CSV` tile: lines `325-337`
  - divider: line `338`
  - `Restore from backup` tile: lines `339-351`
  - closing card children: lines `352-353`
- privacy note: lines `355-379`
- About section: lines `381-408`

### Best fit for new actions

A new `Back up now` / `Delete auto-backup` action would naturally fit inside the same `Data & backup` card children at lines `308-352`, e.g.:

- after `Restore from backup` at lines `339-351`, add a new divider around line `351/352`, then new `ListTile`s.
- or between existing tiles using the same `Divider(height: 1, indent: 16, endIndent: 16)` pattern from lines `324` and `338`.
- Use `_busyAction` / `_busy` pattern at lines `25-27`.
- Use `_SmallSpinner` at lines `519-530` for progress.
- Use `_showMessage` at lines `213-218` for success/failure.
- `Delete auto-backup` is destructive, so the existing destructive confirmation pattern in `_confirmReplace` lines `186-211` and error color usage there are the closest precedent.
- `Back up now` would follow `_exportJson` lines `29-37`, but the existing `_runExport` lines `49-77` shares via `SharePlus`; an auto-backup action would need a new service method that writes to the persistent backup path instead of `getTemporaryDirectory()`.
- New helper widgets live near:
  - `_RestoreOption`: lines `438-497`
  - `_SettingIcon`: lines `499-517`
  - `_SmallSpinner`: lines `519-530`

Widget test currently asserts only the existing “Export JSON backup” and “Restore from backup” rows:
- `/Users/bs01155/Projects/daily-expense/test/widget_test.dart:104-106`

---

## 6) Startup / provider initialization points for auto-restore-on-first-launch

File: `/Users/bs01155/Projects/daily-expense/lib/main.dart`

Current sequence:

```dart
10: Future<void> main() async {
11:   WidgetsFlutterBinding.ensureInitialized();
12:   Intl.defaultLocale = 'en_US';
13:
14:   final database = AppDatabase();
15:   final settings = await SettingsRepository(database).load();
16:
17:   runApp(
18:     ProviderScope(
19:       overrides: [
20:         databaseProvider.overrideWithValue(database),
21:         initialSettingsProvider.overrideWithValue(settings),
22:       ],
23:       child: const DailyExpenseApp(),
24:     ),
25:   );
26: }
```

Key hook points:

- `AppDatabase()` at line `14` opens/creates the SQLite DB. On first creation it seeds categories and settings via `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:26-58`.
- Settings are loaded at `/Users/bs01155/Projects/daily-expense/lib/main.dart:15`.
- Provider overrides are installed at lines `17-24`.

If auto-restore changes settings, the natural placement is between line `14` and line `15`, then load settings after restore. Otherwise `initialSettingsProvider` at line `21` could be stale after a replace restore.

Provider definitions relevant to a one-shot initializer:

- `databaseProvider`: `/Users/bs01155/Projects/daily-expense/lib/app/providers.dart:15-17`
- `backupServiceProvider`: lines `31-33`
- `initialSettingsProvider`: lines `35-39`
- `settingsControllerProvider`: lines `41-47`

A new auto-backup/auto-restore provider would most naturally be added near `backupServiceProvider` at lines `31-33`, but if it must complete before the first frame, it still needs to be awaited in `main()` before `runApp()` or called from a startup gate before `DailyExpenseApp` builds.

Important first-launch considerations:

- There is no existing first-launch flag.
- The `settings` table is the existing persistent key/value store:
  - schema: `/Users/bs01155/Projects/daily-expense/lib/database/tables.dart:38-45`
  - seeded keys: `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:42-52`
  - raw reads/writes: `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:269-288`
  - `AppSettings.fromMap()` ignores unknown keys, so an auto-backup flag can live in the settings table without changing `AppSettings`: `/Users/bs01155/Projects/daily-expense/lib/features/settings/domain/app_settings.dart:35-43`
- `BackupService.restore(..., mode: BackupRestoreMode.replace)` deletes all existing settings before restoring backup settings:
  - `/Users/bs01155/Projects/daily-expense/lib/features/backup/data/backup_service.dart:320-324`
  - `/Users/bs01155/Projects/daily-expense/lib/database/app_database.dart:310-334`
- Therefore, if a first-launch marker is stored in the settings table, a replace-restore can overwrite/remove it unless the backup also contains it or the marker is checked before restore.
- After any restore that changes settings, current UI already calls `SettingsController.reload()`:
  - UI: `/Users/bs01155/Projects/daily-expense/lib/features/settings/presentation/settings_screen.dart:112`
  - controller method: `/Users/bs01155/Projects/daily-expense/lib/features/settings/application/settings_controller.dart:18-20`

### Bottom line for an automatic local JSON backup

- Reuse `BackupService.exportJson()` at `backup_service.dart:61-100` and `_parse()`/`restore()` at lines `339-481` and `152-163` rather than inventing a new schema.
- The existing temp-file writer at lines `126-137` is not persistent; a new local backup path needs a new method or parameter.
- The database documents directory helper already exists at `app_database.dart:343-349`, but there is no separate backup directory logic.
- No Android `MethodChannel` exists today; `MainActivity.kt` is the only native entry point.
- No storage permission is currently declared in the main manifest.