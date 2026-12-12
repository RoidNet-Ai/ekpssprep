# Privacy / network disclosure - EKPSS Prep

Corrected 2026-12-12 to match the shipped SDKs (the previous version wrongly
claimed no analytics and no personal data leaving the device).

- The app works offline for study: questions, cards and progress are stored on
  the device. There are no user accounts.
- Questions are read aloud with the device text-to-speech voice. No audio is
  recorded and there is no microphone access.
- The free version loads Google AdMob ads. AdMob may collect the advertising
  ID / device identifiers, approximate location, app interactions and
  diagnostics for advertising, analytics and fraud prevention. On iOS the App
  Tracking Transparency prompt controls use of the IDFA; the UMP consent flow
  runs before the ads SDK initializes. Any Pro purchase removes all ads.
- Firebase Analytics and Crashlytics collect app interactions, diagnostics /
  crash data and device identifiers for analytics and app functionality.
  Cloud Firestore is read for the remote app-update configuration
  (`config/app_control`); the feedback form writes the message the user types.
- Purchases are processed by Google Play Billing / the App Store and validated
  through RevenueCat, which receives purchase history and an anonymous
  app-user/device identifier. The app never sees card data.
- Local notifications (daily reminder) are scheduled on-device only.

Store declarations derived from this: `store/data_safety.csv` +
`store/data_safety_answers.md` (Google Play), App Privacy answers in
`store/data_safety_answers.md` and `ios/Runner/PrivacyInfo.xcprivacy` (Apple).
Privacy policy: https://roidnet.com/links/app-privacy.html
