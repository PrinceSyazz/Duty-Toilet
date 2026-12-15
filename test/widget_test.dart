import 'package:duty/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('creates a profile and opens the Home screen', (tester) async {
    await tester.pumpWidget(const DutyApp());

    expect(find.text('A little time for you.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Ready when you are.'), findsOneWidget);
    expect(find.text('Alex'), findsOneWidget);
  });

  testWidgets('bottom navigation and home swipe stay in sync', (tester) async {
    await tester.pumpWidget(const DutyApp());
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Alex');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('nav-history')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-home')));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('home-swipe-surface')),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fun Facts'), findsWidgets);
    expect(find.textContaining('Garu kaki kiri'), findsOneWidget);
  });
}
