**Campus Board**

This is my Android message board for Homework -02. I used the splash, AuthService, BoardService and rules examples from the [assignment](https://codd.cs.gsu.edu/~lhenry23/mad/hw/hw02/index.html).

**What goes in Firestore**

- `users/{uid}` is private. Registration copies the Firebase Auth uid into the document ID and uid field, saves the firstName and lastName from the form, and sets role to student. Firestore supplies registrationDateTime. Only that user can read or create this record. Signing in again leaves it alone.
- `messages/{msgId}` is shared with signed-in users. The sender writes text, authorUid from Auth and authorName from the profile's first name. Firestore supplies createdAt. Only the original sender can change text and request a server time for editedAt or delete the post. A role gives no extra permissions.
