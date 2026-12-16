**Campus Board**

This is my Android message board for Homework -02. I used the splash, AuthService, BoardService and rules examples from the [assignment](https://codd.cs.gsu.edu/~lhenry23/mad/hw/hw02/index.html).

**What goes in Firestore**

- `users/{uid}` is private. Registration copies the Firebase Auth uid into the document ID and uid field, saves the firstName and lastName from the form, and sets role to student. Firestore supplies registrationDateTime. Only that user can read or create this record. Signing in again leaves it alone.
- `messages/{msgId}` is shared with signed-in users. The sender writes text, authorUid from Auth and authorName from the profile's first name. Firestore supplies createdAt. Only the original sender can change text and request a server time for editedAt or delete the post. A role gives no extra permissions.

**Run the app**

1. Install Flutter and the Android SDK, start an Android device, and run `flutter pub get`.
2. Run `flutter run` or build with `flutter build apk --release`. The Android client configuration from FlutterFire points to `dr-hw02-board-4360`. I keep my signing key outside Git. A fresh checkout uses the local debug key for testing.
3. To use a separate Firebase project, enable Email/Password and create a Standard Firestore database. Run `flutterfire configure --platforms=android --project=YOUR_PROJECT_ID`, then `npx -y firebase-tools@latest deploy --only firestore:rules --project YOUR_PROJECT_ID`.

**Check the board**

The splash waits for Firebase. AuthService listens to authStateChanges(). Register with a first name, last name, email and password. ProfileGate waits for the user record and lets you finish it if the save fails. Sign out and sign back in to check the same account.

Open the app in two sessions. Post three messages. BoardService listens with snapshots() in createdAt order. Edit and delete the middle post by ID and check that the other two stay on both screens. Tap Post twice quickly and check for one document. The button waits for the write, and a retry uses the same draft ID. A new draft gets a new ID even if the words match.

**Local tests**

Run `flutter analyze` and `flutter test`. For the Firebase tests use Node.js, Java 21 or newer and an Android emulator.

1. Run `npx -y firebase-tools@latest emulators:start --only auth,firestore --project demo-campus-board` from the app folder.
2. In another terminal run `flutter run --dart-define=USE_EMULATORS=true`. The emulator connects to the computer at 10.0.2.2 on ports 9099 and 8180. Register two test accounts and post from both. Check users and messages at http://127.0.0.1:4000. The demo project has no live database. Clear the test app's data if you restart with an empty emulator.
3. From `rules_test`, run `npm ci` and `npm test`. The suite resets only its own demo-board-rules database. It tests owner CRUD, signed-out reads, cross-user writes, invalid fields and two creates at the same ID.
