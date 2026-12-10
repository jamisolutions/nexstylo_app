import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/profile_provider.dart';
import '../auth/auth_widgets.dart';
import '../common/app_dialogs.dart';
import '../common/primary_button.dart';
import 'account_security_dialogs.dart';

/// Lightweight account dialogs (Settings, About, Legal) and the profile
/// editor — no extra full screens.
class AccountDialogs {
  AccountDialogs._();

  static Future<void> settings(BuildContext context) {
    var orderAlerts = true;
    var offerAlerts = true;
    return showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          ),
          title: const Text('Settings'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Order updates'),
                value: orderAlerts,
                activeThumbColor: AppColors.primaryBlack,
                onChanged: (v) => setState(() => orderAlerts = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Offers & promotions'),
                value: offerAlerts,
                activeThumbColor: AppColors.primaryBlack,
                onChanged: (v) => setState(() => offerAlerts = v),
              ),
              const SizedBox(height: 8),
              const Text(
                'Demo preferences for this session only. Language: English · '
                'App version 1.0.0 (prototype).',
                style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Done',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> about(BuildContext context) => AppDialogs.info(
    context,
    title: 'About Nexstylo',
    body:
        'NEXSTYLO — Fashion for every you.\n\n'
        'This is a frontend prototype. Products, orders, wallet balance, '
        'coupons and notifications are demo data stored on this device.',
  );

  static Future<void> legal(BuildContext context) => AppDialogs.info(
    context,
    title: 'Legal & Policies',
    body:
        'Terms & Conditions, Privacy Policy, Return Policy (7 days from '
        'delivery) and Shipping Policy (free above ₹999).\n\n'
        'These are demo policies for the prototype. No real contract, '
        'payment or data processing takes place.',
  );

  /// Profile editor sheet. Saving raises a local "Account Update"
  /// notification.
  static Future<void> editProfile(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _EditProfileSheet(),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet();

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _form = GlobalKey<FormState>();
  late final _remote = context.read<ProfileProvider>().remote;
  late final _profile = context.read<ProfileProvider>().profile;

  Widget _readOnly(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: AppColors.lightGrey,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
    ),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AppColors.secondaryText),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
  Widget _linkAction(String label, VoidCallback onTap, {bool danger = false}) =>
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onTap,
          child: Text(
            label,
            style: TextStyle(
              color: danger ? AppColors.discountRed : AppColors.primaryText,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      );
  late final _name = TextEditingController(text: _profile.name);
  late final _mobile = TextEditingController(text: _profile.mobile);
  late final _email = TextEditingController(text: _profile.email);

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  bool _saving = false;
  String? _serverError;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final profileProvider = context.read<ProfileProvider>();
    if (profileProvider.remote) {
      setState(() {
        _saving = true;
        _serverError = null;
      });
      final err = await profileProvider.updateName(_name.text);
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _saving = false;
          _serverError = err;
        });
        return;
      }
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Profile updated')));
      return;
    }
    final error = context.read<ProfileProvider>().update(
      name: _name.text,
      mobile: _mobile.text,
      email: _email.text,
    );
    if (error != null) return;
    context.read<NotificationProvider>().raise(
      AppNotification(
        id: 'n_profile_${DateTime.now().millisecondsSinceEpoch}',
        category: NotificationCategory.updates,
        kind: NotificationKind.accountUpdate,
        title: 'Account Update',
        message: 'Your profile information has been updated successfully.',
        age: Duration.zero,
        createdAt: DateTime.now(),
      ),
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Profile updated')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.lg,
            16,
            AppSizes.lg,
            AppSizes.lg,
          ),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Profile',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _remote
                      ? 'Changing your email or mobile number needs a code.'
                      : 'Demo profile — saved on this device only.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                AuthTextField(
                  controller: _name,
                  hint: 'Full Name',
                  icon: Icons.person_outline_rounded,
                  validator: AuthProvider.validateName,
                  action: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                if (_remote) ...[
                  _readOnly(Icons.phone_iphone_rounded, _profile.displayMobile),
                  _linkAction(
                    'Change mobile number',
                    () =>
                        AccountSecurityDialogs.changeContact(context, 'mobile'),
                  ),
                  const SizedBox(height: 4),
                  _readOnly(Icons.mail_outline_rounded, _profile.email),
                  _linkAction(
                    'Change email',
                    () =>
                        AccountSecurityDialogs.changeContact(context, 'email'),
                  ),
                  _linkAction(
                    'Change profile photo',
                    () => AccountSecurityDialogs.pickPhoto(context),
                  ),
                  _linkAction(
                    'Change password',
                    () => AccountSecurityDialogs.changePassword(context),
                  ),
                  _linkAction(
                    'Delete account',
                    () => AccountSecurityDialogs.deleteAccount(context),
                    danger: true,
                  ),
                ] else ...[
                  MobileNumberField(
                    controller: _mobile,
                    icon: Icons.phone_iphone_rounded,
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    controller: _email,
                    hint: 'Email Address',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthProvider.validateEmail,
                  ),
                ],
                if (_serverError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _serverError!,
                    style: const TextStyle(
                      color: AppColors.discountRed,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Save Changes',
                  onPressed: _save,
                  loading: _saving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
