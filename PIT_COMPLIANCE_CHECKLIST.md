# NetTrace — PIT Guidelines Compliance Checklist

**Source Document:** `C:\Users\CLERIGO\Downloads\Clerigo_John_Michael_Files\BSIT-3D\Information Assurance Security\PIT-guidelines.docx`  
**Audited Project:** `Gr10_NetTrace_ProjectRepository` (`nettrace_development` v`1.3.0+9`)  
**Audit Summary:** All core Flutter, functional, database, and 20 Information Assurance & Security guidelines are implemented in the codebase, with operational deployment notes highlighted below.

---

## 1. Flutter Mobile Application Requirements

- [x] **Use Flutter and Dart as primary development technologies**  
  Verified in [`pubspec.yaml`](pubspec.yaml) (`sdk: ^3.13.7`, Flutter SDK, `flame`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `provider`, `flutter_riverpod`).
- [x] **Runs properly on intended Android / iOS devices**  
  Configured in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) (`sensorLandscape`, `adjustResize`, hardware acceleration, internet permission), [`ios/Runner/Info.plist`](ios/Runner/Info.plist), and [`lib/firebase_options.dart`](lib/firebase_options.dart).
- [x] **Responsive user interface across screen sizes**  
  Built with `SafeArea`, `LayoutBuilder`, `MediaQuery`, `FittedBox`, `SingleChildScrollView`, and keyboard-inset scaling across [`lib/login_page.dart`](lib/login_page.dart), [`lib/main_menu.dart`](lib/main_menu.dart), [`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart), [`lib/widget/leaderboard_screen.dart`](lib/widget/leaderboard_screen.dart), and [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), audited across multiple viewport sizes in [`test/overflow_audit_test.dart`](test/overflow_audit_test.dart).
- [x] **Appropriate navigation between screens**  
  Named routes (`/`, `/login`, `/account-setup`, `/main-menu`, `/sandbox`, `/instructor`, `/admin`, `/leaderboard`, `/campaign`) in [`lib/main.dart`](lib/main.dart) with custom transitions in [`lib/widget/game_transitions.dart`](lib/widget/game_transitions.dart).
- [x] **Consistent colors, fonts, icons, buttons, and layouts**  
  Unified `NetTraceColors`, `NetTraceText` (`Silkscreen`), `NetTraceTheme.apply`, `NetTracePanel`, and `NetTraceChip` in [`lib/widget/nettrace_theme.dart`](lib/widget/nettrace_theme.dart), paired with [`lib/widget/cyber_button.dart`](lib/widget/cyber_button.dart) and [`lib/widget/game_button.dart`](lib/widget/game_button.dart).
- [x] **Clear labels, instructions, and feedback for user actions**  
  Inline form error hints, toast/snackbar feedback, step-by-step Cisco CLI hints in [`lib/campaign/campaign_rack_workbench.dart`](lib/campaign/campaign_rack_workbench.dart) and [`lib/sandbox/device_inspector_modal.dart`](lib/sandbox/device_inspector_modal.dart), loading/retry states, and press feedback in [`lib/widget/game_pressable.dart`](lib/widget/game_pressable.dart).
- [x] **Avoid unnecessary features unrelated to objectives**  
  All screens map directly to CCNA campaign gameplay, network sandbox simulation, classroom labs/quizzes, security reporting, and admin moderation.
- [x] **Smooth execution without frequent crashes or errors**  
  Bounded `PaintingBinding.instance.imageCache` (`120` images / `64 MiB`) in [`lib/main.dart`](lib/main.dart), guarded Firebase/network error handling, and unit/widget test suites in [`test/`](test/). *(Note: run `flutter test` after the floating-joystick update from the project root to confirm all tests locally.)*

---

## 2. Required System Functionalities

- [x] **User Registration**  
  First-time Google/GitHub sign-ins route to [`lib/account_setup.dart`](lib/account_setup.dart) to register validated `fullName` (`>= 2` chars) and `nickname` (`3–16` chars), with mandatory Terms acceptance on [`lib/login_page.dart`](lib/login_page.dart).
- [x] **User Login**  
  Google Sign-In and GitHub OAuth through Firebase Authentication in [`lib/services/auth_service.dart`](lib/services/auth_service.dart), plus offline Guest mode.
- [x] **User Dashboard**  
  Player hub in [`lib/main_menu.dart`](lib/main_menu.dart), Campus Bulletin & Instructor board in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), and Admin analytics/moderation dashboard in [`lib/admin/admin_dashboard_screen.dart`](lib/admin/admin_dashboard_screen.dart).
- [x] **User Profile**  
  `_ProfileDialog` in [`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart) shows player rank, chapter progress, badges/labs, cloud sync status, editable full name/nickname, GitHub linking, Security & Privacy access, and Sign Out.
