import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musly/l10n/app_localizations.dart';
import 'package:musly/widgets/dialogs/privacy_policy_dialog.dart';

void main() {
  testWidgets('PrivacyPolicyDialog gradient header spans full dialog width',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: PrivacyPolicyDialog(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dialogFinder = find.byType(Dialog);
    expect(dialogFinder, findsOneWidget);

    final cardFinder = find.descendant(
      of: dialogFinder,
      matching: find.byType(Material),
    ).first;

    final headerFinder = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).gradient != null,
    );
    expect(headerFinder, findsOneWidget);

    final cardBox = tester.getRect(cardFinder);
    final headerBox = tester.getRect(headerFinder);

    expect(headerBox.left, closeTo(cardBox.left, 0.01));
    expect(headerBox.right, closeTo(cardBox.right, 0.01));
    expect(headerBox.top, closeTo(cardBox.top, 0.01));
  });
}
