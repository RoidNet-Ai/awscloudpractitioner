#!/usr/bin/env python3
"""Compare and push the repo's prepared Apple listing text (name, subtitle,
description, keywords) to App Store Connect.

Modes:
  inspect  read live ASC values and print what differs; writes nothing
  apply    PATCH only the fields that differ, then read back and print

Never creates apps or versions, never touches screenshots, pricing, products,
review submission or the build. Refuses values over Apple's limits.
"""
import json, os, sys, time

import jwt
import requests

API = 'https://api.appstoreconnect.apple.com'
PAYLOAD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'listing-sync.json')
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
LIMITS = {'name': 30, 'subtitle': 30, 'keywords': 100, 'description': 4000}
EDITABLE = {'PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED'}


def token():
    now = int(time.time())
    return jwt.encode(
        {'iss': os.environ['ASC_ISSUER_ID'], 'iat': now, 'exp': now + 900, 'aud': 'appstoreconnect-v1'},
        os.environ['ASC_KEY_P8'], algorithm='ES256',
        headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})


def call(method, path, body=None, **params):
    r = requests.request(method, API + path, headers={'Authorization': 'Bearer ' + token()},
                         params=params or None, json=body, timeout=60)
    data = r.json() if r.content else {}
    return r.status_code, data


def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            st, d = call('GET', url, **params)
            first = False
            if st >= 300:
                print('GET_FAIL', path, st, json.dumps(d)[:400])
                return out
        else:
            d = requests.get(url, headers={'Authorization': 'Bearer ' + token()}, timeout=60).json()
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out


def size(field, value):
    return len(value.encode('utf-8')) if field == 'keywords' else len(value)


def check(field, value, where):
    if size(field, value) > LIMITS[field]:
        raise SystemExit(f'REFUSED {where} {field}: {size(field, value)} over {LIMITS[field]}')
    if any(ord(c) > 0x2100 for c in value) and field != 'description':
        pass
    return value


def patch(resource, rid, attrs, where):
    if MODE != 'apply':
        print('WOULD_PATCH', where, ','.join(sorted(attrs)))
        return None
    st, d = call('PATCH', f'/v1/{resource}/{rid}', {'data': {'type': resource, 'id': rid, 'attributes': attrs}})
    print('PATCH', where, ','.join(sorted(attrs)), '->', st, '' if st < 300 else json.dumps(d)[:500])
    return st


