"""OpenResponses release steps for the version being prepared (mirrors OpenManual's asc_attach.py and asc_submit.py). Run through `zsh -ic` from this folder; set VERSION below for each release.
  status          run, builds, attached build, version state, open submissions, purchases
  wait RUN        poll until Xcode Cloud run RUN finished and its build is VALID (or failed); prints changes only
  attach --go     attach the newest VALID build of MARKETING
  Add --mac to status, attach or submit for the macOS version (default: iOS).
  submit --go     create or reuse a review submission, add the version, submit
"""
import sys, time
sys.path.insert(0, sys.path[0])
from asc import call
MAC = "--mac" in sys.argv
PLATFORM = "MAC_OS" if MAC else "IOS"
APP, PRODUCT = "6757338355", "02676c39-e39d-49e8-af7f-412bc7c32473"
VERSION = "04a57441-ae01-4ee9-ad6a-102714547b4b" if MAC else "6b1ca6e8-d337-43b1-84e7-26eb3b2ab8f1"
MARKETING = "3.3"  # iOS 3.2 was bfbf1a42-5601-488d-af52-f8c575914e78 (Mac 5cbaabc0-7df0-4fbc-ad13-c083036df393), 3.1 was 1e4281fc-a6c5-4870-a02b-bd98bc82667e, 3.0 was 4d37e25a-abb9-4a0c-a98b-b26853b58bc0
# A first In-App Purchase goes to App Review with the app version: its draft version is a second item in the same review
# submission (App Store Connect API 4.4.1 "Working with In-App Purchase versions", read 2026-11-22).
IAP_VERSIONS = [] if MAC else ["4abfabe4-95cb-4180-b45a-94d6954e7b06"]  # 3.3: version 2 of OpenResponses Pro (In-App Purchase 6838132013) carries the promotional image for the promoted purchase a3d8a0b5; it goes in the iOS submission only. Version 1 (b572ee50) was approved with 3.1
OPEN = {"READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES"}

def builds():
    return call("GET", f"/v1/builds?filter[app]={APP}&filter[preReleaseVersion.version]={MARKETING}&filter[preReleaseVersion.platform]={PLATFORM}&sort=-uploadedDate&limit=4")["data"]

def run_state(number):
    for r in call("GET", f"/v1/ciProducts/{PRODUCT}/buildRuns?sort=-number&limit=4")["data"]:
        if r["attributes"]["number"] == number:
            return r["attributes"].get("executionProgress"), r["attributes"].get("completionStatus")
    return None, None

cmd, go = sys.argv[1], "--go" in sys.argv
if cmd == "status":
    for b in builds():
        a = b["attributes"]; print(f"build {a['version']} {a['processingState']} uploaded {a['uploadedDate']} encryption={a.get('usesNonExemptEncryption')}")
    v = call("GET", f"/v1/appStoreVersions/{VERSION}")["data"]["attributes"]
    att = call("GET", f"/v1/appStoreVersions/{VERSION}/build").get("data")
    print(f"version {v['versionString']} {v['appStoreState']} release={v['releaseType']} attached={att['attributes']['version'] if att else None}")
    for s in call("GET", f"/v1/apps/{APP}/reviewSubmissions?filter[platform]={PLATFORM}&limit=5")["data"]:
        print("submission", s["id"], s["attributes"].get("state"), s["attributes"].get("submittedDate"))
    for p in call("GET", f"/v1/apps/{APP}/inAppPurchasesV2?limit=20")["data"]:
        print("purchase", p["attributes"].get("productId"), p["attributes"].get("state"))
elif cmd == "wait":
    number, last = int(sys.argv[2]), None
    for _ in range(90):
        progress, status = run_state(number)
        bs = [b for b in builds() if b["attributes"]["version"] == str(number)]
        state = (progress, status, bs[0]["attributes"]["processingState"] if bs else None)
        if state != last:
            print(time.strftime("%H:%M"), f"run {number}: {progress} {status}; build {number}: {state[2]}", flush=True); last = state
        if state[2] == "VALID" or status in ("FAILED", "ERRORED", "CANCELED") or state[2] in ("FAILED", "INVALID"):
            break
        time.sleep(60)
elif cmd == "attach":
    valid = call("GET", f"/v1/builds?filter[app]={APP}&filter[preReleaseVersion.version]={MARKETING}&filter[preReleaseVersion.platform]={PLATFORM}&filter[processingState]=VALID&sort=-uploadedDate&limit=1")["data"]
    newest = valid[0]; print(f"newest valid {MARKETING} build:", newest["attributes"]["version"])
    if not go: sys.exit("dry run; add --go")
    call("PATCH", f"/v1/appStoreVersions/{VERSION}/relationships/build", {"data": {"type": "builds", "id": newest["id"]}})
    print("now attached:", call("GET", f"/v1/appStoreVersions/{VERSION}/build")["data"]["attributes"]["version"])
elif cmd == "submit":
    v = call("GET", f"/v1/appStoreVersions/{VERSION}")["data"]["attributes"]
    att = call("GET", f"/v1/appStoreVersions/{VERSION}/build").get("data")
    print(f"version {v['versionString']} {v['appStoreState']}; attached build {att['attributes']['version'] if att else None}")
    if not att: sys.exit("no build attached")
    for p in call("GET", f"/v1/apps/{APP}/inAppPurchasesV2?limit=20")["data"]:
        print("purchase", p["attributes"].get("productId"), p["attributes"].get("state"))
    for iv in IAP_VERSIONS:
        print("purchase version", iv, call("GET", f"/v1/inAppPurchaseVersions/{iv}")["data"]["attributes"].get("state"))
    subs = call("GET", f"/v1/apps/{APP}/reviewSubmissions?filter[platform]={PLATFORM}&limit=10")["data"]
    open_subs = [s for s in subs if s["attributes"].get("state") in OPEN]
    if v["appStoreState"] not in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED"):
        sys.exit(f"version is {v['appStoreState']}; nothing to submit")
    print("plan:", ("reuse " + open_subs[0]["id"]) if open_subs else "create a submission", "add the version, submit")
    if not go: sys.exit("dry run; add --go")
    sub_id = open_subs[0]["id"] if open_subs else call("POST", "/v1/reviewSubmissions", {"data": {"type": "reviewSubmissions",
        "attributes": {"platform": PLATFORM}, "relationships": {"app": {"data": {"type": "apps", "id": APP}}}}})["data"]["id"]
    items = call("GET", f"/v1/reviewSubmissions/{sub_id}/items")["data"]
    if not any((i["relationships"].get("appStoreVersion", {}).get("data") or {}).get("id") == VERSION for i in items):
        call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": VERSION}}}}})
        print("added the version item")
    for iv in IAP_VERSIONS:
        if not any((i["relationships"].get("inAppPurchaseVersion", {}).get("data") or {}).get("id") == iv for i in items):
            call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
                "inAppPurchaseVersion": {"data": {"type": "inAppPurchaseVersions", "id": iv}}}}})
            print("added the purchase version item", iv)
    call("PATCH", f"/v1/reviewSubmissions/{sub_id}", {"data": {"type": "reviewSubmissions", "id": sub_id, "attributes": {"submitted": True}}})
    time.sleep(4)
    s = call("GET", f"/v1/reviewSubmissions/{sub_id}")["data"]["attributes"]
    v = call("GET", f"/v1/appStoreVersions/{VERSION}")["data"]["attributes"]
    print(f"submission {sub_id} is {s.get('state')}; version {v['versionString']} is {v['appStoreState']}")
