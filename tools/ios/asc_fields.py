#!/usr/bin/env python3
"""Fill/verify every API-exposable ASC store field for awscloudpractitioner.
Modes: inspect (read-only) | apply (patch/create missing, then read back).
Never uploads a build, never submits for review.
Sources: fastlane/metadata/ios/<locale>/* (name/subtitle/keywords/description/
promotional/support/marketing/privacy). Copyright: live company template, kept as-is.
Category: EDUCATION primary, no secondary (docs/store/store-forms.md).
"""
import os,sys,time,json,glob,hashlib,re
import jwt,requests
MODE=sys.argv[1] if len(sys.argv)>1 else 'inspect'
API='https://api.appstoreconnect.apple.com'
BUNDLE=os.environ.get('BUNDLE_ID','com.roidnet.awscloudpractitioner')
LOCALES=['en-US','ar-SA','es-MX']
COPYRIGHT='2026 ROID GRUP E-TICARET LIMITED SIRKETI'  # live template on this app; keep, never downgrade
PRIVACY='https://roidnet.com/links/app-privacy.html'
def token():
    now=int(time.time())
    return jwt.encode({'iss':os.environ['ASC_ISSUER_ID'],'iat':now,'exp':now+900,'aud':'appstoreconnect-v1'},os.environ['ASC_KEY_P8'],algorithm='ES256',headers={'kid':os.environ['ASC_KEY_ID'],'typ':'JWT'})
def call(method,path,body=None,**params):
    h={'Authorization':'Bearer '+token()}
    if body is not None: h['Content-Type']='application/json'
    r=requests.request(method,API+path,headers=h,params=params or None,json=body,timeout=120)
    d=r.json() if r.content else {}
    print(method,path,'->',r.status_code,flush=True)
    if r.status_code>=300: print(' ERR',json.dumps(d)[:1200],flush=True)
    return r.status_code,d
def getall(path,**params):
    out,url,first=[],path,True
    while url:
        if first:
            st,d=call('GET',url,**params); first=False
            if st>=300: return out
        else:
            d=requests.get(url,headers={'Authorization':'Bearer '+token()},timeout=60).json()
        out+=d.get('data',[]); url=(d.get('links') or {}).get('next')
    return out
def meta(loc,name):
    p=f'fastlane/metadata/ios/{loc}/{name}'
    return open(p,encoding='utf-8').read().strip() if os.path.exists(p) else None
def field(name,before,want):
    print(f'FIELD {name} before={before!r} want={want!r} match={before==want}',flush=True)
    return before==want
def patch(resource,rid,attrs=None,rels=None):
    if MODE!='apply':
        print(' WOULD_PATCH',resource,rid,attrs,rels); return 0
    data={'type':resource,'id':rid}
    if attrs: data['attributes']=attrs
    if rels: data['relationships']=rels
    st,_=call('PATCH',f'/v1/{resource}/{rid}',{'data':data})
    return st
