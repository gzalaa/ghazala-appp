#!/usr/bin/env bash
set -euo pipefail

# Run from this script's directory so Flutter adds only the missing platform
# project files while retaining the existing Dart and native integration code.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

flutter --version
flutter create --platforms=android,ios --org com.ghazala --project-name app .

# flutter create adds a sample test that targets its default package name;
# this app uses ghazala_mobile and maintains its own application checks.
rm -f test/widget_test.dart

# RoomMusicCaptureService uses AndroidX NotificationCompat. Keep this explicit
# instead of relying on a transitive dependency from another plugin.
python3 - <<'PY'
from pathlib import Path

candidates = [
    Path("android/app/build.gradle.kts"),
    Path("android/app/build.gradle"),
]
build_file = next((path for path in candidates if path.exists()), None)
if build_file is None:
    raise SystemExit("Flutter did not generate android/app/build.gradle(.kts)")

content = build_file.read_text()
if "androidx.core:core-ktx" not in content:
    if build_file.suffix == ".kts":
        dependency = '    implementation("androidx.core:core-ktx:1.15.0")'
    else:
        dependency = "    implementation 'androidx.core:core-ktx:1.15.0'"
    if "dependencies {" in content:
        content = content.replace("dependencies {", "dependencies {\n" + dependency, 1)
    else:
        content += "\ndependencies {\n" + dependency + "\n}\n"
    build_file.write_text(content)
PY

flutter pub get

echo
echo "Android application ID: com.ghazala.app"
echo "iOS bundle identifier: com.ghazala.app"
echo "Platform scaffolds are generated. Build and device validation are still required."