def main():
    payload = json.load(open(PAYLOAD))
    summary = []
    for app in payload['apps']:
        bundle = app['bundleId']
        apps = getall('/v1/apps', **{'filter[bundleId]': bundle})
        if not apps:
            print('APP_NOT_FOUND', bundle)
            summary.append({'bundle': bundle, 'found': False})
            continue
        app_id = apps[0]['id']
        print('APP', bundle, 'id=', app_id, 'name=', apps[0]['attributes'].get('name'))
        infos = getall(f'/v1/apps/{app_id}/appInfos')
        info = infos[0] if infos else None
        if not info:
            print('NO_APPINFO', bundle)
            summary.append({'bundle': bundle, 'found': True, 'appinfo': False})
            continue
        print('APPINFO', info['id'], info['attributes'].get('state'))
        info_locs = {l['attributes']['locale']: l for l in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations")}
        versions = getall(f'/v1/apps/{app_id}/appStoreVersions', **{'filter[platform]': 'IOS', 'limit': 20})
        for v in versions:
            a = v['attributes']
            print('VERSION', a.get('versionString'), a.get('appStoreState'), a.get('createdDate'), 'id=', v['id'])
        target = None
        for v in versions:
            if v['attributes'].get('appStoreState') in EDITABLE:
                target = v
                break
        if target is None:
            target = versions[0] if versions else None
        if target is None:
            print('NO_VERSION', bundle)
            summary.append({'bundle': bundle, 'found': True, 'version': False})
            continue
        ver_state = target['attributes'].get('appStoreState')
        print('TARGET_VERSION', target['attributes'].get('versionString'), ver_state, 'id=', target['id'],
              'editable=', ver_state in EDITABLE)
        ver_locs = {l['attributes']['locale']: l for l in getall(f"/v1/appStoreVersions/{target['id']}/appStoreVersionLocalizations", **{'limit': 50})}
        row = {'bundle': bundle, 'app': app['app'], 'found': True, 'version': target['attributes'].get('versionString'),
               'version_state': ver_state, 'editable': ver_state in EDITABLE, 'locales': {}}
        for locale, fields in app['locales'].items():
            entry = {}
            il = info_locs.get(locale)
            vl = ver_locs.get(locale)
            print('LOCALES', locale, 'appinfo_loc=', bool(il), 'version_loc=', bool(vl))
            if not il and not vl:
                row['locales'][locale] = {'present': False}
                continue
            live = {}
            if il:
                live['name'] = il['attributes'].get('name') or ''
                live['subtitle'] = il['attributes'].get('subtitle') or ''
                print('LIVE_VALUE', locale, 'name', json.dumps(live['name'], ensure_ascii=False))
                print('LIVE_VALUE', locale, 'subtitle', json.dumps(live['subtitle'], ensure_ascii=False))
            if vl:
                live['description'] = vl['attributes'].get('description') or ''
                live['keywords'] = vl['attributes'].get('keywords') or ''
            entry['live'] = {}
            for field, want in fields.items():
                check(field, want, f'{bundle}/{locale}')
                have = live.get(field, '')
                same = have == want
                entry['live'][field] = {'same': same, 'live_len': size(field, have), 'want_len': size(field, want)}
                print('FIELD', locale, field, 'same=', same, 'live=', size(field, have), 'want=', size(field, want))
                if same:
                    continue
                attrs = {field: want}
                if field in ('name', 'subtitle'):
                    if not il:
                        print('NO_APPINFO_LOC', locale, field)
                        entry['live'][field]['result'] = 'no_appinfo_localization'
                        continue
                    st = patch('appInfoLocalizations', il['id'], attrs, f'{locale}/{field}')
                else:
                    if not vl:
                        print('NO_VERSION_LOC', locale, field)
                        entry['live'][field]['result'] = 'no_version_localization'
                        continue
                    if ver_state not in EDITABLE:
                        print('NOT_EDITABLE', locale, field, ver_state)
                        entry['live'][field]['result'] = f'not_editable:{ver_state}'
                        continue
                    st = patch('appStoreVersionLocalizations', vl['id'], attrs, f'{locale}/{field}')
                entry['live'][field]['result'] = 'patched' if MODE == 'apply' and st is not None and st < 300 else ('would_patch' if MODE != 'apply' else f'error:{st}')
            if MODE == 'apply':
                il2 = info_locs.get(locale)
                vl2 = ver_locs.get(locale)
                back = {}
                if il2:
                    st, d = call('GET', f"/v1/appInfoLocalizations/{il2['id']}")
                    a = (d.get('data') or {}).get('attributes') or {}
                    back['name'] = a.get('name') or ''
                    back['subtitle'] = a.get('subtitle') or ''
                if vl2:
                    st, d = call('GET', f"/v1/appStoreVersionLocalizations/{vl2['id']}")
                    a = (d.get('data') or {}).get('attributes') or {}
                    back['description'] = a.get('description') or ''
                    back['keywords'] = a.get('keywords') or ''
                entry['readback'] = {}
                for field, want in fields.items():
                    got = back.get(field, '')
                    entry['readback'][field] = {'matches_repo': got == want, 'len': size(field, got)}
                    print('READBACK', locale, field, 'matches_repo=', got == want, 'len=', size(field, got),
                          'value=', got if field != 'description' else got[:60] + '...')
            row['locales'][locale] = entry
        summary.append(row)
    print('SUMMARY_JSON', json.dumps(summary, ensure_ascii=False))


main()
