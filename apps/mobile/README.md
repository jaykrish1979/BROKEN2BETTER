# JASP mobile (OCR slice)

On-device **Google ML Kit** text recognition. Camera / gallery → parse INR amount, merchant, date → prefill fields.

Full Android bootstrap: [android_setup/README.md](android_setup/README.md) and the root [README.md](../../README.md).

```bash
flutter create --org com.jasp --project-name jasp_mobile --platforms android .
flutter pub get
flutter test
flutter run   # Android device/emulator with Google Play
```

Swap to cloud later: construct `CloudOcrEngine` instead of `MlKitOcrEngine` (see `lib/features/receipts/data/cloud_ocr_engine.dart`).
