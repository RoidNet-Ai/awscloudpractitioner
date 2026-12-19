#!/usr/bin/env python3
"""Release an approved App Store version (manual release) via ASC API.
Guarded: exact bundle + version, state must be PENDING_DEVELOPER_RELEASE,
availability must cover all territories, products must be APPROVED.
No metadata, screenshot, or product changes. Modes: inspect | release.
"""
import os, sys, time, json
import jwt, requests
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else ''
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']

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
    r = requests.request(method, API + path, headers=h, params=params or None,
                         json=body, timeout=60)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code, flush=True)
    if r.status_code == 429:
        print('RATE_LIMITED stop'); sys.exit(2)
    if r.status_code >= 300:
        print(json.dumps(d)[:3000])
    return r.status_code, d

def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            _, d = call('GET', url, **params); first = False
        else:
            r = requests.get(url, headers={'Authorization': 'Bearer ' + token()}, timeout=60)
            print('GET next ->', r.status_code, flush=True)
            if r.status_code == 429:
                print('RATE_LIMITED stop'); sys.exit(2)
            d = r.json() if r.content else {}
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out

apps = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})
if not apps:
    print('BLOCKER app not found', BUNDLE); sys.exit(1)
app = apps[0]
print('APP', app['id'], app['attributes'].get('bundleId'), app['attributes'].get('name'))
assert app['attributes'].get('bundleId') == BUNDLE

versions = getall(f"/v1/apps/{app['id']}/appStoreVersions",
                  **{'filter[platform]': 'IOS', 'limit': 20})
ver = None
for v in versions:
    a = v['attributes']
    print('VERSION', a.get('versionString'), a.get('appStoreState'),
          a.get('appVersionState'), 'releaseType=', a.get('releaseType'), v['id'])
    if a.get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found', VERSION); sys.exit(1)
va = ver['attributes']
state = va.get('appStoreState') or va.get('appVersionState')

st, bd = call('GET', f"/v1/appStoreVersions/{ver['id']}/build")
b = (bd.get('data') or {}).get('attributes') or {}
print('BUILD', b.get('version'), b.get('processingState'))

st, av = call('GET', f"/v2/appAvailabilities/{app['id']}")
avid = (av.get('data') or {}).get('id')
total = avail = 0
if avid:
    tas = getall(f"/v2/appAvailabilities/{avid}/territoryAvailabilities", **{'limit': 200})
    total = len(tas)
    avail = sum(1 for t in tas if t['attributes'].get('available'))
print('TERRITORIES total=', total, 'available=', avail)

products = []
for g in getall(f"/v1/apps/{app['id']}/subscriptionGroups"):
    for sub in getall(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
        a = sub['attributes']
        products.append((a.get('productId'), a.get('state')))
for iap in getall(f"/v1/apps/{app['id']}/inAppPurchasesV2"):
    a = iap['attributes']
    products.append((a.get('productId'), a.get('state')))
for pid, pst in sorted(products):
    print('PRODUCT', pid, pst)
not_approved = [p for p in products if p[1] != 'APPROVED']
print('PRODUCTS total=', len(products), 'not_approved=', not_approved)

if MODE == 'inspect':
    print('DONE inspect state=', state); sys.exit(0)
if state == 'READY_FOR_SALE':
    print('ALREADY READY_FOR_SALE'); sys.exit(0)
if state != 'PENDING_DEVELOPER_RELEASE':
    print('BLOCKER state is', state, 'not PENDING_DEVELOPER_RELEASE'); sys.exit(1)
if not total or avail != total:
    print('BLOCKER availability incomplete', avail, '/', total); sys.exit(1)
if not products or not_approved:
    print('BLOCKER products not all approved'); sys.exit(1)
if b.get('processingState') != 'VALID':
    print('BLOCKER build not VALID'); sys.exit(1)

body = {'data': {'type': 'appStoreVersionReleaseRequests',
                 'relationships': {'appStoreVersion': {
                     'data': {'type': 'appStoreVersions', 'id': ver['id']}}}}}
st, d = call('POST', '/v1/appStoreVersionReleaseRequests', body)
print('RELEASE_REQUEST status=', st, 'id=', (d.get('data') or {}).get('id'))
if st >= 300:
    print('BLOCKER release request failed'); sys.exit(1)

for i in range(30):
    time.sleep(10)
    st, d = call('GET', f"/v1/appStoreVersions/{ver['id']}")
    a = (d.get('data') or {}).get('attributes') or {}
    cur = a.get('appStoreState') or a.get('appVersionState')
    print('READBACK', i + 1, cur, 'releaseType=', a.get('releaseType'), flush=True)
    if cur == 'READY_FOR_SALE':
        print('RELEASED READY_FOR_SALE version=', VERSION); sys.exit(0)
print('RELEASE_REQUEST_ACCEPTED state still processing; verify with asc_state')