- [x] **Data Management (CRUD)**  
  - Campaign save slots (create/read/update/delete) in [`lib/state/app_state.dart`](lib/state/app_state.dart) and [`lib/services/player_database_service.dart`](lib/services/player_database_service.dart).
  - Sandbox topologies & presets in [`lib/sandbox/sandbox_screen.dart`](lib/sandbox/sandbox_screen.dart) and [`lib/services/sandbox_presets_service.dart`](lib/services/sandbox_presets_service.dart).
  - Classroom tasks, grades, and announcements in [`lib/classroom/classroom_repository.dart`](lib/classroom/classroom_repository.dart).
  - Admin updates, remote study notes, reports, and user moderation in [`lib/services/admin_service.dart`](lib/services/admin_service.dart).
- [x] **Search and Filtering**  
  Task search + type filters in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), player + log filters in [`lib/admin/admin_dashboard_screen.dart`](lib/admin/admin_dashboard_screen.dart), and player search + ranking tabs (`GLOBAL`, `CHAPTERS`, `BADGES & LABS`) in [`lib/widget/leaderboard_screen.dart`](lib/widget/leaderboard_screen.dart).
- [x] **Notifications**  
  `_NotificationsDialog` in [`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart) backed by [`lib/services/activity_log_service.dart`](lib/services/activity_log_service.dart) and [`lib/services/game_updates_service.dart`](lib/services/game_updates_service.dart).
- [x] **Reports**  
  Instructor performance summary & CSV export (`_InstructorReportDialog` in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart)), Admin metrics & bar chart summaries in [`lib/admin/admin_dashboard_screen.dart`](lib/admin/admin_dashboard_screen.dart), and user security/incident reports in [`lib/services/security_report_service.dart`](lib/services/security_report_service.dart).
- [x] **Logout**  
  `AuthService.signOut()` and `AuthService.signOutOfflineSafe()` in [`lib/services/auth_service.dart`](lib/services/auth_service.dart) disconnect Google/Firebase Auth, clear active session state, and return to `/login`.

---

## 3. Database and Data Management

- [x] **Appropriate database selected**  
  Cloud Firestore (`cloud_firestore`) for multi-device cloud storage, plus `SharedPreferences` for local offline caching.
- [x] **Proper database structure designed**  
  Normalized root collections (`users`, `userModeration`, `admins`, `adminModerationLogs`, `userActivityLogs`, `securityReports`, `gameUpdates`, `studyNotes`, `leaderboards`, `appConfig/runtime`, `classroomAccounts`, `classrooms`) and subcollections (`users/{uid}/saves`, `users/{uid}/sandboxPresets`, `classrooms/{code}/{members,tasks,answerKeys,auditLogs,announcements}`, `tasks/{taskId}/attempts`) enforced in [`firestore.rules`](firestore.rules) and [`firestore.indexes.json`](firestore.indexes.json).
- [x] **Relationships between collections established**  
  Cross-document ownership and membership rules (`ownerId == request.auth.uid`, `members/{uid}`, `answerKeys/{taskId}`, `attempts/{uid}`, and transactional `classroomAccounts/{uid}/settings/{kind}` verified via `getAfter`/`existsAfter`) in [`firestore.rules`](firestore.rules).
- [x] **Submitted information validated before saving**  
  Client validation in [`lib/account_setup.dart`](lib/account_setup.dart), [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), [`lib/services/security_report_service.dart`](lib/services/security_report_service.dart), and server-side type/length/enum/range/score-formula checks in [`firestore.rules`](firestore.rules).
- [x] **Prevent duplicate or incomplete records**  
  Duplicate task title & question prompt validation in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), single-attempt submission lock (`!('submittedAt' in resource.data)`), and transactional classroom creation/acceptance in [`lib/classroom/classroom_repository.dart`](lib/classroom/classroom_repository.dart).
- [x] **Proper error handling when retrieving or saving**  
  `ProfileRestoreException`, `AccountRestrictedException`, `PlayerSyncStatus` offline fallback in [`lib/services/player_database_service.dart`](lib/services/player_database_service.dart), `_classroomActionError` in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), and Firebase/platform error mapping in [`lib/services/auth_service.dart`](lib/services/auth_service.dart).
- [x] **Data consistency across operations**  
  Firestore `runTransaction` for profile/slot writes and classroom joins/submissions, `batch.delete` when deleting tasks, timestamp reconciliation (`_latestSlotRecords`), and soft-delete tombstones.
- [x] **Backup and recovery mechanisms**  
  `_BackupRestoreDialog` in [`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart) with `exportBackupJson()` and `restoreBackupJson()` in [`lib/services/player_database_service.dart`](lib/services/player_database_service.dart), plus offline local cache restore.

