import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sk_works/features/document_warehouse/warehouse_stamp_order119.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('favorite first, then usage, while filtering revoked assets', () async {
    final order = WarehouseStampOrder119('a');
    await order.load();
    await order.used('frequent');
    await order.used('frequent');
    await order.used('recent');
    await order.toggle('favorite');
    expect(
      order
          .sorted({'recent': 'R', 'frequent': 'F', 'favorite': 'S'})
          .map((e) => e.key),
      ['favorite', 'frequent', 'recent'],
    );
    expect(order.sorted({'recent': 'R'}).map((e) => e.key), ['recent']);
    final restored = WarehouseStampOrder119('a');
    await restored.load();
    expect(restored.favorite('favorite'), true);
    expect(
      restored.sorted({'recent': 'R', 'frequent': 'F'}).first.key,
      'frequent',
    );
    final other = WarehouseStampOrder119('b');
    await other.load();
    expect(other.favorite('favorite'), false);
    await restored.replaced('favorite', 'adjusted');
    expect(restored.favorite('adjusted'), true);
    await restored.toggle('favorite');
    expect(restored.favorite('favorite'), false);
  });
}
