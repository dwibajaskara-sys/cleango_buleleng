import 'package:flutter_test/flutter_test.dart';

import 'package:cleango_buleleng/app.dart';

void main() {
  testWidgets('CleanGoApp starts at Splash without exception', (tester) async {
    await tester.pumpWidget(const CleanGoApp());

    expect(tester.takeException(), isNull);
    expect(find.text('Splash dan Cek Sesi'), findsOneWidget);
    expect(find.text('Screen 1'), findsOneWidget);
  });
}
