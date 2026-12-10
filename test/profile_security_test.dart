import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/providers/profile_provider.dart';

void main() {
  test('password change validates before calling the server', () async {
    final p = ProfileProvider(remote: true);
    expect(await p.changePassword('', 'abcdef'), isNotNull);
    expect(await p.changePassword('old123', 'abc'), contains('6'));
    expect(await p.changePassword('same12', 'same12'), contains('differ'));
  });

  test('contact OTP validates the new value first', () async {
    final p = ProfileProvider(remote: true);
    expect(await p.sendContactOtp('email', 'nope'), isNotNull);
    expect(await p.sendContactOtp('mobile', '123'), isNotNull);
    expect(await p.changeContact('email', 'a@b.co', '12'), contains('6-digit'));
  });
}