---

## 4. Security Requirements (20 Mandatory Items)

| No. | Requirement | Status | Implementation Evidence |
| --- | --- | :---: | --- |
| 1 | Require users to sign in before accessing protected functions or information | [x] | [`firestore.rules`](firestore.rules) (`signedIn()` guard), [`lib/classroom/classroom_repository.dart`](lib/classroom/classroom_repository.dart), [`lib/services/security_report_service.dart`](lib/services/security_report_service.dart), [`lib/services/admin_service.dart`](lib/services/admin_service.dart). |
| 2 | Use an appropriate method to verify a user's identity | [x] | Firebase Authentication (Google & GitHub OAuth tokens) in [`lib/services/auth_service.dart`](lib/services/auth_service.dart) + server-verified `request.auth.uid` and `userModeration/{uid}` status check in [`lib/services/player_database_service.dart`](lib/services/player_database_service.dart). |
| 3 | Restrict access according to each user's assigned role or permissions | [x] | `isAdmin()`, `instructor(code)`, `student(code)`, and `ownAccount(uid)` predicates in [`firestore.rules`](firestore.rules). |
| 4 | Users cannot access another user's account or private information without authorization | [x] | `users/{uid}`, `saves`, `sandboxPresets`, `userModeration/{uid}`, `classroomAccounts/{uid}`, and `attempts/{uid}` enforce `ownAccount(uid)` (plus authorized instructor/admin checks). Public `leaderboards/{uid}` omits email and full name. |
| 5 | Provide a way to change or reset account credentials securely | [x] | Delegated to OAuth providers (no local password storage) with direct links to Google & GitHub account security pages + GitHub linking inside `_SecurityPrivacyDialog` in [`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart). |
| 6 | Protect sensitive information from unauthorized viewers | [x] | `answerKeys/{taskId}` is readable only by `instructor(code)`; `securityReports` and `adminModerationLogs` are readable only by `isAdmin()`; `admins` blocks collection listing (`allow list: if false`). |
| 7 | Protect information against unauthorized or accidental modification | [x] | `moderationFieldsUnchanged()`, immutable append-only `userActivityLogs`/`adminModerationLogs`/`classrooms/*/auditLogs`, single-submit guard on attempts, and server-side leaderboard score formula check in [`firestore.rules`](firestore.rules). |
| 8 | Provide only the information and functions needed for a user's work (least privilege) | [x] | Students view assigned tasks and own attempts (never answer keys or peer submissions); Admin UI loads only for verified `admins` records; leaderboard exposes only nickname and progress counts. |
| 9 | Securely handle information when submitted, stored, or transmitted | [x] | TLS encryption via Firebase SDKs, OAuth authentication without stored passwords, input validation in Dart, and strict `keys().hasOnly(...)` schema checks in [`firestore.rules`](firestore.rules). |
| 10 | Provide a secure way to end a session or log out | [x] | Manual sign-out in `_ProfileDialog`, automatic offline logout in [`lib/services/offline_guard_service.dart`](lib/services/offline_guard_service.dart), and real-time ban/suspension logout in [`lib/widget/account_restriction_overlay.dart`](lib/widget/account_restriction_overlay.dart). |
| 11 | Record important activities (sign-ins and changes to important records) | [x] | [`lib/services/activity_log_service.dart`](lib/services/activity_log_service.dart) (`userActivityLogs`), classroom `auditLogs` ([`lib/classroom/classroom_repository.dart`](lib/classroom/classroom_repository.dart)), and `adminModerationLogs` ([`lib/services/admin_service.dart`](lib/services/admin_service.dart)). |
| 12 | Administrator/system can identify and review suspicious or unauthorized activities | [x] | [`lib/admin/admin_dashboard_screen.dart`](lib/admin/admin_dashboard_screen.dart) (`REPORTS` tab and searchable `LOGS` tab for `USER ACTIVITY` & `MODERATION AUDIT`) and instructor `Activity log` modal in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart). |
| 13 | Safeguards against malicious software and common security threats | [x] | Strict schema/type/bounds validation in Dart and [`firestore.rules`](firestore.rules) (blocking tampered scores, spoofed moderation fields, oversized strings, and malformed JSON backups). *Note: disable `android:allowBackup` explicitly in [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) before production release if required.* |
| 14 | Updated or maintained to address known security weaknesses | [x] | Versioned releases (`1.3.0+9`), live `AppConfigService` (`minSupportedVersion`, `maintenanceMode`, `requiredTermsVersion`) in [`lib/services/app_config_service.dart`](lib/services/app_config_service.dart), and [`lib/services/game_updates_service.dart`](lib/services/game_updates_service.dart). *Operational step: publish updated [`firestore.rules`](firestore.rules) to Firebase Console.* |
| 15 | Clear messages without exposing passwords, confidential data, or unnecessary technical details | [x] | Sanitized user-facing messages across [`lib/services/auth_service.dart`](lib/services/auth_service.dart), `_classroomActionError` in [`lib/classroom/classroom_screen.dart`](lib/classroom/classroom_screen.dart), [`lib/services/offline_guard_service.dart`](lib/services/offline_guard_service.dart), and `_SecurityPrivacyDialog`. |
| 16 | Data backed up regularly by responsible administrator or service provider | [x] | Continuous cloud synchronization to Firebase Firestore alongside local `SharedPreferences` cache and user-triggered JSON exports. *Operational note: automated scheduled Firestore bucket exports are configured in the Firebase/Google Cloud Console.* |
| 17 | Data can be restored when lost, corrupted, or system fails | [x] | Cross-device restore on sign-in in [`lib/services/player_database_service.dart`](lib/services/player_database_service.dart), local cache fallback when offline, and manual JSON `restoreBackupJson()` in `_BackupRestoreDialog`. |
| 18 | Clear way to report a suspected security incident or unauthorized access | [x] | `REPORT A SECURITY ISSUE` form in `_SecurityPrivacyDialog` ([`lib/widget/top_bar_modals.dart`](lib/widget/top_bar_modals.dart)) and Main Menu report shortcut (`main_menu_report_btn`) persisting to `securityReports` via [`lib/services/security_report_service.dart`](lib/services/security_report_service.dart). |
| 19 | Inform users of relevant security and privacy responsibilities or rules | [x] | Mandatory Terms & Conditions checkbox on [`lib/login_page.dart`](lib/login_page.dart), full 9-section `_TermsAndConditionsDialog` (`termsAcceptedAtMs` & `termsVersion` recorded), and `CLASSROOM SAFETY` / `ACCOUNT AND GAME DATA` notices in `_SecurityPrivacyDialog`. |
| 20 | Access removed or adjusted when a user's role changes or user no longer needs access | [x] | Instructor `removeMember` & student `leaveClassroom` in [`lib/classroom/classroom_repository.dart`](lib/classroom/classroom_repository.dart), plus Admin `suspendPlayer`, `banPlayer`, `restorePlayer`, and `deleteAccount` in [`lib/services/admin_service.dart`](lib/services/admin_service.dart) enforced immediately via [`lib/widget/account_restriction_overlay.dart`](lib/widget/account_restriction_overlay.dart) and [`firestore.rules`](firestore.rules). |
