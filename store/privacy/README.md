# EKPSS Prep privacy policy texts

App-specific, narrowed privacy policy in English, Turkish and Arabic,
matching `store/privacy_network_disclosure.md` (AdMob + Firebase +
Firestore + RevenueCat; no accounts, no name/email/phone/precise location,
no cookies).

The live store privacy URL is https://roidnet.com/links/app-privacy.html,
a generic page shared by all apps that still mentions data this app does
not collect (name/email/phone, location with permission, cookies) and does
not mention RevenueCat. roidnet.com is a WordPress site; no repository in
the RoidNet-Ai org publishes it, so these texts cannot be deployed from CI.

To publish: put `privacy-en.md` / `privacy-tr.md` / `privacy-ar.md` on
roidnet.com (e.g. /links/ekpssprep-privacy.html with language sections, or
one page per language), then update the privacy URL in Play Console, App
Store Connect metadata (`fastlane/metadata/ios/*/privacy_url.txt`) and the
app if it links the old page.
