#!/usr/bin/env bash
set -euo pipefail

# Run from this script's directory so Flutter adds only the missing platform
# project files while retaining the existing Dart and native integration code.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

flutter --version
flutter create --platforms=android,ios --org com.ghazala --project-name app .
flutter pub get

echo
echo "Android application ID: com.ghazala.app"
echo "iOS bundle identifier: com.ghazala.app"
echo "Platform scaffolds are generated. Build and device validation are still required."
