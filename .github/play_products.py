#!/usr/bin/env python3
"""Inspect/create/activate all Play products (idempotent).
Subscriptions pro_weekly/pro_monthly/pro_yearly/pro_yrdisc (auto-renewing
base plans weekly/monthly/yearly/yearly-discount) and one-time products
pro_lifetime/pro_lifetime_discount. USD base prices 4.99/9.99/39.99/
24.99/49.99/29.99; regional prices via pricing:convertRegionPrices
(single base price, Google equalizes; no TRY override). Listings
en-US/ar/es-ES (repo es-US folder; Play listing locale is es-ES).
Modes: inspect|apply. Never submits for review (product APIs are
separate from edits). Subscription offers are inspected and reported;
the welcome discount is a separate product (pro_yrdisc /
pro_lifetime_discount), so no offer object is created."""
import json,sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
pkg=sys.argv[1] if len(sys.argv)>1 else 'com.roidnet.awscloudpractitioner'
mode=sys.argv[2] if len(sys.argv)>2 else 'inspect'
c=service_account.Credentials.from_service_account_file('play-sa.json',scopes=['https://www.googleapis.com/auth/androidpublisher'])
s=AuthorizedSession(c)
B=f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
TARGETS={'pro_weekly':4.99,'pro_monthly':9.99,'pro_yearly':39.99,'pro_yrdisc':24.99,'pro_lifetime':49.99,'pro_lifetime_discount':29.99}
PERIODS={'pro_weekly':'P1W','pro_monthly':'P1M','pro_yearly':'P1Y','pro_yrdisc':'P1Y'}
BASE_PLANS={'pro_weekly':'weekly','pro_monthly':'monthly','pro_yearly':'yearly','pro_yrdisc':'yearly-discount'}
TITLES={
 'pro_weekly':{'en-US':('Pro Weekly','Unlock all questions for a week'),'ar':('Pro أسبوعي','افتح كل الأسئلة لمدة أسبوع'),'es-ES':('Pro Semanal','Desbloquea todo por una semana')},
 'pro_monthly':{'en-US':('Pro Monthly','Unlock all questions for a month'),'ar':('Pro شهري','افتح كل الأسئلة لمدة شهر'),'es-ES':('Pro Mensual','Desbloquea todo por un mes')},
 'pro_yearly':{'en-US':('Pro Yearly','Unlock all questions for a year'),'ar':('Pro سنوي','افتح كل الأسئلة لمدة سنة'),'es-ES':('Pro Anual','Desbloquea todo por un año')},
 'pro_yrdisc':{'en-US':('Pro Yearly (Welcome)','Welcome price: all questions, a year'),'ar':('Pro سنوي (ترحيبي)','سعر ترحيبي: كل الأسئلة لمدة سنة'),'es-ES':('Pro Anual (Bienvenida)','Precio de bienvenida: todo un año')},
 'pro_lifetime':{'en-US':('Pro Lifetime','Unlock all questions forever'),'ar':('Pro مدى الحياة','افتح كل الأسئلة للأبد'),'es-ES':('Pro De por vida','Desbloquea todo para siempre')},
 'pro_lifetime_discount':{'en-US':('Pro Lifetime (Welcome)','Welcome price: all questions forever'),'ar':('Pro مدى الحياة (ترحيبي)','سعر ترحيبي: كل الأسئلة للأبد'),'es-ES':('Pro Vitalicio (Bienvenida)','Bienvenida: todo para siempre')},
}
def money(v,cur='USD'):
    u=int(v); n=int(round((v-u)*1e9)); q={'currencyCode':cur,'units':str(u)}
    if n: q['nanos']=n
    return q
def val(p): return int(p.get('units','0'))+p.get('nanos',0)/1e9 if p else None
def convert(usd):
    r=s.post(B+'/pricing:convertRegionPrices',json={'price':money(usd)})
    print('CONVERT',usd,r.status_code, r.text[:500] if not r.ok else '')
    if not r.ok: return {},None
    d=r.json(); conv={rc:(v.get('price') if isinstance(v,dict) else v) for rc,v in d.get('convertedRegionPrices',{}).items()}; return conv,d.get('convertedOtherRegionsPrice',{})
def listings(suf,benefits=False):
    out=[]
    for lang,(title,desc) in TITLES[suf].items():
        item={'languageCode':lang,'title':title,'description':desc}
        if benefits: item['benefits']=['Unlock all questions']
        out.append(item)
    return out
