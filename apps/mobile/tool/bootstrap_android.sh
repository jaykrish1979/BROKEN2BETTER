#!/usr/bin/env bash
# Generate android/ (once) and merge JASP permissions + minSdk.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create --org com.jasp --project-name jasp_mobile --platforms android .

python3 - <<'PY'
from pathlib import Path
manifest = Path("android/app/src/main/AndroidManifest.xml")
text = manifest.read_text()
perms = """    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.USE_FINGERPRINT" />
    <uses-feature android:name="android.hardware.camera" android:required="false" />
"""
if "android.permission.CAMERA" not in text:
    text = text.replace("<manifest", "<manifest", 1)
    text = text.replace(">", ">\n" + perms, 1)
    manifest.write_text(text)

for gradle in Path("android/app").glob("build.gradle*"):
    g = gradle.read_text()
    g2 = g.replace("minSdk = flutter.minSdkVersion", "minSdk = 24").replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion 24")
    if g2 != g:
        gradle.write_text(g2)
PY

echo "Android project ready. Next: flutter pub get && flutter run"
