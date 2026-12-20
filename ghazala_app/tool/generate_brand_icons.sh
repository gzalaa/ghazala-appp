#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
SOURCE="assets/brand/ghazala-original.webp"
mkdir -p /tmp/ghazala-icons assets/brand
if [[ ! -f "$SOURCE" ]]; then
  echo "Missing original Ghazala brand image: $SOURCE" >&2
  exit 1
fi
render_icon() {
  local size="$1" output="$2"
  magick "$SOURCE" -auto-orient -resize "${size}x${size}" \
    -gravity center -background "#21113F" -alpha remove -alpha off \
    -extent "${size}x${size}" "$output"
}
# Generate a raster Flutter asset and native Android launcher icons from the
# approved original brand artwork, not the legacy vector placeholder.
render_icon 512 assets/brand/ghazala-icon.png
render_icon 1024 /tmp/ghazala-icons/icon-1024.png
for spec in "mdpi 48" "hdpi 72" "xhdpi 96" "xxhdpi 144" "xxxhdpi 192"; do
  read -r density size <<< "$spec"
  mkdir -p "android/app/src/main/res/mipmap-$density"
  render_icon "$size" "android/app/src/main/res/mipmap-$density/ic_launcher.png"
done
rm -f android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
rm -f android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset
python3 - <<'PY'
import json, subprocess
from pathlib import Path
out = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")
items = [(20,2,"iphone"),(20,3,"iphone"),(29,2,"iphone"),(29,3,"iphone"),(40,2,"iphone"),(40,3,"iphone"),(60,2,"iphone"),(60,3,"iphone"),(20,1,"ipad"),(20,2,"ipad"),(29,1,"ipad"),(29,2,"ipad"),(40,1,"ipad"),(40,2,"ipad"),(76,1,"ipad"),(76,2,"ipad"),(83.5,2,"ipad"),(1024,1,"ios-marketing")]
images=[]
for points, scale, idiom in items:
    px=round(points*scale)
    name=f"Icon-{str(points).replace('.','-')}@{scale}x.png"
    subprocess.run(["magick","/tmp/ghazala-icons/icon-1024.png","-resize",f"{px}x{px}",str(out/name)],check=True)
    images.append({"filename":name,"idiom":idiom,"scale":f"{scale}x","size":f"{points}x{points}"})
(out/"Contents.json").write_text(json.dumps({"images":images,"info":{"author":"xcode","version":1}},indent=2)+"\n")
PY
