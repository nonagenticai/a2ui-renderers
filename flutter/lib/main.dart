// Flutter host for the committed A2UI 1.0 fixture.
//
// Loads `fixtures/home-hero.json` from the repository root (the default
// `../fixtures/home-hero.json` resolves when `flutter run` starts in
// `flutter/`), processes it with the upstream `a2ui_flutter` adapter and
// renders the resulting surface. Override the path with
// `--dart-define=FIXTURE=<path>`.

import 'dart:convert';
import 'dart:io';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
// The upstream a2ui_flutter package still renders flutter/material.dart
// widgets, so this host follows it (same ignore as the package sources).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

const String _fixturePath = String.fromEnvironment(
  'FIXTURE',
  defaultValue: '../fixtures/home-hero.json',
);

void main() {
  runApp(const A2uiHostApp());
}

class A2uiHostApp extends StatefulWidget {
  const A2uiHostApp({super.key});

  @override
  State<A2uiHostApp> createState() => _A2uiHostAppState();
}

class _A2uiHostAppState extends State<A2uiHostApp> {
  late final MessageProcessor<ComponentImplementation> _processor;
  SurfaceModel<ComponentImplementation>? _surface;
  String? _error;
  String? _lastAction;

  @override
  void initState() {
    super.initState();
    _processor = MessageProcessor<ComponentImplementation>(
      catalogs: [basicCatalog()],
      onAction: (action) => setState(
        () => _lastAction = '${action.name} ${action.context}',
      ),
      onError: (error) => setState(() => _error = '${error.code}: ${error.message}'),
    );
    _load();
  }

  void _load() {
    try {
      final Object? fixture =
          jsonDecode(File(_fixturePath).readAsStringSync());
      _processor.processMessages([fixture]);
      final SurfaceModel<ComponentImplementation>? surface =
          _processor.model.getSurface('home-hero-en');
      if (surface == null) {
        throw StateError('fixture produced no surface "home-hero-en"');
      }
      setState(() => _surface = surface);
    } on Object catch (error) {
      setState(() => _error = 'Failed to load $_fixturePath: $error');
    }
  }

  @override
  void dispose() {
    _processor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SurfaceModel<ComponentImplementation>? surface = _surface;
    return MaterialApp(
      title: 'A2UI Flutter host',
      home: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('ERROR: $_error'),
                ),
              if (_lastAction != null)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Action: $_lastAction'),
                ),
              Expanded(
                child: surface == null
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: A2uiSurface(
                          key: ObjectKey(surface),
                          surface: surface,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
