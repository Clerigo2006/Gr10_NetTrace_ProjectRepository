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

Use either provider button to create an account or return to a saved profile. New players choose a nickname on the profile screen.

On Android and iOS, Facebook sign-in uses Firebase's native OAuth flow. Enable Facebook in Firebase Authentication and store the Meta app ID and app secret there. Add Firebase's OAuth redirect URI to the Facebook Login settings in Meta app `2723728818059826`.

For browser builds, serve the game on a Firebase Authentication authorized domain. Allow the Firebase callback `https://nettrace-database-flutter.firebaseapp.com/__/auth/handler` in the Meta app's Facebook Login settings. For native desktop Facebook sign-in, the desktop SDK uses `https://www.facebook.com/connect/login_success.html`.

## Classroom tasks

Sign in and open **Instructor Mode** to create a classroom and copy its class code. Publish a task with up to five multiple-choice questions. Open **View scores** on a task to see who accepted it and each submitted score.

Players sign in, walk to the **Campus Bulletin** on the grass beside the west sidewalk at the central crossroads, and enter the class code. They can accept any posted task and submit one attempt per task.

For a shared release, merge [firestore.rules](firestore.rules) into the Firebase project's rules. Keep any existing rules for collections outside NetTrace and deploy the merged rules to the app's Firebase project. The classroom rules restrict answer keys and the score view to the class owner.

Run the rules smoke test with the Firebase CLI and Node.js.

```sh
firebase emulators:exec --project demo-nettrace-classrooms --only auth,firestore "node tools/classroom_rules_smoke.mjs"
```
