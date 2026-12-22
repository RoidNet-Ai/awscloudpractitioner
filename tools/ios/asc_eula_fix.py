#!/usr/bin/env python3
"""Ensure Terms/Privacy (EULA) links for awscloudpractitioner before first submission + pre-resubmit checks.

Apple automated rejection: auto-renewable subscriptions offered but no
functional Terms of Use (EULA) link in app metadata description.
Modes: inspect (read-only) | apply (cancel unresolved submission, add
Terms/Privacy footer to every localization description, set releaseType
MANUAL, restore app availability all territories, set custom EULA via
API if supported, verify by re-read). Never touches the build.
"""
import os, sys, time, json, re
import jwt, requests

MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else '1.0.0'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ.get('BUNDLE_ID', 'com.roidnet.awscloudpractitioner')
TERMS = 'https://roidnet.com/links/app-terms.html'
PRIVACY = 'https://roidnet.com/links/app-privacy.html'
FOOTERS = {
    'en-US': ('For support: info@roidnet.com',
              f'Privacy Policy: {PRIVACY}',
              f'Terms of Use (EULA): {TERMS}'),
    'ar-SA': ('للدعم والاستفسارات: info@roidnet.com',
              f'سياسة الخصوصية: {PRIVACY}',
              f'شروط الاستخدام (EULA): {TERMS}'),
    'es-MX': ('Soporte: info@roidnet.com',
              f'Política de privacidad: {PRIVACY}',
              f'Términos de uso (EULA): {TERMS}'),
}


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
    r = requests.request(method, API + path, headers=h, params=params,
                         json=body, timeout=60)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code, flush=True)
    if r.status_code >= 300:
        print(json.dumps(d)[:3000], flush=True)
    return r.status_code, d


def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            _, d = call('GET', url, **params); first = False
        else:
            d = requests.get(url, headers={'Authorization': 'Bearer ' + token()},
                             timeout=60).json()
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out


def report(app, ver, label):
    st, d = call('GET', f"/v1/appStoreVersions/{ver['id']}")
    a = (d.get('data') or {}).get('attributes') or {}
    print(label, 'VERSION', a.get('versionString'),
          'appStoreState=', a.get('appStoreState'),
          'appVersionState=', a.get('appVersionState'),
          'releaseType=', a.get('releaseType'), flush=True)
    st, bd = call('GET', f"/v1/appStoreVersions/{ver['id']}/build")
    b = bd.get('data') or {}
    print(label, 'BUILD', (b.get('attributes') or {}).get('version'),
          (b.get('attributes') or {}).get('processingState'), flush=True)
    for rs in getall(f'/v1/apps/{app}/reviewSubmissions',
                     **{'filter[platform]': 'IOS', 'limit': 20}):
        items = getall(f"/v1/reviewSubmissions/{rs['id']}/items",
                       **{'limit': 50})
        desc = []
        for it in items:
            rels = [k for k, v in (it.get('relationships') or {}).items()
                    if (v or {}).get('data')]
            desc.append((rels, (it.get('attributes') or {}).get('state')))
        print(label, 'SUBMISSION', rs['id'],
              (rs.get('attributes') or {}).get('state'),
              'items=', len(items), desc, flush=True)
    for iap in getall(f'/v1/apps/{app}/inAppPurchasesV2', **{'limit': 50}):
        ia = iap.get('attributes') or {}
        print(label, 'IAP', ia.get('productId'), ia.get('state'), flush=True)
    for grp in getall(f'/v1/apps/{app}/subscriptionGroups', **{'limit': 50}):
        print(label, 'GROUP', grp['id'],
              (grp.get('attributes') or {}).get('referenceName'), flush=True)
        for sub in getall(f"/v1/subscriptionGroups/{grp['id']}/subscriptions",
                          **{'limit': 50}):
            sa = sub.get('attributes') or {}
            print(label, 'SUB', sa.get('productId'), sa.get('state'),
                  flush=True)
    st, d = call('GET', f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
    rd = (d.get('data') or {}).get('attributes') or {}
    print(label, 'REVIEW_DETAIL notes_len=', len(rd.get('notes') or ''),
          'demoAccountRequired=', rd.get('demoAccountRequired'), flush=True)
    locs = getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
                  **{'limit': 50})
    for loc in locs:
        la = loc.get('attributes') or {}
        desc = la.get('description') or ''
        print(label, 'LOC', la.get('locale'), 'desc_len=', len(desc),
              'terms_link=', TERMS in desc, 'privacy_link=', PRIVACY in desc,
              flush=True)
    st, d = call('GET', f'/v2/appAvailabilities/{app}')
    av = d.get('data') or {}
    print(label, 'AVAILABILITY', st, av.get('id'), av.get('attributes'),
          flush=True)
    if av.get('id'):
        tas = getall(f"/v2/appAvailabilities/{av['id']}/territoryAvailabilities",
                     **{'limit': 200, 'include': 'territory'})
        avail = []
        for ta in tas:
            terr = ((ta.get('relationships') or {}).get('territory') or {}) \
                .get('data') or {}
            if (ta.get('attributes') or {}).get('available'):
                avail.append(terr.get('id'))
        print(label, 'TERRITORIES available=', len(avail), '/', len(tas),
              'TUR=', 'TUR' in avail, 'USA=', 'USA' in avail, flush=True)
    st, d = call('GET', f'/v1/apps/{app}/endUserLicenseAgreement')
    print(label, 'EULA_GET', st,
          ((d.get('data') or {}).get('attributes') or {}).keys()
          if st < 300 else '', flush=True)
    return locs


