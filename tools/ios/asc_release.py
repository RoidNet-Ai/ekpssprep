#!/usr/bin/env python3
"""Release an approved App Store version held for manual release.
Owner ordered publishing 2026-12-15. Modes: inspect | release.
Release POSTs /v1/appStoreVersionReleaseRequests only when the version is
PENDING_DEVELOPER_RELEASE; already-live states are reported, never re-released.
Prints store errors verbatim."""
import os, sys, time, json
import jwt, requests

MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else '1.0.7'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']
LIVE_STATES = {'READY_FOR_SALE', 'PROCESSING_FOR_APP_STORE',
               'PENDING_APPLE_RELEASE', 'READY_FOR_DISTRIBUTION'}


def token():
    now = int(time.time())
    return jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': now,
                       'exp': now + 900, 'aud': 'appstoreconnect-v1'},
                      os.environ['ASC_KEY_P8'], algorithm='ES256',
                      headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})


def call(method, path, body=None, **params):
    h = {'Authorization': 'Bearer ' + token()}
    if body is not None:
        h['Content-Type'] = 'application/json'
    r = requests.request(method, API + path, headers=h, params=params, json=body)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code, flush=True)
    if r.status_code >= 300:
        print(json.dumps(d)[:6000], flush=True)
    return r.status_code, d


def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            _, d = call('GET', url, **params)
            first = False
        else:
            d = requests.get(url, headers={'Authorization': 'Bearer ' + token()}).json()
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out


def read_state(app, ver_id):
    _, d = call('GET', f'/v1/appStoreVersions/{ver_id}')
    a = (d.get('data') or {}).get('attributes') or {}
    print('VERSION_STATE', a.get('versionString'),
          'appStoreState=', a.get('appStoreState'),
          'appVersionState=', a.get('appVersionState'),
          'releaseType=', a.get('releaseType'),
          'earliestReleaseDate=', a.get('earliestReleaseDate'),
          'createdDate=', a.get('createdDate'), flush=True)
    return a


app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
print('APP', app, flush=True)
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    a = v['attributes']
    print('VERSION', a.get('versionString'), a.get('appStoreState'),
          a.get('appVersionState'), v['id'], flush=True)
    if a.get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found')
    sys.exit(1)

attrs = read_state(app, ver['id'])
_, bd = call('GET', f"/v1/appStoreVersions/{ver['id']}/build")
bdata = bd.get('data') or {}
print('BUILD attached', bdata.get('id'),
      (bdata.get('attributes') or {}).get('version'),
      (bdata.get('attributes') or {}).get('processingState'), flush=True)

for iap in getall(f'/v1/apps/{app}/inAppPurchasesV2'):
    a = iap['attributes']
    print('IAP', a.get('productId'), a.get('state'), flush=True)
for grp in getall(f'/v1/apps/{app}/subscriptionGroups'):
    for sub in getall(f"/v1/subscriptionGroups/{grp['id']}/subscriptions"):
        a = sub['attributes']
        print('SUBSCRIPTION', a.get('productId'), a.get('state'), flush=True)

state = attrs.get('appStoreState') or attrs.get('appVersionState')
if MODE == 'inspect':
    print('INSPECT_DONE state=', state)
    sys.exit(0)
if state in LIVE_STATES:
    print('ALREADY_LIVE state=', state, '- no release request sent')
    sys.exit(0)
if state != 'PENDING_DEVELOPER_RELEASE':
    print('BLOCKER unexpected state for release:', state)
    sys.exit(1)

body = {'data': {'type': 'appStoreVersionReleaseRequests',
                 'relationships': {'appStoreVersion': {
                     'data': {'type': 'appStoreVersions', 'id': ver['id']}}}}}
st, d = call('POST', '/v1/appStoreVersionReleaseRequests', body)
print('RELEASE_REQUEST status=', st, json.dumps(d)[:2000], flush=True)
if st >= 300:
    sys.exit(1)
time.sleep(5)
attrs = read_state(app, ver['id'])
print('RELEASE_DONE state=',
      attrs.get('appStoreState') or attrs.get('appVersionState'))
