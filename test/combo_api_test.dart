import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/models/checkout_model.dart';
import 'package:nexstylo/models/combo_models.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/combo_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('combos: list, detail, bag add / quantity / remove', () async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');
    final p = ComboProvider(api: api);

    await p.loadCombos();
    expect(p.combos.single.name, 'Shirt + Tee');
    final c = p.combos.single;
    expect(c.priceP, 149900);
    expect(c.savingP, 50100);
    expect(c.unitCount, 2);
    expect(c.items.first.sizes.keys, ['M']); // size L has no stock
    expect((await p.loadCombo('c1'))!.isLive, isTrue);
    expect(await p.loadCombo('zzz'), isNull);

    expect(
      await p.addToCart(c, [const ComboPick('p1', 'M')]),
      'Pick a size for every item',
    );
    expect(
      await p.addToCart(c, [
        const ComboPick('p1', 'M'),
        const ComboPick('p2', 'S'),
      ]),
      isNull,
    );
    expect(p.cart.single.picks.map((x) => x.size), ['M', 'S']);
    expect(p.cartTotalP, 149900);

    expect(await p.setQuantity(p.cart.single, 2), isNull);
    expect(p.cartCount, 2);
    expect(p.cartTotalP, 299800);
    expect(p.checkoutBody().single['quantity'], 2);

    final b =
        const PriceBreakdown(
          itemCount: 1,
          totalMrpP: 120000,
          subtotalP: 100000,
          productDiscountP: 20000,
          couponDiscountP: 0,
          shippingP: 0,
          totalPayableP: 100000,
        ).withCombos(
          priceP: p.cartTotalP,
          listP: p.cartListTotalP,
          units: p.cartCount,
        );
    expect(b.totalPayableP, 399800);
    expect(b.itemCount, 3);

    expect(await p.remove(p.cart.single), isNull);
    expect(p.cart, isEmpty);
    p.reset();
  });
}
