# Firebase setup

The Android app is configured for the `job-crunchers` Firebase project.

## Required Firebase services

In Firebase Console, enable:

- Email/password and anonymous sign-in under Authentication.
- Cloud Firestore.
- Cloud Storage.

The Android app uses package ID `com.example.job_crunchers` and reads
`android/app/google-services.json`. Keep the matching client entry in that
file when regenerating it from Firebase Console.

## Deploy security rules

The app's rules restrict each user to their own profile, calendar events, and
profile image. Install and authenticate the Firebase CLI, then run:

```powershell
firebase deploy --project job-crunchers --only firestore:rules,storage
```

The selected Firebase project is `job-crunchers`; verify it is the intended
project before deploying.

Existing local accounts are linked to Firebase the first time they sign in on
their original device. They must provide the existing password and both
security-question answers. New accounts are created in Firebase directly.
Guest sessions use Firebase anonymous authentication.
