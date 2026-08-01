// Basic smoke test: the app boots and lands on the login page when signed out.

import 'package:flutter_test/flutter_test.dart';

import 'package:passenger/main.dart';

void main() {
  testWidgets('App boots and shows the login page', (WidgetTester tester) async {
    await tester.pumpWidget(const PassengerPortalApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
