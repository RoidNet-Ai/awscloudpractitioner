#!/usr/bin/env python3
"""Upload Play images: 8 phone screenshots + feature graphic + icon per locale.
en/ar designed sets; es from store/frames/google/es. Commit sending for review (no-parameter fallback for auto-review apps)."""
import os,sys,glob
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1] if len(sys.argv)>1 else 'com.roidnet.awscloudpractitioner'
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)

def commit_edit(s,B,eid):
    """Commit sending changes for review.

    For an app that has not been reviewed yet Play sends changes
    automatically and rejects the parameter outright:
    "Changes are sent for review automatically. The query parameter
    changesNotSentForReview must not be set."
    On that exact error, retry the same edit with no parameter.
    """
    r=s.post(f'{B}/edits/{eid}:commit',params={'changesNotSentForReview':'false'})
    print('COMMIT_SEND_FOR_REVIEW',r.status_code,r.text[:800])
    if not r.ok and 'changesNotSentForReview must not be set' in r.text:
        r=s.post(f'{B}/edits/{eid}:commit')
        print('COMMIT_NO_PARAM_AUTO_SEND',r.status_code,r.text[:800])
    return r
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
U=f'https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{pkg}'
e=s.post(B+'/edits',json={}); print('EDIT',e.status_code); e.raise_for_status(); eid=e.json()['id']
ICON='fastlane/metadata/android/en-US/images/icon.png'
JOBS={
 'en-US':[('icon',[ICON]),('featureGraphic',['fastlane/metadata/android/en-US/images/featureGraphic.png']),('phoneScreenshots',sorted(glob.glob('fastlane/metadata/android/en-US/images/phoneScreenshots/designed/*.png'))[:8])],
 'ar':[('icon',[ICON]),('featureGraphic',['fastlane/metadata/android/ar/images/featureGraphic.png']),('phoneScreenshots',sorted(glob.glob('fastlane/metadata/android/ar/images/phoneScreenshots/designed/*.png'))[:8])],
 'es-ES':[('icon',[ICON]),('featureGraphic',['fastlane/metadata/android/es-US/images/featureGraphic.png']),('phoneScreenshots',sorted(glob.glob('store/frames/google/es/*.png'))[:8])],
}
allok=True
for code,jobs in JOBS.items():
    for t,files in jobs:
        files=[f for f in files if os.path.exists(f)]
        print('IMAGES_SRC',code,t,files)
        if not files: print(f'IMAGES {code} {t}: none'); allok=False; continue
        r=s.delete(f'{B}/edits/{eid}/listings/{code}/{t}')
        print(f'IMAGES {code} {t} DELETE',r.status_code, r.text[:200] if not r.ok else '')
        n=0
        for f in files:
            r=s.post(f'{U}/edits/{eid}/listings/{code}/{t}?uploadType=media',data=open(f,'rb').read(),headers={'Content-Type':'image/png'})
            print(' UPLOAD',f,r.status_code, r.text[:250] if not r.ok else '')
            n+=1 if r.ok else 0
        print(f'IMAGES {code} {t}: uploaded {n}/{len(files)}'); allok=allok and n==len(files)
r=commit_edit(s,B,eid)
sys.exit(0 if allok and r.ok else 1)
