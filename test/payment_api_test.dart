import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/network/api_exception.dart';
import 'package:nexstylo/models/api/media_dtos.dart';
import 'package:nexstylo/models/api/product_mapper.dart';
import 'package:nexstylo/models/cart_item_model.dart';
import 'package:nexstylo/models/nexcoin_models.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/services/payment_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final shirt = productFromApi(
    ApiProductSummary.fromJson({
      '_id': 'db-M1',
      'product_id': 'M1',
      'name': 'Oxford Shirt',
      'regular_price': 1199,
      'sale_price': 999,
      'mainimage': 'products/M1.jpg',
      'gender': 'Male',
    }),
  );
  final items = [CartItem(product: shirt, color: '', size: 'M', quantity: 2)];

  test('transaction id is read from the payment-status redirect', () {
    expect(
      PaymentApi.transactionIdFromUrl(
        'https://nexstylo.com/payment-status/MT9',
      ),
      'MT9',
    );
    expect(PaymentApi.transactionIdFromUrl('https://pay.test/x'), isNull);
    expect(PaymentApi.itemsBody(items).single, {
      'productId': 'db-M1',
      'size': 'M',
      'quantity': 2,
    });
  });

  test('make-payment returns the PhonePe URL; status settles', () async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');

    final s = await PaymentApi.start(items: items, addressId: 'a1', api: api);
    expect(s.redirectUrl, 'https://pay.test/checkout/MT1');
    expect(s.transactionId, 'MT1');
    expect(fake.lastBody['make-payment']!['items'][0]['productId'], 'db-M1');
    expect(fake.lastBody['make-payment']!['useCoins'], false);

    final o = await PaymentApi.settle('MT1', api: api, gap: Duration.zero);
    expect(o.state, PaymentState.success);
    expect(o.coinsEarned, 12);
    final bad = await PaymentApi.settle('MT2', api: api, gap: Duration.zero);
    expect(bad.state, PaymentState.failed);

    fake.freeOrder = true;
    final free = await PaymentApi.start(
      items: items,
      addressId: 'a1',
      useCoins: true,
      couponCode: 'SAVE10',
      api: api,
    );
    expect(free.freeOrder, isTrue);
    expect(fake.lastBody['make-payment']!['couponCode'], 'SAVE10');
    expect(fake.lastBody['make-payment']!['useCoins'], true);
  });

  test('make-payment errors surface; signed out is refused', () async {
    final fake = FakeBackend();
    await expectLater(
      PaymentApi.start(items: items, addressId: 'a1', api: fake.api()),
      throwsA(isA<ApiException>()),
    );
  });

  test('coin redemption estimate follows the server rules', () {
    const s = NexcoinSettings(
      redeemCoinValue: 1,
      redeemMaxPercentOfOrder: 50,
      redeemMinOrderAmount: 500,
    );
    expect(s.redemptionFor(100000, 300).$2, 30000); // balance-limited
    expect(s.redemptionFor(100000, 900).$2, 50000); // 50% cap
    expect(s.redemptionFor(40000, 900).$2, 0); // under the minimum
  });
}
