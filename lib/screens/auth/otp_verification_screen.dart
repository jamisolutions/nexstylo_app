import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/auth/auth_widgets.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// OTP Verification (11.png, bottom row, panel 2).
///
/// * Login: one code sent to the mobile (WhatsApp).
/// * Registration: the backend requires two codes — one for the email and
///   one for the mobile — before it creates the account.
///
/// Entered codes are only held in the text fields, never stored.
class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otp = TextEditingController();
  final _emailOtp = TextEditingController();
  Timer? _timer;
  int _seconds = AuthProvider.resendSeconds;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = AuthProvider.resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    _emailOtp.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    final error = await context.read<AuthProvider>().resendOtp();
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _otp.clear();
    _emailOtp.clear();
    setState(() => _error = null);
    _startTimer();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('A new OTP has been sent')));
  }

  Future<void> _verify() async {
    final auth = context.read<AuthProvider>();
    final profile = context.read<ProfileProvider>();
    final registering = auth.otpPurpose == OtpPurpose.register;
    final error = registering
        ? await auth.completeRegistration(
            emailOtp: _emailOtp.text,
            mobileOtp: _otp.text,
          )
        : await auth.verifyLoginOtp(_otp.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _timer?.cancel();
    await profile.loadFromServer();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            registering
                ? 'Account created — welcome to Nexstylo!'
                : 'Signed in successfully',
          ),
        ),
      );
    AppNav.completeSignIn(context);
  }

  String get _countdown => '00:${_seconds.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final mobile = auth.otpMobile;
    final registering = auth.otpPurpose == OtpPurpose.register;

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      showBottomNav: false,
      children: [
        const SizedBox(height: 8),
        if (mobile == null) ...[
          const AuthHeading(
            title: 'Enter OTP',
            subtitle: 'Your verification session has ended.',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Back to Login',
            onPressed: () => AppNav.backToLogin(context),
          ),
        ] else ...[
          if (registering) ...[
            AuthHeading(
              title: 'Verify Your Account',
              subtitle:
                  'Enter the codes we sent to your email\n'
                  'and ${maskIndianMobile(mobile)}',
            ),
            const SizedBox(height: 22),
            _CodeLabel('Email OTP  ·  ${auth.otpEmail ?? ''}'),
            const SizedBox(height: 8),
            OtpInput(
              controller: _emailOtp,
              hasError: _error != null,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 18),
            _CodeLabel('Mobile OTP  ·  WhatsApp'),
            const SizedBox(height: 8),
            OtpInput(
              controller: _otp,
              hasError: _error != null,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
          ] else ...[
            AuthHeading(
              title: 'Enter OTP',
              subtitle:
                  "We've sent a 6-digit code to\n${maskIndianMobile(mobile)}",
            ),
            const SizedBox(height: 26),
            OtpInput(
              controller: _otp,
              hasError: _error != null,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onCompleted: (_) => _verify(),
            ),
          ],
          const SizedBox(height: 10),
          if (_error != null)
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.discountRed,
                fontSize: 12.5,
              ),
            ),
          const SizedBox(height: 18),
          Center(
            child: _seconds > 0
                ? Text(
                    'Resend OTP in $_countdown',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.secondaryText,
                    ),
                  )
                : TextButton(
                    onPressed: auth.isBusy ? null : _resend,
                    child: const Text(
                      'Resend OTP',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 26),
          PrimaryButton(
            label: registering ? 'Verify & Create Account' : 'Verify',
            loading: auth.isBusy,
            onPressed: _verify,
          ),
        ],
      ],
    );
  }
}

class _CodeLabel extends StatelessWidget {
  final String text;
  const _CodeLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: AppColors.secondaryText,
    ),
  );
}