def inspect():
    r=s.get(B+'/subscriptions'); print('SUBS',r.status_code, r.text[:500] if not r.ok else '')
    subs={x['productId']:x for x in r.json().get('subscriptions',[])} if r.ok else {}
    for pid,x in subs.items():
        for bp in x.get('basePlans',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in bp.get('regionalConfigs',[]) if c2['regionCode']=='US'}
            print('SUB',pid,bp['basePlanId'],bp.get('state'),'US=',rc.get('US'),'regions=',len(bp.get('regionalConfigs',[])))
            ro=s.get(f"{B}/subscriptions/{pid}/basePlans/{bp['basePlanId']}/offers")
            print(' OFFERS',ro.status_code,[o.get('offerId') for o in (ro.json().get('subscriptionOffers',[]) if ro.text.strip() else [])] if ro.ok else ro.text[:200])
    r=s.get(B+'/oneTimeProducts'); print('OTPS',r.status_code, r.text[:500] if not r.ok else '')
    otps={x['productId']:x for x in r.json().get('oneTimeProducts',[])} if r.ok else {}
    for pid,x in otps.items():
        for po in x.get('purchaseOptions',[]):
            rc={c2['regionCode']:val(c2.get('price')) for c2 in po.get('regionalPricingAndAvailabilityConfigs',[]) if c2['regionCode']=='US'}
            print('OTP',pid,po.get('purchaseOptionId'),po.get('state'),'US=',rc.get('US'),'regions=',len(po.get('regionalPricingAndAvailabilityConfigs',[])))
    for suf in TARGETS:
        if suf not in subs and f'{pkg}.{suf}' not in otps: print('MISSING',suf)
    return subs,otps
subs,otps=inspect()
if mode!='apply': sys.exit(0)
ok=True
for suf in ('pro_weekly','pro_monthly','pro_yearly','pro_yrdisc'):
    pid=suf  # Play subscription ids are bare (pro_weekly), OTP ids package-prefixed
    if pid in subs:
        print(suf,'exists')
        for bp in subs[pid].get('basePlans',[]):
            if bp.get('state')!='ACTIVE':
                r=s.post(f"{B}/subscriptions/{pid}/basePlans/{bp['basePlanId']}:activate",json={})
                print(' ACTIVATE',bp['basePlanId'],r.status_code,r.text[:500]); ok=ok and r.ok
        continue
    conv,other=convert(TARGETS[suf])
    regional=[{'regionCode':rc,'newSubscriberAvailability':True,'price':price} for rc,price in conv.items()]
    if not any(x['regionCode']=='US' for x in regional):
        regional.append({'regionCode':'US','newSubscriberAvailability':True,'price':money(TARGETS[suf])})
    body={'productId':pid,'listings':listings(suf,benefits=True),'basePlans':[{'basePlanId':BASE_PLANS[suf],'autoRenewingBasePlanType':{'billingPeriodDuration':PERIODS[suf],'gracePeriodDuration':'P3D','resubscribeState':'RESUBSCRIBE_STATE_ACTIVE'},'regionalConfigs':regional,'otherRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[suf])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[suf]*0.92,2),'EUR')),'newSubscriberAvailability':True}}]}
    r=s.post(B+'/subscriptions',params={'productId':pid,'regionsVersion.version':'2026/01'},json=body)
    print('CREATE_SUB',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
    if r.ok:
        r=s.post(f"{B}/subscriptions/{pid}/basePlans/{BASE_PLANS[suf]}:activate",json={})
        print(' ACTIVATE',BASE_PLANS[suf],r.status_code,r.text[:500]); ok=ok and r.ok
for suf in ('pro_lifetime','pro_lifetime_discount'):
    pid=f'{pkg}.{suf}'
    if pid in otps:
        print(suf,'exists')
        for po in otps[pid].get('purchaseOptions',[]):
            if po.get('state')!='ACTIVE':
                r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':po['purchaseOptionId']}}]})
                print(' ACTIVATE_OTP',po['purchaseOptionId'],r.status_code,r.text[:500]); ok=ok and r.ok
        continue
    conv,other=convert(TARGETS[suf])
    regional=[{'regionCode':rc,'price':price,'availability':'AVAILABLE'} for rc,price in conv.items()]
    if not any(x['regionCode']=='US' for x in regional):
        regional.append({'regionCode':'US','price':money(TARGETS[suf]),'availability':'AVAILABLE'})
    body={'packageName':pkg,'productId':pid,'listings':listings(suf),'purchaseOptions':[{'purchaseOptionId':'buy','buyOption':{'legacyCompatible':True},'regionalPricingAndAvailabilityConfigs':regional,'newRegionsConfig':{'usdPrice':(other or {}).get('usdPrice',money(TARGETS[suf])),'eurPrice':(other or {}).get('eurPrice',money(round(TARGETS[suf]*0.92,2),'EUR')),'availability':'AVAILABLE'}}]}
    r=s.post(B+'/oneTimeProducts:batchUpdate',json={'requests':[{'oneTimeProduct':body,'updateMask':'listings,purchaseOptions','regionsVersion':{'version':'2026/01'},'allowMissing':True,'latencyTolerance':'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
    print('CREATE_OTP',pid,r.status_code,r.text[:1000]); ok=ok and r.ok
    if r.ok:
        r=s.post(f"{B}/oneTimeProducts/{pid}/purchaseOptions:batchUpdateStates",json={'requests':[{'activatePurchaseOptionRequest':{'packageName':pkg,'productId':pid,'purchaseOptionId':'buy'}}]})
        print(' ACTIVATE_OTP buy',r.status_code,r.text[:500]); ok=ok and r.ok
print('--- AFTER ---'); inspect()
sys.exit(0 if ok else 1)
