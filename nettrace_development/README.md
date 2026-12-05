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

## Classroom tasks

Sign in and open **Instructor Mode** to create a classroom and copy its class code. Publish a task with up to five multiple-choice questions. Open **View scores** on a task to see who accepted it and each submitted score.

Players sign in, walk to the **Campus Bulletin** on the grass beside the west sidewalk at the central crossroads, and enter the class code. They can accept any posted task and submit one attempt per task.

For a shared release, merge [firestore.rules](firestore.rules) into the Firebase project's rules. Keep any existing rules for collections outside NetTrace and deploy the merged rules to the app's Firebase project. The classroom rules restrict answer keys and the score view to the class owner.

Run the rules smoke test with the Firebase CLI and Node.js.

```sh
firebase emulators:exec --project demo-nettrace-classrooms --only auth,firestore "node tools/classroom_rules_smoke.mjs"
```
