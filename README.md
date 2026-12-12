# EKPSS Prep: Practice Questions

Practice for the EKPSS (Engelli Kamu Personeli Seçme Sınavı). Idea 230 (research pack of Nov 30 2026).

- Package: `com.roidnet.ekpssprep`
- Flutter app. Interface TR + EN + AR (full RTL), dark and high-contrast themes, text size option. Question text is Turkish, as in the exam.
- 1,111 questions in lib/data/questions.dart (counted from the data, unique ids, no duplicate question text): Türkçe 247, Matematik 272, Atatürk İlkeleri ve İnkılap Tarihi 212, Temel Yurttaşlık 202, Türkiye Coğrafyası 178. Question text is Turkish in every interface language; 761 questions also carry an Arabic translation (shown in the Arabic interface). 31 glossary/study cards. Older counts below (202, 117 to 137, to 156/178) are history from earlier batches.
- Mock: 30 questions, 30 minutes (the official pace of 60 questions in 60 minutes), with +1/3 and +2/3 extra-time options.
- Accessibility (features present, not tested on a device, so not claimed in store text): read aloud (device tr-TR text-to-speech, flutter_tts), 64dp answer tiles, icons as well as colour for right and wrong, live-region feedback, semantic time label.
- Monetization: free tier is 35% of each module, capped at 100 questions; a rewarded ad adds 10 questions to a module for the day. Products in lib/core/config/iap_config.dart: pro_weekly, pro_monthly, pro_yearly, pro_yrdisc (subscriptions), pro_lifetime, pro_lifetime_discount (one-time); the same six exist in Google Play, the App Store and RevenueCat (entitlement `pro`, offerings `default` + `welcome`). Any Pro entitlement turns ads off. Real AdMob app/unit IDs are injected from CI secrets at build time; test IDs are only the fallback. Store text mentions AdMob neutrally.

## Provenance
- Exam structure (Genel Yetenek + Genel Kültür, 60 questions, 60 minutes) and extra-time rules (30 min for low vision, 2/3 for reader/marker candidates, 1/3 for developmental and specific learning difficulties) come from the ÖSYM 2024 EKPSS guide (official guide index: https://osym.gov.tr/2026ekpss-kilavuz-tablolar-ve-basvuru-bilgileri). Users are told to check the current guide.
- The 2026 EKPSS date (19 April 2026) is from https://www.osym.gov.tr/2026ekpss-basvurularin-alinmasi. No future date is claimed.
- Subject distribution (15/15/10/6/3/5/6) is from press coverage (cumhuriyet.com.tr), labelled "gösterge" (indicative) in the cards.
- Questions and explanations are original, not taken from past ÖSYM papers. Not affiliated with ÖSYM.

## Owner notes
- TalkBack/VoiceOver and large-text behaviour were not tested on a real device here. Do that before release.
- Arabic UI uses Almarai only for UI text; Turkish content uses Roboto (Almarai lacks ğ ş İ ı).
- The Turkish locale is an addition to the pack (EN+AR standard); the Turkish market is the target.

## Gates
`flutter analyze` clean; `flutter test` green; goldens via `flutter test --tags screenshots test/screenshot_test.dart`, visually inspected (TR, EN, AR).

## Exam facts card (added Nov 30 2026)
The study-cards tab has an "About the exam" card (TR, EN, AR) with 5 notes. Source: ÖSYM news on the 2026-EKPSS, https://www.osym.gov.tr/ekpss-115-binden-fazla-adayin-katilimiyla-pazar-gunu-81-ilde-yapilacak . These are 2026 facts (levels, 60-question general ability and general culture tests, 60 minutes plus 20/30/40 extra minutes by disability group, 9/16/18 pt booklets, 4-year validity). The card tells users to read the 2027 guide once ÖSYM publishes it. Guide index: https://osym.gov.tr/2026ekpss-kilavuz-tablolar-ve-basvuru-bilgileri

## Constitution questions (added Nov 30 2026)
15 Temel Yurttaşlık questions are written from the text of the Türkiye Cumhuriyeti Anayasası published by TBMM (arts. 1 to 4, 10, 13, 19, 23, 28, 35, 38, 41, 42), https://cdn.tbmm.gov.tr/TbmmWeb/Yayinlar/Dosya/0e96a18f-24e8-41dd-ae87-18e19e3f4eb9.pdf . Each explanation cites the article. 5 Türkçe questions are original grammar items. Counts 117 to 137. 21 Atatürk İlkeleri ve İnkılap Tarihi questions (to 156) are written from the MEB Atatürk chronology, https://www.meb.gov.tr/ataturk/Hayati/Kronoloji , each explanation names the source.

12 Türkiye Coğrafyası questions (to 168; Coğrafya 27) are written from the TÜBİTAK Ansiklopedi entry Türkiye Coğrafyası, https://ansiklopedi.tubitak.gov.tr/ansiklopedi/turkiye_cografyasi (area, temperature extremes, mean altitude, coastline, Pamukkale, Çukurpınar Düdeni, crops and chrome). Each explanation names the source. Nov 30 2026.

10 more Türkiye Coğrafyası questions (to 178; Coğrafya now 37) are written from the MEB Coğrafya 10 ders kitabı (EBA), https://ogmmateryal.eba.gov.tr/panel/upload/etkilesimli/kitap/cografya/10/unite1/files/basic-html/page49.html and page76.html (landforms, horst, volcanic mountains, peak heights, Çanakkale Boğazı, Ege coast). Each explanation names the source. Note: this book gives mean altitude 1132 m and TÜBİTAK gives 1131 m; the 1131 m question cites TÜBİTAK. Nov 30 2026.

## RevenueCat keys
Public RevenueCat SDK keys (not secrets) are in `revenuecat.dart_defines.json`. Build with `flutter build ... --dart-define-from-file=revenuecat.dart_defines.json`; the code reads `RC_IOS_KEY` / `RC_ANDROID_KEY` via `String.fromEnvironment`. For CI, pass the same two values as dart-defines.
