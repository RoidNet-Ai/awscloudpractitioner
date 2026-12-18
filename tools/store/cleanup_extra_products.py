#!/usr/bin/env python3
"""Clean extra (non-canonical) products for awscloudpractitioner.

Canonical six: pro_weekly/pro_monthly/pro_yearly/pro_yrdisc subscriptions
+ pro_lifetime/pro_lifetime_discount one-time, prices
4.99/9.99/39.99/24.99/49.99/29.99 USD.

inspect: read-only deep inventory of Apple (products, review submission
items, product/group versions), Play (subscriptions + one-time products),
RevenueCat (products, entitlement, offering packages).
apply: deletes ONLY
  - Play subscriptions aws_pro_monthly / aws_pro_yearly while DRAFT,
  - RevenueCat play_store products aws_pro_monthly:monthly,
    aws_pro_yearly:yearly, pro_lifetime, pro_lifetime_discount when not
    attached to any entitlement or offering package,
  - Apple products outside the canonical six that are not in a review
    submission and still in a pre-submission state.
Canonical products and anything in review are never touched.
Auth from environment only; no secret values are printed.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request

import jwt
import requests
from google.auth.transport.requests import Request as GARequest
from google.oauth2 import service_account

MODE = sys.argv[1] if len(sys.argv) > 1 else "inspect"
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.awscloudpractitioner")
PACKAGE = os.environ.get("PACKAGE_NAME", "com.roidnet.awscloudpractitioner")
CANONICAL = {"pro_weekly", "pro_monthly", "pro_yearly", "pro_yrdisc",
             "pro_lifetime", "pro_lifetime_discount"}
PLAY_EXTRA_DRAFT = ["aws_pro_monthly", "aws_pro_yearly"]
RC_EXTRA = {"aws_pro_monthly:monthly", "aws_pro_yearly:yearly",
            "pro_lifetime", "pro_lifetime_discount"}
FAILURES = []


def suffix_of(store_id):
    tail = (store_id or "").split(":")[0].rsplit(".", 1)[-1]
    return tail


# ---------------- Apple ----------------
class ASC:
    def __init__(self):
        self.key = os.environ["ASC_KEY_P8"]
        self.kid = os.environ["ASC_KEY_ID"]
        self.iss = os.environ["ASC_ISSUER_ID"]
        self._tok = None
        self._exp = 0

    def token(self):
        now = int(time.time())
        if self._tok and now < self._exp - 60:
            return self._tok
        self._exp = now + 780
        self._tok = jwt.encode(
            {"iss": self.iss, "iat": now, "exp": self._exp,
             "aud": "appstoreconnect-v1"}, self.key, algorithm="ES256",
            headers={"kid": self.kid, "typ": "JWT"})
        return self._tok

    def call(self, method, path, body=None, **params):
        r = requests.request(
            method, "https://api.appstoreconnect.apple.com" + path,
            headers={"Authorization": "Bearer " + self.token(),
                     "Content-Type": "application/json"},
            params=params or None,
            data=None if body is None else json.dumps(body), timeout=120)
        print("ASC", method, path, "->", r.status_code, flush=True)
        if r.status_code >= 300:
            print("  ", r.text[:600])
        return r.status_code, (r.json() if r.content else {})

    def all(self, path, **params):
        out, url, first = [], path, True
        while url:
            if first:
                status, body = self.call("GET", url, **params)
                first = False
            else:
                r = requests.get(url, headers={
                    "Authorization": "Bearer " + self.token()}, timeout=120)
                status, body = r.status_code, (r.json() if r.content else {})
                print("ASC GET (next) ->", status, flush=True)
            if status >= 300:
                break
            out += body.get("data", [])
            url = (body.get("links") or {}).get("next")
        return out


def apple(cleanup):
    c = ASC()
    apps = c.all("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
    app = apps[0]["id"]
    print("APPLE app", app)
    versions = c.all("/v1/apps/%s/appStoreVersions" % app,
                     **{"filter[platform]": "IOS", "limit": 50})
    for v in versions:
        a = v["attributes"]
        print("APPLE version", a.get("versionString"), a.get("appStoreState"),
              "releaseType=", a.get("releaseType"))
    subs_in_submission = set()
    submissions = c.all("/v1/apps/%s/reviewSubmissions" % app, limit=50)
    for s in submissions:
        a = s["attributes"]
        print("APPLE reviewSubmission", s["id"], a.get("state"),
              a.get("submittedDate"))
        items = c.all("/v1/reviewSubmissions/%s/items" % s["id"], limit=100)
        for it in items:
            rel = it.get("relationships") or {}
            kinds = {k: ((v or {}).get("data") or {}).get("id")
                     for k, v in rel.items()}
            print("  item", it["id"], {k: v for k, v in kinds.items() if v})
            subs_in_submission.update(v for v in kinds.values() if v)
    products = []
    for g in c.all("/v1/apps/%s/subscriptionGroups" % app, limit=50):
        print("APPLE subscriptionGroup", g["id"],
              g["attributes"].get("referenceName"))
        for path in ("/v1/subscriptionGroups/%s/subscriptionGroupVersions"
                     % g["id"],):
            for gv in c.all(path, limit=50):
                print("  groupVersion", gv["id"],
                      gv["attributes"].get("state"))
        for s in c.all("/v1/subscriptionGroups/%s/subscriptions" % g["id"],
                       limit=100):
            a = s["attributes"]
            print("APPLE SUB", a.get("productId"), a.get("state"), s["id"])
            products.append(("sub", s))
            for sv in c.all("/v1/subscriptions/%s/versions" % s["id"],
                            limit=50):
                print("  subVersion", sv["id"],
                      sv["attributes"].get("state"))
    for i in c.all("/v2/apps/%s/inAppPurchases" % app, limit=100) or \
            c.all("/v1/apps/%s/inAppPurchasesV2" % app, limit=100):
        a = i["attributes"]
        print("APPLE IAP", a.get("productId"), a.get("state"), i["id"])
        products.append(("iap", i))
        for iv in c.all("/v2/inAppPurchases/%s/versions" % i["id"], limit=50):
            print("  iapVersion", iv["id"], iv["attributes"].get("state"))
    extra = [(k, p) for k, p in products
             if suffix_of(p["attributes"].get("productId")) not in CANONICAL]
    print("APPLE extra products:", [(k, p["attributes"].get("productId"),
                                     p["attributes"].get("state"))
                                    for k, p in extra])
    if cleanup:
        for kind, p in extra:
            state = p["attributes"].get("state")
            if p["id"] in subs_in_submission or state not in (
                    "PREPARE_FOR_SUBMISSION", "MISSING_METADATA",
                    "READY_TO_SUBMIT", "DEVELOPER_REJECTED"):
                print("APPLE keep (in submission or state)", p["id"], state)
                continue
            path = ("/v1/subscriptions/%s" % p["id"] if kind == "sub"
                    else "/v2/inAppPurchases/%s" % p["id"])
            status, _ = c.call("DELETE", path)
            if status >= 300:
                FAILURES.append("apple delete %s %s" % (p["id"], status))
    return products


# ---------------- Play ----------------
def play_session():
    creds = service_account.Credentials.from_service_account_file(
        "play-sa.json",
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    creds.refresh(GARequest())
    s = requests.Session()
    s.headers["Authorization"] = "Bearer " + creds.token
    return s


PLAY = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/%s"


def play(cleanup):
    s = play_session()
    base = PLAY % PACKAGE
    r = s.get(base + "/subscriptions", timeout=60)
    print("PLAY subscriptions ->", r.status_code)
    subs = r.json().get("subscriptions", []) if r.ok else []
    for sub in subs:
        plans = [(bp.get("basePlanId"), bp.get("state"))
                 for bp in sub.get("basePlans", [])]
        print("PLAY SUB", sub.get("productId"), plans)
    r = s.get(base + "/oneTimeProducts", timeout=60)
    print("PLAY oneTimeProducts ->", r.status_code)
    for otp in (r.json().get("oneTimeProducts", []) if r.ok else []):
        opts = [(o.get("purchaseOptionId"), o.get("state"))
                for o in otp.get("purchaseOptions", [])]
        print("PLAY OTP", otp.get("productId"), opts)
    if cleanup:
        by_id = {sub.get("productId"): sub for sub in subs}
        for pid in PLAY_EXTRA_DRAFT:
            sub = by_id.get(pid)
            if not sub:
                print("PLAY extra absent", pid)
                continue
            states = {bp.get("state") for bp in sub.get("basePlans", [])}
            if states != {"DRAFT"}:
                print("PLAY keep (not pure DRAFT)", pid, states)
                FAILURES.append("play %s states %s" % (pid, states))
                continue
            r = s.delete(base + "/subscriptions/" + pid, timeout=60)
            print("PLAY DELETE subscription", pid, "->", r.status_code,
                  r.text[:400])
            if r.status_code >= 300:
                FAILURES.append("play delete %s %s" % (pid, r.status_code))


# ---------------- RevenueCat ----------------
RC = "https://api.revenuecat.com/v2"


def rc_call(method, path):
    req = urllib.request.Request(
        RC + path, method=method,
        headers={"Authorization": "Bearer " + os.environ["REVENUECAT_DEV_KEY"],
                 "Content-Type": "application/json",
                 "Accept": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            raw = resp.read().decode("utf-8", "replace")
            return resp.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"raw": raw[:500]}


def rc_list(path):
    items, url = [], path + "?limit=100"
    while url:
        status, data = rc_call("GET", url)
        if status >= 300:
            print("RC GET", url, "->", status, json.dumps(data)[:400])
            break
        items += data.get("items", [])
        nxt = data.get("next_page")
        url = nxt[len("/v2"):] if nxt and nxt.startswith("/v2") else nxt
    return items


def revenuecat(cleanup):
    project = None
    for p in rc_list("/projects"):
        for a in rc_list("/projects/%s/apps" % p["id"]):
            ident = ((a.get("app_store") or {}).get("bundle_id")
                     or (a.get("play_store") or {}).get("package_name") or "")
            if ident in (BUNDLE, PACKAGE):
                project = p["id"]
                print("RC project", project, p.get("name"))
                break
        if project:
            break
    if not project:
        print("RC project not found")
        FAILURES.append("rc project not found")
        return
    apps = rc_list("/projects/%s/apps" % project)
    app_type = {a["id"]: a.get("type") for a in apps}
    products = rc_list("/projects/%s/products" % project)
    for p in sorted(products, key=lambda x: (str(app_type.get(x.get("app_id"))),
                                             x.get("store_identifier", ""))):
        print("RC PRODUCT", app_type.get(p.get("app_id")),
              p.get("store_identifier"), p.get("type"), p.get("state"),
              p["id"])
    attached = set()
    for e in rc_list("/projects/%s/entitlements" % project):
        for x in rc_list("/projects/%s/entitlements/%s/products"
                         % (project, e["id"])):
            attached.add(x.get("id") or x.get("product_id"))
    for o in rc_list("/projects/%s/offerings" % project):
        for pkg in rc_list("/projects/%s/offerings/%s/packages"
                           % (project, o["id"])):
            for x in rc_list("/projects/%s/packages/%s/products"
                             % (project, pkg["id"])):
                attached.add(x.get("product_id") or x.get("id")
                             or (x.get("product") or {}).get("id"))
    print("RC attached product ids:", len(attached))
    extra = [p for p in products
             if app_type.get(p.get("app_id")) == "play_store"
             and p.get("store_identifier") in RC_EXTRA]
    print("RC extra:", [(p.get("store_identifier"), p["id"],
                         p["id"] in attached) for p in extra])
    if cleanup:
        for p in extra:
            if p["id"] in attached:
                print("RC keep (attached)", p.get("store_identifier"), p["id"])
                FAILURES.append("rc attached %s" % p["id"])
                continue
            status, data = rc_call(
                "DELETE", "/projects/%s/products/%s" % (project, p["id"]))
            print("RC DELETE", p.get("store_identifier"), p["id"], "->",
                  status, json.dumps(data)[:400])
            if status >= 300:
                FAILURES.append("rc delete %s %s" % (p["id"], status))


def main():
    print("mode=", MODE)
    print("== BEFORE ==")
    apple(False)
    play(False)
    revenuecat(False)
    if MODE == "apply":
        print("== APPLY ==")
        apple(True)
        play(True)
        revenuecat(True)
        print("== AFTER (independent read-back) ==")
        apple(False)
        play(False)
        revenuecat(False)
    if FAILURES:
        print("FAILURES:", FAILURES)
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
