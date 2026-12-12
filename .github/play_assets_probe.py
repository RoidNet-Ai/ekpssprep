#!/usr/bin/env python3
"""Read-only Google Play listing-assets probe.

Opens a Play edit, lists every listing locale, and for each image type
(icon, featureGraphic, phoneScreenshots, tablet screenshots, tvBanner,
promoGraphic) prints how many images are actually on the store listing.
The probe edit is deleted afterwards; nothing is committed or changed.
"""
import sys

from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

pkg = sys.argv[1]
creds = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(creds)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'

IMAGE_TYPES = ['icon', 'featureGraphic', 'phoneScreenshots',
               'sevenInchScreenshots', 'tenInchScreenshots',
               'tvBanner', 'promoGraphic']

e = s.post(B + '/edits', json={})
print('EDIT', e.status_code)
e.raise_for_status()
eid = e.json()['id']
try:
    r = s.get(f'{B}/edits/{eid}/listings')
    print('LISTINGS', r.status_code)
    r.raise_for_status()
    listings = r.json().get('listings', [])
    print('locales:', [x['language'] for x in listings])
    for listing in listings:
        lang = listing['language']
        for image_type in IMAGE_TYPES:
            r = s.get(f'{B}/edits/{eid}/listings/{lang}/{image_type}')
            if r.status_code != 200:
                print(f'{lang} {image_type}: HTTP {r.status_code} {r.text[:200]!r}')
                continue
            images = r.json().get('images', [])
            shas = [str(img.get('sha1', ''))[:12] for img in images]
            print(f'{lang} {image_type}: {len(images)} image(s) sha1={shas}')
finally:
    r = s.delete(f'{B}/edits/{eid}')
    print('DELETE probe edit', r.status_code)
