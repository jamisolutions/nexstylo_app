import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/models/api/product_mapper.dart';
import 'package:nexstylo/models/api/media_dtos.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/review_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final card = productFromApi(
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

  test('remote reviews: load, create, edit, delete', () async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');
    final rp = ReviewProvider(remote: true, api: api)..username = 'priya_s';

    await rp.loadFor(card);
    expect(rp.reviewsFor(card).length, 4);
    expect(rp.myReviewFor(card), isNull);
    expect(rp.summary(card).total, 4);
    expect(rp.summary(card).average, 3.8);

    // Validation happens before any request.
    final calls = fake.calls.length;
    expect(
      await rp.submitRemote(product: card, rating: 0, title: '', text: 'x'),
      containsPair('rating', isNotEmpty),
    );
    expect(fake.calls.length, calls);

    // Backend rule: only buyers delivered >= 7 days ago can review.
    fake.reviewEligible = false;
    final denied = await rp.submitRemote(
      product: card,
      rating: 5,
      title: 'Great',
      text: 'Really great shirt, fits well.',
    );
    expect(denied['form'], contains('7 days'));
    expect(rp.hasReviewedProduct(card), isFalse);

    fake.reviewEligible = true;
    expect(
      await rp.submitRemote(
        product: card,
        rating: 5,
        title: 'Great',
        text: 'Really great shirt, fits well.',
      ),
      isEmpty,
    );
    expect(rp.reviewsFor(card).length, 5);
    final mine = rp.myReviewFor(card)!;
    expect(mine.isMine, isTrue);
    expect(mine.title, 'Great');

    // Submitting again edits the existing review (update-comment).
    expect(
      await rp.submitRemote(
        product: card,
        rating: 3,
        title: 'Okay',
        text: 'On reflection it is just okay.',
      ),
      isEmpty,
    );
    expect(rp.reviewsFor(card).length, 5);
    expect(rp.myReviewFor(card)!.rating, 3);
    expect(fake.calls, contains('POST update-comment/mine1'));

    expect(await rp.deleteMyReview(card), isNull);
    expect(rp.reviewsFor(card).length, 4);
    expect(rp.hasReviewedProduct(card), isFalse);
  });

  test('signed-out review attempt surfaces the server message', () async {
    final fake = FakeBackend();
    final rp = ReviewProvider(remote: true, api: fake.api());
    final r = await rp.submitRemote(
      product: card,
      rating: 4,
      title: 'Nice',
      text: 'Nice shirt, would buy again.',
    );
    expect(r['form'], 'Unauthorized');
  });
}
