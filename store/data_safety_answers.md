# Store privacy declarations - EKPSS Prep

Prepared 2026-12-12 from `store/privacy_network_disclosure.md` (AdMob +
Firebase Analytics/Crashlytics/Firestore + RevenueCat; no accounts).
`store/data_safety.csv` is the Play Console import file (same SDK stack and
answers as the published dgsprep app). Import it in Play Console >
App content > Data safety > Import from CSV, then review and save; the CSV
alone does not change the live declaration.

## Google Play Data Safety

- Collects/shares required user data types: **Yes**. Encrypted in transit:
  **Yes**. Account creation: **none**. Data deletion request: **No** (no
  account; progress/settings are on-device).
- User IDs: collected, required, app functionality + analytics (RevenueCat
  anonymous app-user ID, Firebase).
- Purchase history: collected, required, app functionality (RevenueCat).
- Approximate location: collected + shared, required, analytics / fraud
  prevention / advertising (AdMob).
- Diagnostics: collected + shared, required, analytics / fraud prevention
  (Crashlytics, AdMob).
- App interactions: collected + shared, required, analytics / fraud
  prevention / advertising (Firebase Analytics, AdMob).
- Device or other IDs: collected + shared, required, analytics / fraud
  prevention / advertising (advertising ID, Firebase/RevenueCat IDs).

## App Store Connect App Privacy

- Data used to track you: **Device ID, Coarse Location** (AdMob, gated by the
  ATT prompt).
- Data linked to you: **none** (no accounts).
- Data not linked to you: Device ID, Coarse Location, Product Interaction,
  Crash Data, Performance Data, Purchase History, User ID.
- Purposes: Third-Party Advertising, Analytics, App Functionality as in
  `ios/Runner/PrivacyInfo.xcprivacy`.
- Privacy policy URL: https://roidnet.com/links/app-privacy.html

Set these answers in App Store Connect > App Privacy before submission; the
repo files prepare them but do not publish them.
