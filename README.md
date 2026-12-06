# nettrace_development

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Player sign-in

New players choose a nickname on the profile screen. Returning players use the sign-in method tied to their saves.

**Continue with GitHub** uses Firebase Authentication on Android, iOS, and the web.

1. In GitHub, open **Settings → Developer settings → OAuth Apps → New OAuth App**. Use the NetTrace project page as the homepage and set the authorization callback URL to `https://nettrace-database-flutter.firebaseapp.com/__/auth/handler`.
2. In Firebase, open **Authentication → Sign-in method → GitHub**. Enable the provider and enter the OAuth app's Client ID and Client Secret. Keep the secret in Firebase.
3. Test with a GitHub account. Existing Google players can use **Continue with Google** to access their saves.

## Classroom tasks

Sign in and open **Instructor Mode** to create a classroom and copy its class code. Publish a task with up to five multiple-choice questions. Open **View scores** on a task to see who accepted it and each submitted score.

Players sign in, walk to the **Campus Bulletin** on the grass beside the west sidewalk at the central crossroads, and enter the class code. They can accept any posted task and submit one attempt per task.

For a shared release, merge [firestore.rules](firestore.rules) into the Firebase project's rules. Keep any existing rules for collections outside NetTrace and deploy the merged rules to the app's Firebase project. The classroom rules restrict answer keys and the score view to the class owner.

Run the rules smoke test with the Firebase CLI and Node.js.

```sh
firebase emulators:exec --project demo-nettrace-classrooms --only auth,firestore "node tools/classroom_rules_smoke.mjs"
```

## Security, privacy, and operations

NetTrace uses Google and GitHub through Firebase Authentication. The app does not accept or store provider passwords. The **Security & Privacy** panel links to each provider's account-security page. Guest progress stays on the device; signed-in player progress syncs to the matching `users/{uid}` document. Players can delete save slots, leave a classroom, and send a security report. Classroom owners can review submissions and remove student access.

The app validates security-report category and detail length. Firestore rules bind each report to the signed-in UID, deny client reads and edits, and allow creation by authenticated accounts. An administrator with Firebase project access can review reports through trusted server tooling or the Firebase console. Do not grant report access to other client accounts.

### Firebase project-owner release checklist

The following controls need access to the `nettrace-database-flutter` Firebase and Google Cloud projects:

- Merge and deploy `firestore.rules`, then run the emulator smoke test above. Review Firebase Authentication's enabled providers and authorized domains.
- Enable Firebase App Check for each released platform. Configure Android Play Integrity, Apple App Attest or DeviceCheck, and web reCAPTCHA before enforcing App Check in Firebase. Test a release build before enforcement.
- Configure scheduled Firestore backups and retention in Google Cloud. Run a restore drill and record the recovery steps before release.
- Enable and review Firestore Data Access audit logs in Cloud Logging. Review Firebase Authentication sign-in activity and security reports on a schedule. Set alerts for unexpected access or write patterns.
- Restrict Firebase and Cloud IAM roles to named administrators. Remove access when staff change roles.
- Update Flutter and Firebase dependencies, run `flutter analyze` and `flutter test`, then ship security fixes through the normal release process.

Guest saves stay in local app storage. Device loss can remove guest progress. Cloud restores require the original signed-in provider account and a reachable Firebase project. NetTrace has no whole-account deletion flow. Project owners handle account-data deletion requests until that flow exists.
