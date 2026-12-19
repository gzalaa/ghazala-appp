#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p /tmp/ghazala-icons
rsvg-convert -w 1024 -h 1024 assets/brand/ghazala-icon.svg -o /tmp/ghazala-icons/icon-1024.png
# Android launcher density buckets.
for spec in "mdpi 48" "hdpi 72" "xhdpi 96" "xxhdpi 144" "xxxhdpi 192"; do
  read -r density size <<< "$spec"
  mkdir -p "android/app/src/main/res/mipmap-$density"
  rsvg-convert -w "$size" -h "$size" assets/brand/ghazala-icon.svg -o "android/app/src/main/res/mipmap-$density/ic_launcher.png"
done
# Remove Flutter's generated adaptive XML so the density-specific branded PNGs are used.
rm -f android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
rm -f android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml
# iOS app icon catalog (all required square sizes, including App Store 1024).
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset
python3 - <<'PY'
import json, subprocess
from pathlib import Path
out = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
items = [
 (20,2,"iphone"), (20,3,"iphone"), (29,2,"iphone"), (29,3,"iphone"),
 (40,2,"iphone"), (40,3,"iphone"), (60,2,"iphone"), (60,3,"iphone"),
 (20,1,"ipad"), (20,2,"ipad"), (29,1,"ipad"), (29,2,"ipad"),
 (40,1,"ipad"), (40,2,"ipad"), (76,1,"ipad"), (76,2,"ipad"),
 (83.5,2,"ipad"), (1024,1,"ios-marketing")
]
images=[]
for points, scale, idiom in items:
    px=round(points*scale)
    name=f"Icon-{str(points).replace('.','-')}@{scale}x.png"
    subprocess.run(["rsvg-convert","-w",str(px),"-h",str(px),"assets/brand/ghazala-icon.svg","-o",str(out/name)],check=True)
    images.append({"filename":name,"idiom":idiom,"scale":f"{scale}x","size":f"{points}x{points}"})
(out/"Contents.json").write_text(json.dumps({"images":images,"info":{"author":"xcode","version":1}},indent=2)+"\n")
PY
