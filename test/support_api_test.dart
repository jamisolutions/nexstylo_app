import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/network/api_client.dart';
import 'package:nexstylo/core/network/api_exception.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/support_provider.dart';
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

  test('tickets: create, list, chat thread, reply, delete', () async {
    final (fake, api) = await signedIn();
    final sp = SupportProvider(api: api);

    final id = await sp.create(
      name: 'Priya Sharma',
      email: 'priya@example.com',
      mobile: '9876543210',
      relatedTo: 'orders',
      orderId: 'ORD1',
      description: 'My parcel has not arrived',
    );
    expect(id, 't1');
    expect(fake.tickets.single['relatedTo'], 'orders');
    expect(fake.tickets.single['orderId'], 'ORD1');
    expect(sp.tickets.single.ticketNo, 'NEX-00001');

    await sp.load();
    final t = sp.tickets.single;
    expect(t.statusLabel, 'Open');
    expect(t.topicLabel, 'Orders');

    await sp.loadThread(id);
    // The opening message is the ticket description.
    expect(sp.byId(id)!.thread.single.text, 'My parcel has not arrived');
    expect(sp.byId(id)!.thread.single.fromUser, isTrue);

    expect(await sp.send(id, text: 'Any update?'), isNull);
    expect(sp.byId(id)!.thread.length, 2);
    expect(sp.byId(id)!.thread.last.text, 'Any update?');

    // Empty messages are refused before any request.
    final before = fake.calls.length;
    expect(await sp.send(id, text: '  '), isNotNull);
    expect(fake.calls.length, before);

    expect(await sp.delete(id), isNull);
    expect(sp.tickets, isEmpty);
    expect(fake.tickets, isEmpty);
  });

  test('tickets: server validation and signed-out errors surface', () async {
    final (_, api) = await signedIn();
    final sp = SupportProvider(api: api);
    expect(
      () => sp.create(
        name: 'P',
        email: '',
        mobile: '1',
        relatedTo: 'orders',
        description: 'x',
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Missing required fields.',
        ),
      ),
    );

    final out = SupportProvider(api: FakeBackend().api());
    await out.load();
    expect(out.error, 'Unauthorized');
  });
}
