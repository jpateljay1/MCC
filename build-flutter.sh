#!/bin/bash
set -e

# Setup Paths
export FLUTTER_HOME="$HOME/flutter"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export PATH="$FLUTTER_HOME/bin:$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"

echo "Setting up Flutter..."
flutter config --android-sdk "$ANDROID_HOME"

echo "Accepting Android Licenses..."
yes | flutter doctor --android-licenses > /dev/null || true

echo "Building APK for cash_memo_app..."
cd "/Users/jay/.gemini/antigravity/scratch/cash_memo_app"

# Ensure dependencies are fetched
flutter pub get

# Build APK
flutter build apk --release

echo "Done! APK is located in build/app/outputs/flutter-apk/app-release.apk"
