import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_widgets.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Set New Password (11.png, bottom row, panel 5). Needs the OTP sent by the
/// previous step plus the new password (`POST reset-password`).
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _otp.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().completePasswordReset(
      _otp.text,
      _password.text,
      _confirm.text,
    );
    if (!mounted) return;
    setState(() => _error = error);
    if (error != null) return;
    _otp.clear();
    _password.clear();
    _confirm.clear();
    // Remove Forgot / Reset from the stack so Back cannot repeat the reset.
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.passwordResetSuccess,
      (route) =>
          route.settings.name != AppRoutes.forgotPassword &&
          route.settings.name != AppRoutes.resetPassword,
    );
  }

  Future<void> _resend() async {
    final error = await context.read<AuthProvider>().resendResetOtp();
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('A new OTP has been sent')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.hasResetSession && !auth.resetCompleted) {
      return NexstyloPageScaffold(
        header: HeaderIcons.bag,
        showBottomNav: false,
        children: [
          const AuthHeading(
            title: 'Set New Password',
            subtitle: 'Your reset session has expired. Please start again.',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Back to Login',
            onPressed: () => AppNav.backToLogin(context),
          ),
        ],
      );
    }

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      showBottomNav: false,
      children: [
        const AuthHeading(
          title: 'Set New Password',
          subtitle:
              'Enter the OTP sent to your mobile and choose a new password',
        ),
        const SizedBox(height: 22),
        Form(
          key: _form,
          child: Column(
            children: [
              AuthTextField(
                controller: _otp,
                hint: '6-digit OTP',
                icon: Icons.sms_outlined,
                keyboardType: TextInputType.number,
                maxLength: 6,
                action: TextInputAction.next,
                validator: (v) => AuthProvider.digits(v ?? '').length == 6
                    ? null
                    : 'Enter the 6-digit OTP',
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: auth.isBusy ? null : _resend,
                  child: const Text('Resend OTP'),
                ),
              ),
              PasswordField(
                controller: _password,
                hint: 'New Password',
                action: TextInputAction.next,
                onChanged: (_) => setState(() => _error = null),
                validator: (v) => PasswordRules.isValid(v ?? '')
                    ? null
                    : 'Password does not meet all requirements',
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _confirm,
                hint: 'Confirm New Password',
                onChanged: (_) => setState(() => _error = null),
                validator: (v) => (v ?? '').isEmpty
                    ? 'Please confirm your new password'
                    : v != _password.text
                    ? 'Passwords do not match'
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PasswordRequirementIndicator(password: _password.text),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: const TextStyle(
              color: AppColors.discountRed,
              fontSize: 12.5,
            ),
          ),
        ],
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'Reset Password',
          loading: auth.isBusy,
          onPressed: _reset,
        ),
      ],
    );
  }
}
