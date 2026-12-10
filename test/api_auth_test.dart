import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/network/api_exception.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

RegistrationData _reg({String email = 'asha@example.com'}) => RegistrationData(
  firstName: 'Asha',
  lastName: 'Rao',
  username: 'asha_rao',
  gender: 'Female',
  dateOfBirth: '2000-01-31',
  email: email,
  mobile: '9000000001',
  address: '12 MG Road',
  pincode: '560001',
  village: 'Bengaluru',
  district: 'Bengaluru Urban',
  state: 'Karnataka',
  country: 'India',
  password: 'Strong@123',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ApiClient', () {
    test('captures the token cookie and replays it', () async {
      final fake = FakeBackend();
      final api = fake.api();
      expect(api.hasSession, isFalse);
      await api.post(
        'user-login',
        body: {'email': 'priya@example.com', 'password': 'Secret@123'},
      );
      expect(api.hasSession, isTrue);
      final me = await api.get('check-login');
      expect(me.map['username'], 'priya_s');
    });

    test('normalises {message} and {error} bodies into ApiException', () async {
      final api = FakeBackend().api();
      await expectLater(
        api.post('user-login', body: {'email': 'x@y.co', 'password': 'bad'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Invalid Password',
          ),
        ),
      );
      await expectLater(
        api.post('send-otp-1', body: {'type': 'mobile', 'value': '9111111111'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'mobile not registered',
          ),
        ),
      );
    });

    test('a rejected session is cleared and reported', () async {
      final fake = FakeBackend();
      final api = fake.api();
      await api.post(
        'user-login',
        body: {'email': 'priya@example.com', 'password': 'Secret@123'},
      );
      var expired = 0;
      api.onSessionExpired = () => expired++;
      fake.rejectSessions = true; // JWT expired server-side
      await expectLater(
        api.get('check-login'),
        throwsA(
          isA<ApiException>().having((e) => e.isUnauthorized, '401', true),
        ),
      );
      expect(api.hasSession, isFalse);
      expect(expired, 1);
    });
  });

  group('AuthProvider (against the backend contract)', () {
    test('validators follow backend rules', () {
      expect(AuthProvider.validateMobile('5876543210'), isNotNull);
      expect(AuthProvider.validateMobile('9876543210'), isNull);
      expect(AuthProvider.validateUsername('abcd'), isNotNull);
      expect(AuthProvider.validateUsername('Abcde'), isNotNull);
      expect(AuthProvider.validateUsername('abc_e1'), isNull);
      expect(AuthProvider.validatePincode('5600'), isNotNull);
      expect(AuthProvider.validatePincode('560001'), isNull);
    });

    test('password login signs in and logout signs out', () async {
      final fake = FakeBackend();
      final auth = AuthProvider(api: fake.api());
      expect(
        await auth.loginWithPassword('priya@example.com', 'wrong'),
        'Invalid Password',
      );
      expect(auth.isSignedIn, isFalse);
      expect(
        await auth.loginWithPassword('priya@example.com', 'Secret@123'),
        isNull,
      );
      expect(auth.isSignedIn, isTrue);
      expect(auth.username, 'priya_s');
      await auth.logout();
      expect(auth.isSignedIn, isFalse);
      expect(fake.calls, contains('GET user-logout'));
    });

    test('OTP login: unknown mobile rejected, wrong code rejected', () async {
      final fake = FakeBackend();
      final auth = AuthProvider(api: fake.api());
      expect(await auth.requestLoginOtp('98765'), isNotNull);
      expect(await auth.requestLoginOtp('9111111111'), 'mobile not registered');
      expect(await auth.requestLoginOtp('9000011111'), isNull);
      expect(auth.otpPurpose, OtpPurpose.login);
      expect(await auth.verifyLoginOtp('12345'), contains('6-digit'));
      expect(await auth.verifyLoginOtp('000000'), contains('Invalid'));
      expect(await auth.verifyLoginOtp(FakeBackend.otp), isNull);
      expect(auth.isSignedIn, isTrue);
      expect(auth.hasOtpSession, isFalse);
    });

    test(
      'registration sends both OTPs, posts add-user, then signs in',
      () async {
        final fake = FakeBackend();
        final auth = AuthProvider(api: fake.api());
        expect(await auth.startRegistration(_reg()), isNull);
        expect(auth.needsEmailOtp, isTrue);
        expect(
          fake.calls.where((c) => c == 'POST send-otp').length,
          2,
          reason: 'one OTP for email and one for mobile',
        );
        expect(
          await auth.completeRegistration(emailOtp: '1', mobileOtp: '123456'),
          contains('email OTP'),
        );
        expect(
          await auth.completeRegistration(
            emailOtp: FakeBackend.otp,
            mobileOtp: FakeBackend.otp,
          ),
          isNull,
        );
        expect(auth.isSignedIn, isTrue);
        expect(fake.calls, contains('POST add-user'));
        for (final f in [
          'firstname',
          'lastname',
          'username',
          'gender',
          'dateofbirth',
          'email',
          'mobile',
          'address',
          'pincode',
          'village',
          'district',
          'state',
          'country',
          'password',
          'emailotp',
          'mobileotp',
        ]) {
          expect(fake.lastMultipart, contains('name="$f"'), reason: f);
        }
      },
    );

    test('password reset needs the OTP and a valid password', () async {
      final fake = FakeBackend();
      final auth = AuthProvider(api: fake.api());
      expect(
        await auth.completePasswordReset('123456', 'Nexstylo@1', 'Nexstylo@1'),
        contains('expired'),
      );
      expect(await auth.startPasswordReset('9876543210'), isNull);
      expect(auth.hasResetSession, isTrue);
      expect(
        await auth.completePasswordReset('123456', 'Nexstylo@1', 'Other@123'),
        contains('match'),
      );
      expect(
        await auth.completePasswordReset('123456', 'weak', 'weak'),
        contains('requirements'),
      );
      expect(
        await auth.completePasswordReset('000000', 'Nexstylo@1', 'Nexstylo@1'),
        contains('Invalid'),
      );
      expect(
        await auth.completePasswordReset('123456', 'Nexstylo@1', 'Nexstylo@1'),
        isNull,
      );
      expect(auth.resetCompleted, isTrue);
      expect(auth.hasResetSession, isFalse);
    });

    test('load() restores a saved session and drops a rejected one', () async {
      final fake = FakeBackend();
      final api = fake.api();
      final first = AuthProvider(api: api);
      await first.loginWithPassword('priya@example.com', 'Secret@123');
      // New provider, same stored cookie (same ApiClient/store).
      final second = AuthProvider(api: api);
      await second.load();
      expect(second.isSignedIn, isTrue);

      final fresh = AuthProvider(api: fake.api());
      await fresh.load();
      expect(fresh.isSignedIn, isFalse);
    });

    test('profile is filled from get-user-details', () async {
      final fake = FakeBackend();
      final api = fake.api();
      await AuthProvider(
        api: api,
      ).loginWithPassword('priya@example.com', 'Secret@123');
      final profile = ProfileProvider();
      expect(await profile.loadFromServer(api), isNull);
      expect(profile.profile.name, 'Priya Sharma');
      expect(profile.profile.email, 'priya@example.com');
    });
  });
}
