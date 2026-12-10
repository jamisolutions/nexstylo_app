import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/profile_provider.dart';
import '../../services/banner_api.dart';
import '../../widgets/common/app_media.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/auth/auth_widgets.dart';
import '../../widgets/common/primary_button.dart';

/// Login (11.png, bottom row, panel 1). Signs in against the backend either
/// with email/mobile + password or with a mobile OTP; no bottom navigation.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _usePassword = true;
  String? _error;
  String? _bannerMedia;

  @override
  void initState() {
    super.initState();
    BannerApi.loginBanner().then((b) {
      if (mounted && b != null) setState(() => _bannerMedia = b.mobileFirst);
    });
  }

  @override
  void dispose() {
    _mobile.dispose();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  void _setMode(bool usePassword) => setState(() {
    _usePassword = usePassword;
    _error = null;
  });

  Future<void> _continue() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final profile = context.read<ProfileProvider>();
    final error = _usePassword
        ? await auth.loginWithPassword(_identifier.text, _password.text)
        : await auth.requestLoginOtp(_mobile.text);
    if (!mounted) return;
    setState(() => _error = error);
    if (error != null) return;
    if (_usePassword) {
      _password.clear();
      await profile.loadFromServer();
      if (mounted) AppNav.completeSignIn(context);
    } else {
      Navigator.pushNamed(context, AppRoutes.otpVerification);
    }
  }

  void _back() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.shop);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    final top = MediaQuery.paddingOf(context).top;
    final bannerHeight = top + MediaQuery.sizeOf(context).width * 0.4;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            SizedBox(
              height: bannerHeight + 20,
              child: Stack(
                children: [
                  Positioned.fill(
                    bottom: 0,
                    child: _bannerMedia == null
                        ? Image.asset(
                            AppAssets.loginBanner,
                            fit: BoxFit.cover,
                            alignment: const Alignment(0.3, -0.2),
                            errorBuilder: (_, _, _) =>
                                Container(color: AppColors.lightGrey),
                          )
                        : AppMedia(
                            value: _bannerMedia,
                            fit: BoxFit.cover,
                            fallbackAsset: AppAssets.loginBanner,
                          ),
                  ),
                  Positioned(
                    top: top + 6,
                    left: 8,
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 22,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding + 4,
                4,
                AppSizes.screenPadding + 4,
                24,
              ),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthHeading(
                      title: 'Welcome Back',
                      subtitle: 'Sign in to your Nexstylo account',
                    ),
                    const SizedBox(height: 22),
                    _ModeToggle(usePassword: _usePassword, onChanged: _setMode),
                    const SizedBox(height: 16),
                    if (_usePassword) ...[
                      AuthTextField(
                        controller: _identifier,
                        hint: 'Email or Mobile Number',
                        icon: Icons.person_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        action: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Enter your email or mobile number'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      PasswordField(
                        controller: _password,
                        hint: 'Password',
                        validator: (v) =>
                            (v ?? '').isEmpty ? 'Enter your password' : null,
                      ),
                    ] else
                      MobileNumberField(
                        controller: _mobile,
                        onSubmitted: (_) => _continue(),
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
                    PrimaryButton(
                      label: _usePassword ? 'Sign In' : 'Send OTP',
                      loading: busy,
                      onPressed: _continue,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppRoutes.forgotPassword,
                        ),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'New to Nexstylo? ',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.register),
                          child: const Text(
                            'Create an account',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Password | OTP" switch above the login fields.
class _ModeToggle extends StatelessWidget {
  final bool usePassword;
  final ValueChanged<bool> onChanged;
  const _ModeToggle({required this.usePassword, required this.onChanged});

  Widget _tab(String label, bool selected, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlack : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.white : AppColors.primaryText,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _tab('Password', usePassword, () => onChanged(true)),
          _tab('Mobile OTP', !usePassword, () => onChanged(false)),
        ],
      ),
    );
  }
}
