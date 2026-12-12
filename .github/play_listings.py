import json,os,sys,glob
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1]
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
e=s.post(B+'/edits',json={}); e.raise_for_status(); eid=e.json()['id']
M='fastlane/metadata/android'
# Muhammad's listing contact details (2026-12-12): the phone is for the
# store listings; privacy/terms URLs live in App content / ASC metadata.
CONTACT={'contactEmail':'info@roidnet.com','contactPhone':'+905510185488','contactWebsite':'https://roidnet.com/'}
r=s.get(f'{B}/edits/{eid}/details')
details=r.json() if r.ok else {}
print('LIVE details defaultLanguage=',details.get('defaultLanguage'),'contactEmail=',details.get('contactEmail'),'contactPhone=',details.get('contactPhone'),'contactWebsite=',details.get('contactWebsite'))
details.update(CONTACT)
details.setdefault('defaultLanguage','tr-TR')
r=s.put(f'{B}/edits/{eid}/details',json=details)
print('DETAILS',r.status_code,r.text[:300].replace('\n',' '))
details_ok=r.ok
ok=0
for d in sorted(os.listdir(M)):
    code='ar' if d=='ar-SA' else d
    rd=lambda f: open(f'{M}/{d}/{f}').read().strip() if os.path.exists(f'{M}/{d}/{f}') else None
    body={'language':code,'title':rd('title.txt'),'shortDescription':rd('short_description.txt'),'fullDescription':rd('full_description.txt')}
    r=s.put(f'{B}/edits/{eid}/listings/{code}',json=body)
    if r.ok: print(f'LOCALE {code}: ACCEPTED'); ok+=1
    else: print(f'LOCALE {code}: REJECTED {r.status_code} {r.text[:300]!r}')
r=s.post(f'{B}/edits/{eid}:commit')
print('COMMIT',r.status_code,r.text[:300].replace('\n',' '))
if not details_ok or ok<3 or not r.ok:
    sys.exit(1)