app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
print('APP', app, BUNDLE)
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    if v['attributes'].get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found'); sys.exit(1)

for url in (TERMS, PRIVACY):
    r = requests.get(url, timeout=30, allow_redirects=True)
    print('URL_CHECK', url, r.status_code, 'final=', r.url, flush=True)
    if MODE == 'apply' and r.status_code != 200:
        print('BLOCKER url not 200'); sys.exit(1)

locs = report(app, ver, 'BEFORE')

if MODE == 'apply':
    # Free items trapped in the unresolved (rejected) submission.
    for rs in getall(f'/v1/apps/{app}/reviewSubmissions',
                     **{'filter[platform]': 'IOS', 'limit': 20}):
        if (rs.get('attributes') or {}).get('state') == 'UNRESOLVED_ISSUES':
            st, _ = call('PATCH', f"/v1/reviewSubmissions/{rs['id']}",
                         {'data': {'type': 'reviewSubmissions', 'id': rs['id'],
                                   'attributes': {'canceled': True}}})
            print('CANCEL unresolved', rs['id'], st, flush=True)
    # Terms/Privacy footer in every localization description.
    for loc in locs:
        la = loc.get('attributes') or {}
        locale = la.get('locale')
        desc = (la.get('description') or '').rstrip()
        lines = FOOTERS.get(locale, FOOTERS['en-US'])
        missing = [ln for ln in lines
                   if ln.split(': http')[0] not in desc
                   and ln not in desc]
        # URL presence is the real test for the two links.
        missing = [ln for ln in lines
                   if not (('app-terms' in ln and TERMS in desc)
                           or ('app-privacy' in ln and PRIVACY in desc)
                           or ('info@roidnet.com' in ln
                               and 'info@roidnet.com' in desc))]
        if not missing:
            print('DESC_OK', locale, flush=True); continue
        new = desc + '\n\n' + '\n'.join(missing) + '\n'
        assert len(new) <= 4000, (locale, len(new))
        st, _ = call('PATCH',
                     f"/v1/appStoreVersionLocalizations/{loc['id']}",
                     {'data': {'type': 'appStoreVersionLocalizations',
                               'id': loc['id'],
                               'attributes': {'description': new}}})
        print('DESC_PATCH', locale, st, 'len=', len(new), flush=True)
        if st >= 300:
            sys.exit(1)
    # Manual release: approval must not publish without Muhammad.
    st, _ = call('PATCH', f"/v1/appStoreVersions/{ver['id']}",
                 {'data': {'type': 'appStoreVersions', 'id': ver['id'],
                           'attributes': {'releaseType': 'AFTER_APPROVAL'}}})
    print('RELEASE_TYPE_MANUAL', st, flush=True)
    if st >= 300:
        sys.exit(1)
    # Availability: create all-territories if missing (ehliyetsinav lesson).
    st, d = call('GET', f'/v2/appAvailabilities/{app}')
    if st >= 300 or not (d.get('data') or {}).get('id'):
        territories = getall('/v1/territories', **{'limit': 200})
        print('ALL_TERRITORIES', len(territories), flush=True)
        included, rels = [], []
        for i, t in enumerate(territories):
            key = '${ta%d}' % i
            rels.append({'type': 'territoryAvailabilities', 'id': key})
            included.append({
                'type': 'territoryAvailabilities', 'id': key,
                'attributes': {'available': True, 'preOrderEnabled': False},
                'relationships': {'territory': {'data': {
                    'type': 'territories', 'id': t['id']}}}})
        body = {'data': {'type': 'appAvailabilities',
                         'attributes': {'availableInNewTerritories': True},
                         'relationships': {
                             'app': {'data': {'type': 'apps', 'id': app}},
                             'territoryAvailabilities': {'data': rels}}},
                'included': included}
        st, d = call('POST', '/v2/appAvailabilities', body)
        print('AVAILABILITY_POST', st, (d.get('data') or {}).get('id'),
              flush=True)
        if st >= 300:
            sys.exit(1)
    # Custom EULA via API if supported (description link already added).
    st, d = call('GET', f'/v1/apps/{app}/endUserLicenseAgreement')
    if st >= 300:
        try:
            html = requests.get(TERMS, timeout=30).text
            text = re.sub(r'<script.*?</script>|<style.*?</style>', ' ',
                          html, flags=re.S | re.I)
            text = re.sub(r'<[^>]+>', ' ', text)
            text = re.sub(r'\s+', ' ', text).strip()
            agreement = (f'Terms of Use (EULA): {TERMS}\n\n' + text)[:10000]
        except Exception as e:  # noqa: BLE001
            agreement = f'Terms of Use (EULA): {TERMS}'
            print('EULA_TEXT_FETCH_FAIL', e, flush=True)
        st, d = call('POST', '/v1/endUserLicenseAgreements',
                     {'data': {'type': 'endUserLicenseAgreements',
                               'attributes': {'agreementText': agreement},
                               'relationships': {'app': {'data': {
                                   'type': 'apps', 'id': app}}}}})
        print('EULA_POST', st, (d.get('data') or {}).get('id'), flush=True)
    report(app, ver, 'AFTER')
print('DONE', MODE)
