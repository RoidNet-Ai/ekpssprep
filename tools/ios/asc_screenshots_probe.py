#!/usr/bin/env python3
"""Read-only App Store Connect screenshot probe.

Lists every iOS version, and for each version localization the screenshot
sets actually attached in App Store Connect: display type, screenshot count,
and each asset's delivery state and pixel size. Writes nothing; the point is
live evidence that screenshots exist on the current version for every locale
and required size, not just files in the repo.

Environment: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID (same as
asc_publish.py).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc_publish import Client, EDITABLE_STATES, app_id  # noqa: E402


def main():
    key = os.environ.get('ASC_KEY_P8', '').strip()
    key_id = os.environ.get('ASC_KEY_ID', '').strip()
    issuer = os.environ.get('ASC_ISSUER_ID', '').strip()
    bundle = os.environ.get('BUNDLE_ID', '').strip()
    missing = [n for n, v in (('ASC_KEY_P8', key), ('ASC_KEY_ID', key_id),
                              ('ASC_ISSUER_ID', issuer), ('BUNDLE_ID', bundle)) if not v]
    if missing:
        raise SystemExit('missing environment: %s' % ', '.join(missing))

    client = Client(key, key_id, issuer)
    app = app_id(client, bundle)
    print('app %s -> %s' % (bundle, app))

    versions = client.all('/v1/apps/%s/appStoreVersions' % app,
                          **{'filter[platform]': 'IOS', 'limit': 50})
    if not versions:
        print('NO iOS VERSIONS')
        return 1
    for v in versions:
        attrs = v['attributes']
        state = attrs.get('appStoreState')
        editable = 'EDITABLE' if state in EDITABLE_STATES else 'not-editable'
        print('version %s state=%s %s id=%s created=%s' % (
            attrs.get('versionString'), state, editable, v['id'],
            attrs.get('createdDate')))
        locs = client.all(
            '/v1/appStoreVersions/%s/appStoreVersionLocalizations' % v['id'],
            **{'limit': 50})
        if not locs:
            print('  NO LOCALIZATIONS')
            continue
        for loc in sorted(locs, key=lambda x: x['attributes']['locale']):
            locale = loc['attributes']['locale']
            sets = client.all(
                '/v1/appStoreVersionLocalizations/%s/appScreenshotSets' % loc['id'],
                **{'limit': 50})
            if not sets:
                print('  %s: NO SCREENSHOT SETS' % locale)
                continue
            for s in sorted(sets, key=lambda x: x['attributes']['screenshotDisplayType']):
                display = s['attributes']['screenshotDisplayType']
                shots = client.all('/v1/appScreenshotSets/%s/appScreenshots' % s['id'],
                                   **{'limit': 50})
                print('  %s %s: %d screenshot(s)' % (locale, display, len(shots)))
                for shot in shots:
                    a = shot['attributes']
                    delivery = (a.get('assetDeliveryState') or {}).get('state')
                    image = a.get('imageAsset') or {}
                    print('    - %s state=%s size=%sx%s fileSize=%s' % (
                        a.get('fileName'), delivery, image.get('width'),
                        image.get('height'), a.get('fileSize')))
                    errors = (a.get('assetDeliveryState') or {}).get('errors') or []
                    for err in errors:
                        print('      error: %s' % err)
    return 0


if __name__ == '__main__':
    sys.exit(main())
