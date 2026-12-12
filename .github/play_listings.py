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
r=s.get(f'{B}/edits/{eid}/listings')
if r.ok:
    for l in r.json().get('listings',[]):
        print('LIVE',l.get('language'),'contactEmail=',l.get('contactEmail'),'contactPhone=',l.get('contactPhone'),'contactWebsite=',l.get('contactWebsite'))
else:
    print('LIVE listings read failed',r.status_code,r.text[:200])
ok=0
for d in sorted(os.listdir(M)):
    code='ar' if d=='ar-SA' else d
    rd=lambda f: open(f'{M}/{d}/{f}').read().strip() if os.path.exists(f'{M}/{d}/{f}') else None
    body={'language':code,'title':rd('title.txt'),'shortDescription':rd('short_description.txt'),'fullDescription':rd('full_description.txt'),**CONTACT}
    r=s.put(f'{B}/edits/{eid}/listings/{code}',json=body)
    if r.ok: print(f'LOCALE {code}: ACCEPTED'); ok+=1
    else: print(f'LOCALE {code}: REJECTED {r.status_code} {r.text[:300]!r}')
r=s.post(f'{B}/edits/{eid}:commit')
print('COMMIT',r.status_code,r.text[:300].replace('\n',' '))
