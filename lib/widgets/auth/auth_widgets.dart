import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';

/// Bold auth heading with a grey subtitle.
class AuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  const AuthHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

InputDecoration _decoration({
  required String hint,
  Widget? prefix,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: c, width: w),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.secondaryText, fontSize: 14),
    prefixIcon: prefix,
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.white,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.primaryBlack, 1.4),
    errorBorder: border(AppColors.discountRed),
    focusedErrorBorder: border(AppColors.discountRed, 1.4),
  );
}

/// Outlined text field with a leading icon.
class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final TextInputAction? action;
  final int maxLines;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.validator,
    this.action,
    this.maxLines = 1,
    this.maxLength,
    this.autofillHints,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: action,
      validator: validator,
      onChanged: onChanged,
      maxLines: maxLines,
      maxLength: maxLength,
      enabled: enabled,
      autofillHints: autofillHints,
      decoration: _decoration(
        hint: hint,
        prefix: Icon(icon, size: 20, color: AppColors.secondaryText),
      ),
    );
  }
}

/// "+91 | Mobile Number" field (numeric, 10 digits).
class MobileNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final IconData icon;

  const MobileNumberField({
    super.key,
    required this.controller,
    this.validator = AuthProvider.validateMobile,
    this.onSubmitted,
    this.icon = Icons.person_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      maxLength: 10,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: validator,
      onFieldSubmitted: onSubmitted,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      decoration: _decoration(
        hint: 'Mobile Number',
        prefix: Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: AppColors.secondaryText),
              const SizedBox(width: 10),
              const Text(
                '+91',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 10),
              Container(width: 1, height: 22, color: AppColors.border),
            ],
          ),
        ),
      ),
    );
  }
}

/// Obscured password field with a visibility toggle.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction? action;

  const PasswordField({
    super.key,
    required this.controller,
    required this.hint,
    this.validator,
    this.onChanged,
    this.action,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      validator: widget.validator,
      onChanged: widget.onChanged,
      textInputAction: widget.action,
      decoration: _decoration(
        hint: widget.hint,
        prefix: const Icon(
          Icons.lock_outline_rounded,
          size: 20,
          color: AppColors.secondaryText,
        ),
        suffix: IconButton(
          tooltip: _obscure ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
            color: AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}

/// Live password requirement checklist (green when met, grey otherwise).
class PasswordRequirementIndicator extends StatelessWidget {
  final String password;
  const PasswordRequirementIndicator({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in PasswordRules.check(password))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Semantics(
              label: '${c.label}, ${c.met ? 'met' : 'not met'}',
              child: Row(
                children: [
                  Icon(
                    c.met ? Icons.check_circle_rounded : Icons.check_rounded,
                    size: 17,
                    color: c.met
                        ? AppColors.successGreen
                        : AppColors.secondaryText.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      c.label,
                      style: TextStyle(
                        fontSize: 13,
                        color: c.met
                            ? AppColors.successGreen
                            : AppColors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "—— OR ——" separator.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'OR',
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

enum SocialProvider { google, apple }

/// Outlined "Continue with Google / Apple" button (simulated sign-in).
class SocialLoginButton extends StatelessWidget {
  final SocialProvider provider;
  final VoidCallback? onPressed;
  const SocialLoginButton({super.key, required this.provider, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final google = provider == SocialProvider.google;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          foregroundColor: AppColors.primaryText,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            google
                ? const _GoogleMark()
                : const Icon(Icons.apple, size: 24, color: AppColors.black),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                google ? 'Continue with Google' : 'Continue with Apple',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A simple four-colour "G" mark (no brand asset is bundled).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => const SweepGradient(
        colors: [
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
          Color(0xFF34A853),
          Color(0xFF4285F4),
          Color(0xFFEA4335),
        ],
        stops: [0.0, 0.3, 0.55, 0.8, 1.0],
      ).createShader(rect),
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
          height: 1,
        ),
      ),
    );
  }
}

/// Six OTP boxes backed by one hidden numeric field, so typing moves focus
/// forward, backspace moves back and pasting a 6-digit code fills every box.
class OtpInput extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final int length;

  const OtpInput({
    super.key,
    required this.controller,
    this.onChanged,
    this.onCompleted,
    this.hasError = false,
    this.length = 6,
  });

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(_onText);
  }

  void _onText() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Semantics(
      label: 'One-time password, ${text.length} of ${widget.length} digits',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focus.requestFocus(),
        child: Stack(
          children: [
            // The real input: invisible, but focusable and pasteable.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  key: const Key('otp_field'),
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: widget.length,
                  showCursor: false,
                  enableInteractiveSelection: true,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  decoration: const InputDecoration(counterText: ''),
                  onChanged: (v) {
                    widget.onChanged?.call(v);
                    if (v.length == widget.length) widget.onCompleted?.call(v);
                  },
                ),
              ),
            ),
            IgnorePointer(
              child: Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _box(i, text)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _box(int i, String text) {
    final filled = i < text.length;
    final current =
        _focus.hasFocus && i == text.length.clamp(0, widget.length - 1);
    final Color border = widget.hasError
        ? AppColors.discountRed
        : current
        ? AppColors.primaryBlack
        : AppColors.border;
    return AspectRatio(
      aspectRatio: 0.88,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border, width: current ? 1.5 : 1),
        ),
        child: Text(
          filled ? text[i] : '',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Simulated Google / Apple sign-in: explains that live sign-in is not
/// connected, then signs in as the demo user. Returns true on success.
Future<bool> simulateSocialSignIn(
  BuildContext context,
  SocialProvider provider,
  Future<void> Function() signIn,
) async {
  final name = provider == SocialProvider.google ? 'Google' : 'Apple';
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text('Continue with $name'),
      content: Text(
        'Live $name sign-in is not connected in this demo. No $name account '
        'details are requested or used.\n\nContinue as the demo customer?',
        style: const TextStyle(color: AppColors.secondaryText, height: 1.45),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.secondaryText),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Continue (demo)',
            style: TextStyle(
              color: AppColors.primaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await signIn();
  return true;
}

/// "Demo code: 123456" style hint chip.
class DemoHint extends StatelessWidget {
  final String text;
  const DemoHint(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AppColors.infoBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
