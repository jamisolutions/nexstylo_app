import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/network/api_client.dart';
import 'package:nexstylo/models/address_model.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/wallet_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(FakeBackend, ApiClient)> signedIn() async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');
    return (fake, api);
  }

  test('addresses: load, add, edit through the backend', () async {
    final (fake, api) = await signedIn();
    final c = CheckoutProvider(remote: true, api: api);
    expect(c.addresses, isEmpty); // no demo addresses in remote mode

    expect(await c.loadAddressesFromServer(), isNull);
    final home = c.addresses.single;
    expect(home.id, 'a1');
    expect(home.type, 'Home');
    expect(home.line1, '12 MG Road');
    expect(home.line2, 'Indiranagar'); // village
    expect(home.city, 'Bengaluru'); // district
    expect(home.pincode, '560038');
    expect(home.phone, '9876543210');
    expect(c.selectedAddressId, 'a1');

    const office = Address(
      id: 'tmp',
      type: 'Office',
      name: 'Priya S',
      line1: '4th Floor, Tech Park',
      line2: 'Whitefield',
      city: 'Bengaluru',
      state: 'Karnataka',
      pincode: '560066',
      phone: '+91 98765 11111',
    );
    expect(await c.saveAddress(office, isNew: true), isNull);
    expect(c.addresses.length, 2);
    expect(c.selectedAddressId, 'a2'); // the new one is selected
    expect(fake.addressRows.last['mobile'], '9876511111'); // +91 stripped

    expect(
      await c.saveAddress(
        c.addresses.last.copyWith(line1: 'Block B'),
        isNew: false,
      ),
      isNull,
    );
    expect(c.addresses.last.line1, 'Block B');

    // Missing locality -> the server's message comes back.
    expect(
      await c.saveAddress(office.copyWith(line2: ''), isNew: true),
      'All fields are required',
    );
    expect(c.addresses.length, 2);

    // No delete on the backend; the default is remembered locally.
    expect(c.canDeleteAddresses, isFalse);
    expect(c.deleteAddress('a2'), isFalse);
    c.setDefaultAddress('a2');
    await Future<void>.delayed(Duration.zero);
    final again = CheckoutProvider(remote: true, api: api);
    await again.loadAddressesFromServer();
    expect(again.defaultAddress!.id, 'a2');

    c.resetAccount();
    expect(c.addresses, isEmpty);
  });

  test('profile: loads the account, saves the name via update-user', () async {
    final (fake, api) = await signedIn();
    final p = ProfileProvider(remote: true, api: api);
    expect(p.profile.name, isEmpty);
    expect(await p.loadFromServer(), isNull);
    expect(p.profile.name, 'Priya Sharma');
    expect(p.username, 'priya_s');
    expect(p.gender, 'Female');
    expect(p.dateOfBirth, DateTime.utc(1995, 4, 12));

    expect(await p.updateName('Priya Rao Iyer'), isNull);
    expect(fake.userFirst, 'Priya');
    expect(fake.userLast, 'Rao Iyer');
    expect(p.profile.name, 'Priya Rao Iyer');

    expect(await p.updateName('X'), isNotNull); // validated before any call
    p.resetAccount();
    expect(p.profile.name, isEmpty);
  });

  test('wallet: Nexcoins summary, settings, history, withdraw', () async {
    final (fake, api) = await signedIn();
    final w = WalletProvider(remote: true, api: api);
    await w.loadFromServer();
    expect(w.summary.available, 250);
    expect(w.summary.pending, 10);
    expect(w.settings.redeemCoinValue, 0.5);
    expect(w.settings.withdrawMinCoins, 100);
    expect(w.balanceP, 12500); // 250 coins x ₹0.5
    expect(w.rewardPoints, 250);

    // History is paginated (2 per page in the fake).
    expect(w.remoteTxns.map((t) => t.id), ['t1', 't2']);
    expect(w.hasMore, isTrue);
    expect(w.remoteTxns.first.title, 'Reward on your order · #ORD1');
    expect(w.remoteTxns.first.isCredit, isTrue);
    expect(w.remoteTxns[1].amount, 5.5);
    await w.loadMore();
    expect(w.remoteTxns.length, 3);
    expect(w.remoteTxns.last.statusLabel, 'Locked');
    expect(w.hasMore, isFalse);

    await w.setTypeFilter('debit');
    expect(w.remoteTxns.map((t) => t.id), ['t2']);
    await w.setTypeFilter(null);

    // Validation / business rules come back from the server.
    expect(
      await w.withdraw(
        coins: 50,
        accountHolderName: 'Priya',
        accountNumber: '123456789012',
        ifsc: 'hdfc0001234',
        bankName: 'HDFC',
      ),
      'Minimum withdrawal is 100 coins',
    );
    expect(
      await w.withdraw(
        coins: 120,
        accountHolderName: 'Priya',
        accountNumber: '123456789012',
        ifsc: 'hdfc0001234',
        bankName: 'HDFC',
      ),
      isNull,
    );
    expect(fake.walletBalance, 130);
    expect(w.summary.available, 130);
    expect(w.remoteTxns.first.source, 'withdrawal');
    expect(w.remoteTxns.first.statusLabel, 'Awaiting approval');
    expect(w.remoteTxns.first.payoutAmount, 60);

    w.resetAccount();
    expect(w.remoteTxns, isEmpty);
  });
}
