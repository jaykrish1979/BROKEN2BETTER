import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/jasp_app.dart';
import 'data/controller.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final auth = LocalAuthentication();
  final controller = JaspController(
    store: PrefsStore(prefs),
    biometricAuth: () async {
      try {
        final can = await auth.canCheckBiometrics || await auth.isDeviceSupported();
        if (!can) return true; // stub: no hardware, treat as confirmed
        return await auth.authenticate(
          localizedReason: 'Unlock JASP',
          options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
        );
      } catch (_) {
        return true;
      }
    },
  );
  await controller.bootstrap();
  runApp(
    ChangeNotifierProvider.value(
      value: controller,
      child: const JaspApp(),
    ),
  );
}
