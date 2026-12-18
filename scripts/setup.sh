#!/usr/bin/env bash
# Run once, from the project root (the folder that contains pubspec.yaml and lib/).
set -e
if [ ! -d android ]; then
  flutter create --org lk.tripnest --project-name tripnest --platforms android,ios .
fi
python3 scripts/patch_android_manifest.py || python scripts/patch_android_manifest.py
flutter pub get
flutter analyze
flutter test
echo "Setup finished. Now edit lib/core/app_config.dart (or use --dart-define) and run: flutter run"
