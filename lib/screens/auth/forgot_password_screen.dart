import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_widgets.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Forgot Password (11.png, bottom row, panel 4). Sends a reset OTP to the
/// registered mobile (WhatsApp).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().startPasswordReset(
      _mobile.text,
    );
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) {
      Navigator.pushNamed(context, AppRoutes.resetPassword);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      showBottomNav: false,
      children: [
        const AuthHeading(
          title: 'Forgot Password?',
          subtitle:
              "Enter your registered mobile number and we'll send you an OTP",
        ),
        const SizedBox(height: 22),
        Form(
          key: _form,
          child: MobileNumberField(
            controller: _mobile,
            onSubmitted: (_) => _send(),
          ),
        ),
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
        const SizedBox(height: 16),
        PrimaryButton(label: 'Send OTP', loading: busy, onPressed: _send),
        const SizedBox(height: 36),
        const Center(child: _EnvelopeIllustration()),
        const SizedBox(height: 24),
        const Text(
          'The OTP is sent to your mobile on WhatsApp.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
        ),
      ],
    );
  }
}

/// Envelope with a lock badge (drawn with widgets — no image asset).
class _EnvelopeIllustration extends StatelessWidget {
  const _EnvelopeIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      height: 100,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 120,
            height: 90,
            decoration: const BoxDecoration(
              color: AppColors.lightBlue,
              shape: BoxShape.circle,
            ),
          ),
          const Icon(Icons.mail_rounded, size: 84, color: Color(0xFF8DB4EE)),
          Positioned(
            top: 10,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.infoBlue,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 3),
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 16,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
