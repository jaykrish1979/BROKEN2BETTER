# Android OCR wiring (after `flutter create`)

From `apps/mobile`:

```bash
flutter create --org com.jasp --project-name jasp_mobile --platforms android .
```

Then:

1. **minSdk** ≥ 21 (ML Kit Text Recognition). In `android/app/build.gradle.kts` (or `.gradle`) set `minSdk = 24` (Play + camera plugins are happier at 24).
2. Copy the `<uses-permission>` entries from `AndroidManifest.permissions.xml` into `android/app/src/main/AndroidManifest.xml`.
3. `permission_handler`: follow [the plugin's Android setup](https://pub.dev/packages/permission_handler) (`AndroidManifest` already covers camera/photos for this slice).
4. **ML Kit** is pulled in by `google_mlkit_text_recognition`. The device needs **Google Play services** for the default unbundled Latin model.
5. `flutter run` on a physical Android device or emulator with Play Store. Desktop `flutter run -d linux` cannot run ML Kit.

`image_picker` and ML Kit are not used in unit tests; tests use `ReceiptParser` + `ScriptedOcrEngine`.
