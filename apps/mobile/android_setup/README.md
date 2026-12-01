# Android wiring

Preferred: from `apps/mobile` run `bash tool/bootstrap_android.sh` (runs `flutter create` and merges permissions).

Manual:

```bash
flutter create --org com.jasp --project-name jasp_mobile --platforms android .
```

Then:

1. **minSdk** = 24 in `android/app/build.gradle.kts`.
2. Merge `<uses-permission>` from `AndroidManifest.permissions.xml` plus `INTERNET`, `USE_BIOMETRIC`, `USE_FINGERPRINT`.
3. **ML Kit** needs Google Play services on the device/emulator.
4. `flutter run` on a physical Android device or Play emulator. Desktop `flutter run -d linux` cannot run ML Kit.

`image_picker` and ML Kit are not used in unit tests; tests use `ReceiptParser` + `ScriptedOcrEngine` and an in-memory store.
