"""Sinh file nguồn AltStore / SideStore (apps.json) cho bản phát hành mới nhất.
Dùng: python3 scripts/altstore-source.py <version> <build> <ipa-path> <download-url> <notes-file> <out>"""
import datetime, json, os, sys

version, build, ipa, url, notes_file, out = sys.argv[1:7]
repo = os.environ.get("GITHUB_REPOSITORY", "HaoPhamVan96/ChormeForIpad")
owner = repo.split("/")[0]
pages = f"https://{owner.lower()}.github.io/{repo.split('/')[1]}"
notes = open(notes_file, encoding="utf-8").read().strip() if os.path.exists(notes_file) else ""

source = {
    "name": "Glide",
    "identifier": "io.github.haophamvan96.glide.source",
    "subtitle": "Trình duyệt xem phim cho iPad",
    "description": "Trình duyệt kiểu Chrome cho iPad với nút tua ±10 giây to, dễ bấm khi xem phim.",
    "iconURL": f"{pages}/icon.png",
    "website": pages,
    "tintColor": "#FF6B3D",
    "apps": [{
        "name": "Glide",
        "bundleIdentifier": "io.github.haophamvan96.glide",
        "developerName": owner,
        "subtitle": "Xem phim, tua ±10 giây một chạm",
        "localizedDescription": "Trình duyệt cho iPad: nhập địa chỉ như trình duyệt thường, nhiều tab, "
                                "chế độ xem phim với nút ⟲10 ▶ ⟳10 như trình phát iPhone, chạm 2 lần mép để tua, "
                                "chặn quảng cáo và popup, chặn vuốt nhầm đa nhiệm.",
        "iconURL": f"{pages}/icon.png",
        "tintColor": "#FF6B3D",
        "category": "entertainment",
        "screenshots": [],
        "versions": [{
            "version": version,
            "buildVersion": build,
            "date": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "localizedDescription": notes,
            "downloadURL": url,
            "size": os.path.getsize(ipa),
            "minOSVersion": "16.0",
        }],
        "appPermissions": {"entitlements": [], "privacy": {}},
    }],
    "news": [],
}
with open(out, "w", encoding="utf-8") as f:
    json.dump(source, f, ensure_ascii=False, indent=2)
print("wrote", out)
