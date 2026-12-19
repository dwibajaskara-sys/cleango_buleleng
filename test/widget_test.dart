import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/app.dart';

void main() {
  testWidgets('CleanGoApp starts at Splash without exception', (tester) async {
    await tester.pumpWidget(const CleanGoApp());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('CleanGo Buleleng'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
