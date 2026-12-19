"""Replace the App Store screenshots of the version release.py points at (2026-12-19); add --mac for the macOS
version (its folder is APP_DESKTOP).  Run through `zsh -ic` from this folder.

  state                              every screenshot set: display type, count, delivery states
  backup DIR                         download the current screenshots (imageAsset templateUrl) into DIR
  replace COMPOSED_DIR --go          for each display-type folder in COMPOSED_DIR (APP_IPHONE_67, APP_IPHONE_65,
                                     APP_IPAD_PRO_3GEN_129, ...): delete that set's screenshots and upload the
                                     folder's PNGs in name order

Fields from the App Store Connect API reference (appScreenshots: fileName and fileSize, then commit with uploaded and
sourceFileChecksum, the file's MD5), the same reserve, upload, commit flow previews.py uses.
"""
import hashlib, os, re, sys, time, urllib.request
sys.path.insert(0, sys.path[0])
from asc import call

MAC_ID, IOS_ID = re.search(r'VERSION = "([0-9a-f-]{36})" if MAC else "([0-9a-f-]{36})"', open(os.path.join(sys.path[0], "release.py")).read()).groups()
VERSION = MAC_ID if "--mac" in sys.argv else IOS_ID
go = "--go" in sys.argv
args = [a for a in sys.argv[1:] if a not in ("--go", "--mac")]


def sets():
    loc = call("GET", f"/v1/appStoreVersions/{VERSION}/appStoreVersionLocalizations")["data"][0]["id"]
    return loc, call("GET", f"/v1/appStoreVersionLocalizations/{loc}/appScreenshotSets")["data"]


def shots(set_id):
    return call("GET", f"/v1/appScreenshotSets/{set_id}/appScreenshots?limit=20")["data"]


cmd = args[0]
if cmd == "state":
    for s in sets()[1]:
        found = shots(s["id"])
        print(s["attributes"]["screenshotDisplayType"], len(found),
              [(x["attributes"]["fileName"], (x["attributes"].get("assetDeliveryState") or {}).get("state")) for x in found])
elif cmd == "backup":
    out = args[1]
    for s in sets()[1]:
        kind = s["attributes"]["screenshotDisplayType"]
        os.makedirs(os.path.join(out, kind), exist_ok=True)
        for i, x in enumerate(shots(s["id"]), 1):
            asset = x["attributes"].get("imageAsset") or {}
            url = (asset.get("templateUrl") or "").replace("{w}", str(asset.get("width"))).replace("{h}", str(asset.get("height"))).replace("{f}", "png")
            if not url: continue
            path = os.path.join(out, kind, f"{i:02d}-{x['attributes']['fileName']}")
            urllib.request.urlretrieve(url, path)
            print(path, os.path.getsize(path))
elif cmd == "replace":
    src = args[1]
    loc, current = sets()
    by_kind = {s["attributes"]["screenshotDisplayType"]: s for s in current}
    for kind in sorted(os.listdir(src)):
        folder = os.path.join(src, kind)
        files = sorted(f for f in os.listdir(folder) if f.endswith(".png")) if os.path.isdir(folder) else []
        if not files or not kind.startswith("APP_"): continue
        print(kind, "new:", files, "replacing", len(shots(by_kind[kind]["id"])) if kind in by_kind else 0)
        if not go: continue
        s = by_kind.get(kind) or call("POST", "/v1/appScreenshotSets", {"data": {"type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": kind},
            "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc}}}}})["data"]
        for x in shots(s["id"]):
            call("DELETE", f"/v1/appScreenshots/{x['id']}")
        for f in files:
            data = open(os.path.join(folder, f), "rb").read()
            r = call("POST", "/v1/appScreenshots", {"data": {"type": "appScreenshots",
                "attributes": {"fileName": f, "fileSize": len(data)},
                "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": s["id"]}}}}})["data"]
            for op in r["attributes"]["uploadOperations"]:
                chunk = data[op["offset"]: op["offset"] + op["length"]]
                headers = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
                urllib.request.urlopen(urllib.request.Request(op["url"], data=chunk, method=op["method"], headers=headers)).read()
            call("PATCH", f"/v1/appScreenshots/{r['id']}", {"data": {"type": "appScreenshots", "id": r["id"],
                "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
            print("  uploaded", f, r["id"], flush=True)
    if not go: sys.exit("dry run; add --go")
else:
    sys.exit(__doc__)
