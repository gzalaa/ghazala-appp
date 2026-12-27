#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

# Generate the official Flutter Android/iOS runners without replacing lib/ or pubspec.yaml.
flutter create --platforms=android,ios --org online.ghazala --project-name ghazala_mobile .

python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as ET

manifest = Path("android/app/src/main/AndroidManifest.xml")
tree = ET.parse(manifest)
root = tree.getroot()
android = "{http://schemas.android.com/apk/res/android}"
required = {
    "android.permission.INTERNET",
    "android.permission.RECORD_AUDIO",
    "android.permission.MODIFY_AUDIO_SETTINGS",
    "android.permission.BLUETOOTH",
    "android.permission.BLUETOOTH_CONNECT",
}
existing = {node.get(android + "name") for node in root.findall("uses-permission")}
for permission in sorted(required - existing):
    node = ET.Element("uses-permission")
    node.set(android + "name", permission)
    root.insert(0, node)
tree.write(manifest, encoding="utf-8", xml_declaration=True)

plist = Path("ios/Runner/Info.plist")
text = plist.read_text()
microphone = """
\t<key>NSMicrophoneUsageDescription</key>
\t<string>يستخدم غزالة الميكروفون للمحادثات الصوتية داخل الغرف.</string>
"""
if "NSMicrophoneUsageDescription" not in text:
    text = text.replace("</dict>", microphone + "</dict>", 1)
background = """
\t<key>UIBackgroundModes</key>
\t<array>
\t\t<string>audio</string>
\t</array>
"""
if "UIBackgroundModes" not in text:
    text = text.replace("</dict>", background + "</dict>", 1)
plist.write_text(text)
PY
