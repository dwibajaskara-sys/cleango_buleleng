import 'package:cleango_buleleng/core/local_db/draft_dao.dart';
import 'package:cleango_buleleng/models/draft_order.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('does not access SQLite for drafts on web', () async {
    final dao = DraftDao();

    expect(await dao.getByUserId('customer-1'), isNull);
    await dao.save(const DraftOrder(userId: 'customer-1'));
    await dao.deleteForUser('customer-1');
  }, skip: !kIsWeb);
}
