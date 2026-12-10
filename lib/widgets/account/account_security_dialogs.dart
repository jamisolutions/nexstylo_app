import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/profile_provider.dart';

/// Account-security actions backed by the real API (remote profile only):
/// change email / mobile with an OTP, change password, profile photo and
/// account deletion.
class AccountSecurityDialogs {
  AccountSecurityDialogs._();

  static void _toast(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

  /// [type] is `email` or `mobile`.
  static Future<void> changeContact(BuildContext context, String type) =>
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ChangeContactDialog(type: type),
      );

  static Future<void> changePassword(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ChangePasswordDialog(),
  );

  static Future<void> pickPhoto(
    BuildContext context, {
    ImagePicker? picker,
  }) async {
    final profile = context.read<ProfileProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await (picker ?? ImagePicker()).pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (file == null) return;
      final error = await profile.uploadPhoto(file.path);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(error ?? 'Profile photo updated')),
        );
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not open your photos.')),
        );
    }
  }

  static Future<void> deleteAccount(BuildContext context) async {
    final profile = context.read<ProfileProvider>();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your NEXSTYLO account and cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.discountRed),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final error = await profile.deleteAccount();
    if (error != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await auth.logout();
  }
}

class _ChangeContactDialog extends StatefulWidget {
  final String type;
  const _ChangeContactDialog({required this.type});

  @override
  State<_ChangeContactDialog> createState() => _ChangeContactDialogState();
}

class _ChangeContactDialogState extends State<_ChangeContactDialog> {
  final _value = TextEditingController();
  final _otp = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;

  bool get _isEmail => widget.type == 'email';

  @override
  void dispose() {
    _value.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<String?> Function() action,
    VoidCallback onOk,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) onOk();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<ProfileProvider>();
    final label = _isEmail ? 'email address' : 'mobile number';
    return AlertDialog(
      title: Text('Change $label'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _value,
            enabled: !_sent && !_busy,
            keyboardType: _isEmail
                ? TextInputType.emailAddress
                : TextInputType.phone,
            decoration: InputDecoration(labelText: 'New $label'),
          ),
          if (_sent) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _otp,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: InputDecoration(
                labelText: 'Code sent to your new $label',
                counterText: '',
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.discountRed,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _sent
                    ? _run(
                        () => profile.changeContact(
                          widget.type,
                          _value.text,
                          _otp.text,
                        ),
                        () {
                          Navigator.pop(context);
                          AccountSecurityDialogs._toast(
                            context,
                            'Your $label has been updated',
                          );
                        },
                      )
                    : _run(
                        () => profile.sendContactOtp(widget.type, _value.text),
                        () => setState(() => _sent = true),
                      ),
          child: Text(_sent ? 'Verify & save' : 'Send code'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context.read<ProfileProvider>().changePassword(
      _current.text,
      _next.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
      AccountSecurityDialogs._toast(context, 'Password updated');
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _current,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Current password'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _next,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'New password (min 6 characters)',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.discountRed,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy ? null : _save,
          child: const Text('Update'),
        ),
      ],
    );
  }
}
