import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/controller.dart';
import '../data/models.dart';
import 'router.dart';
import 'theme.dart';

class JaspApp extends StatefulWidget {
  const JaspApp({super.key});

  @override
  State<JaspApp> createState() => _JaspAppState();
}

class _JaspAppState extends State<JaspApp> {
  GoRouter? _router;
  JaspController? _bound;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<JaspController>();
    if (_router == null || _bound != controller) {
      _router = createRouter(controller);
      _bound = controller;
    }
    final mode = switch (controller.settings.theme) {
      ThemeChoice.system => ThemeMode.system,
      ThemeChoice.light => ThemeMode.light,
      ThemeChoice.dark => ThemeMode.dark,
    };
    return MaterialApp.router(
      title: 'JASP',
      theme: jaspTheme(Brightness.light),
      darkTheme: jaspTheme(Brightness.dark),
      themeMode: mode,
      routerConfig: _router!,
    );
  }
}
