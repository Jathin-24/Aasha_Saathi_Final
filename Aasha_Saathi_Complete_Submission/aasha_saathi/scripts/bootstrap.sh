#!/bin/sh
# Generates the Android/web platform scaffolding with YOUR Flutter SDK (version-matched),
# then applies Aasha Saathi's manifest. Run once after cloning.
set -e
flutter create . --project-name aasha_saathi --org in.aashasaathi --platforms=android,web
rm -f test/widget_test.dart
cp deployment/android/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
flutter pub get
echo "Done. Next: flutter analyze && flutter test && flutter run -d chrome"