def main():
    app=getall('/v1/apps',**{'filter[bundleId]':BUNDLE})[0]
    aid=app['id']; print('APP',aid,app['attributes'])
    # content rights
    if not field('contentRightsDeclaration',app['attributes'].get('contentRightsDeclaration'),'DOES_NOT_USE_THIRD_PARTY_CONTENT'):
        patch('apps',aid,{'contentRightsDeclaration':'DOES_NOT_USE_THIRD_PARTY_CONTENT'})
    infos=getall(f'/v1/apps/{aid}/appInfos')
    info=infos[0]
    st,d=call('GET',f"/v1/appInfos/{info['id']}",include='primaryCategory,secondaryCategory,primarySubcategoryOne,primarySubcategoryTwo')
    rels=(d.get('data') or {}).get('relationships') or {}
    for k in ('primaryCategory','secondaryCategory','primarySubcategoryOne','primarySubcategoryTwo'):
        print('CATEGORY',k,((rels.get(k) or {}).get('data') or {}).get('id'))
    prim=((rels.get('primaryCategory') or {}).get('data') or {}).get('id')
    if not field('primaryCategory',prim,'EDUCATION'):
        patch('appInfos',info['id'],rels={'primaryCategory':{'data':{'type':'appCategories','id':'EDUCATION'}}})
    # age rating
    st,d=call('GET',f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
    age=(d.get('data') or {}); print('AGE_RATING',age.get('id'),age.get('attributes'))
    # appInfo localizations
    ilocs={l['attributes']['locale']:l for l in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations",**{'limit':50})}
    print('APPINFO_LOCALES',sorted(ilocs))
    for loc in LOCALES:
        want={'name':meta(loc,'name.txt'),'subtitle':meta(loc,'subtitle.txt'),'privacyPolicyUrl':PRIVACY}
        cur=ilocs.get(loc)
        if cur is None:
            print(f'FIELD appInfoLoc[{loc}] before=MISSING want={want!r}')
            if MODE=='apply':
                st,d=call('POST','/v1/appInfoLocalizations',{'data':{'type':'appInfoLocalizations','attributes':dict(locale=loc,**want),'relationships':{'appInfo':{'data':{'type':'appInfos','id':info['id']}}}}})
                if st<300: ilocs[loc]=d['data']
        else:
            diff={k:v for k,v in want.items() if not field(f'appInfoLoc[{loc}].{k}',cur['attributes'].get(k),v)}
            if diff: patch('appInfoLocalizations',cur['id'],diff)
    # version
    vers=getall(f'/v1/apps/{aid}/appStoreVersions',**{'filter[platform]':'IOS','limit':20})
    for v in vers: print('VERSION',v['attributes'].get('versionString'),v['attributes'].get('appStoreState'),'copyright=',repr(v['attributes'].get('copyright')),'releaseType=',v['attributes'].get('releaseType'),'id=',v['id'])
    ver=next((v for v in vers if v['attributes'].get('appStoreState')=='PREPARE_FOR_SUBMISSION'),vers[0])
    va=ver['attributes']
    diff={}
    if not field('version.copyright',va.get('copyright'),COPYRIGHT): diff['copyright']=COPYRIGHT
    if not field('version.releaseType',va.get('releaseType'),'MANUAL'): diff['releaseType']='MANUAL'
    if diff: patch('appStoreVersions',ver['id'],diff)
    # review detail
    st,d=call('GET',f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
    ra=(d.get('data') or {}).get('attributes') or {}
    print('REVIEW_DETAIL',{k:ra.get(k) for k in ('contactFirstName','contactLastName','contactEmail','contactPhone','demoAccountRequired')},'notes_len=',len(ra.get('notes') or ''))
    # version localizations
    vlocs={l['attributes']['locale']:l for l in getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",**{'limit':50})}
    print('VERSION_LOCALES',sorted(vlocs))
    for loc in LOCALES:
        desc=re.sub(r'[\u2600-\u27BF\uFE0F\U0001F000-\U0001FAFF] ?','',(meta(loc,'description.txt') or '').replace('\u2705','-'))
        want={'description':desc,'keywords':meta(loc,'keywords.txt'),'promotionalText':meta(loc,'promotional_text.txt'),'supportUrl':meta(loc,'support_url.txt'),'marketingUrl':meta(loc,'marketing_url.txt')}
        print(f'WANT {loc} desc_len={len(desc)} keywords_len={len(want["keywords"] or "")} keywords_bytes={len((want["keywords"] or "").encode())} promo_len={len(want["promotionalText"] or "")} terms_in_desc={"app-terms" in desc} privacy_in_desc={"app-privacy" in desc}')
        cur=vlocs.get(loc)
        if cur is None:
            print(f'FIELD versionLoc[{loc}] before=MISSING')
            if MODE=='apply':
                st,d=call('POST','/v1/appStoreVersionLocalizations',{'data':{'type':'appStoreVersionLocalizations','attributes':dict(locale=loc,**want),'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':ver['id']}}}}})
                if st<300: vlocs[loc]=d['data']
                else:
                    # keywords byte-limit fallback
                    kw=want['keywords']
                    while len(kw.encode())>100: kw=kw.rsplit(',',1)[0]
                    print('KEYWORDS_FALLBACK',loc,len(kw),len(kw.encode()),kw)
                    want['keywords']=kw
                    st,d=call('POST','/v1/appStoreVersionLocalizations',{'data':{'type':'appStoreVersionLocalizations','attributes':dict(locale=loc,**want),'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':ver['id']}}}}})
                    if st<300: vlocs[loc]=d['data']
        else:
            diff={}
            for k,v in want.items():
                before=cur['attributes'].get(k)
                label=f'versionLoc[{loc}].{k}'
                if k=='description':
                    print(f'FIELD {label} before_len={len(before or "")} want_len={len(v or "")} match={before==v} terms={"app-terms" in (before or "")} privacy={"app-privacy" in (before or "")}')
                    if before!=v: diff[k]=v
                elif not field(label,before,v): diff[k]=v
            if diff:
                st=patch('appStoreVersionLocalizations',cur['id'],diff)
                if MODE=='apply' and st>=300 and 'keywords' in diff:
                    kw=diff['keywords']
                    while len(kw.encode())>100: kw=kw.rsplit(',',1)[0]
                    print('KEYWORDS_FALLBACK',loc,len(kw),len(kw.encode()),kw)
                    diff['keywords']=kw
                    patch('appStoreVersionLocalizations',cur['id'],diff)
    # screenshots per locale (report; upload es designed sets if missing in apply)
    for loc in LOCALES:
        cur=vlocs.get(loc)
        if not cur: print('SCREENSHOTS',loc,'NO_LOC'); continue
        sets={}
        for s in getall(f"/v1/appStoreVersionLocalizations/{cur['id']}/appScreenshotSets",**{'limit':50}):
            shots=getall(f"/v1/appScreenshotSets/{s['id']}/appScreenshots",**{'limit':50})
            states={}
            for sh in shots:
                stt=(sh['attributes'].get('assetDeliveryState') or {}).get('state'); states[stt]=states.get(stt,0)+1
            sets[s['attributes'].get('screenshotDisplayType')]=(s,shots,states)
            print('SCREENSHOT_SET',loc,s['attributes'].get('screenshotDisplayType'),'count=',len(shots),states)
        if MODE=='apply' and loc=='es-MX':
            for dtype,pat in [('APP_IPHONE_67','fastlane/screenshots/es-MX/designed/[0-9]*.png'),('APP_IPHONE_61','fastlane/screenshots/es-MX/designed-1179x2556/[0-9]*.png')]:
                files=sorted(glob.glob(pat))[:10]
                have=len(sets.get(dtype,(None,[],{}))[1])
                print('ES_UPLOAD',dtype,'have=',have,'files=',len(files))
                if have>=10 or len(files)<10: continue
                if dtype in sets: set_id=sets[dtype][0]['id']
                else:
                    st,d=call('POST','/v1/appScreenshotSets',{'data':{'type':'appScreenshotSets','attributes':{'screenshotDisplayType':dtype},'relationships':{'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':cur['id']}}}}})
                    if st>=300: continue
                    set_id=d['data']['id']
                for f in files[have:]:
                    data=open(f,'rb').read()
                    st,d=call('POST','/v1/appScreenshots',{'data':{'type':'appScreenshots','attributes':{'fileName':os.path.basename(f),'fileSize':len(data)},'relationships':{'appScreenshotSet':{'data':{'type':'appScreenshotSets','id':set_id}}}}})
                    if st>=300: continue
                    shot=d['data']
                    for op in shot['attributes'].get('uploadOperations',[]):
                        headers={h['name']:h['value'] for h in op.get('requestHeaders',[])}
                        r=requests.request(op['method'],op['url'],headers=headers,data=data[op['offset']:op['offset']+op['length']],timeout=300)
                        print(' chunk',f,r.status_code)
                    call('PATCH',f"/v1/appScreenshots/{shot['id']}",{'data':{'type':'appScreenshots','id':shot['id'],'attributes':{'uploaded':True,'sourceFileChecksum':hashlib.md5(data).hexdigest()}}})
    # availability
    st,d=call('GET',f'/v2/appAvailabilities/{aid}')
    print('AVAILABILITY',st,(d.get('data') or {}).get('attributes'))
    if (d.get('data') or {}).get('id'):
        tas=getall(f"/v2/appAvailabilities/{d['data']['id']}/territoryAvailabilities",**{'limit':200})
        print('TERRITORIES total=',len(tas),'available=',sum(1 for t in tas if t['attributes'].get('available')))
    # pricing (free)
    st,d=call('GET',f'/v1/apps/{aid}/appPriceSchedule',include='baseTerritory,manualPrices')
    print('PRICE_SCHEDULE',st,json.dumps(d)[:2000])
    if MODE=='apply' and st>=300:
        pts=getall(f'/v1/apps/{aid}/appPricePoints',**{'filter[territory]':'USA','limit':200})
        free=[p for p in pts if str(p['attributes'].get('customerPrice')) in ('0','0.00','0.0')]
        print('FREE_PRICE_POINTS',[(p['id'],p['attributes']) for p in free[:3]],'total_points=',len(pts))
        if free:
            body={'data':{'type':'appPriceSchedules','relationships':{'app':{'data':{'type':'apps','id':aid}},'baseTerritory':{'data':{'type':'territories','id':'USA'}},'manualPrices':{'data':[{'type':'appPrices','id':'${freeprice}'}]}}},'included':[{'type':'appPrices','id':'${freeprice}','attributes':{'startDate':None},'relationships':{'appPricePoint':{'data':{'type':'appPricePoints','id':free[0]['id']}}}}]}
            call('POST','/v1/appPriceSchedules',body)
    print('DONE',MODE)
    return 0
if __name__=='__main__': sys.exit(main())
