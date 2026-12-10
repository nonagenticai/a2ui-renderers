// Renders the committed A2UI 1.0 fixture (fixtures/home-hero.json) through
// the upstream a2ui_flutter package and asserts that known content appears
// and that a Button dispatches its action.

import 'dart:convert';
import 'dart:io';

import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
// The upstream a2ui_flutter package still renders flutter/material.dart
// widgets, so this host follows it (same ignore as the package sources).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Object? fixture = jsonDecode(
    File('../fixtures/home-hero.json').readAsStringSync(),
  );

  testWidgets('home-hero fixture renders its text and dispatches a button action',
      (WidgetTester tester) async {
    final List<A2uiRendererAction> actions = <A2uiRendererAction>[];
    final MessageProcessor<ComponentImplementation> processor =
        MessageProcessor<ComponentImplementation>(
      catalogs: [basicCatalog()],
      onAction: actions.add,
    );
    addTearDown(processor.dispose);

    processor.processMessages(<Object?>[fixture]);

    final SurfaceModel<ComponentImplementation>? surface =
        processor.model.getSurface('home-hero-en');
    expect(surface, isNotNull, reason: 'fixture must create the home-hero-en surface');

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: A2uiSurface(surface: surface!))),
    );
    await tester.pumpAndSettle();

    // (a) Known text from the committed fixture renders.
    expect(find.text('AI that finishes the work — '), findsOneWidget);
    expect(find.text('and proves it'), findsOneWidget);
    expect(find.text('A production system for AI work'), findsOneWidget);

    // (b) A Button with an action exists and dispatches when pressed.
    final Finder cta =
        find.widgetWithText(OutlinedButton, 'Explore the design');
    expect(cta, findsOneWidget);
    await tester.tap(cta);
    await tester.pump();

    expect(actions, hasLength(1));
    expect(actions.single.name, 'open');
    expect(actions.single.sourceComponentId, 'act_a1');
    expect(actions.single.surfaceId, 'home-hero-en');
    expect(
      actions.single.context['url'],
      'https://conveyor.nonagentic.ai/design/',
    );
  });
}
