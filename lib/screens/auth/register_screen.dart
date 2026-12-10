import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../services/pincode_lookup_api.dart';
import '../../widgets/auth/auth_widgets.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Register / Create Account (11.png, bottom row, panel 3).
///
/// The backend (`POST add-user`) is the source of truth, so this form collects
/// every field it requires: name, username, gender, date of birth, email,
/// mobile, a full address and a password. Email and mobile are then verified
/// with one OTP each on the next screen.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _genders = ['Male', 'Female', 'Other'];

  final _form = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _username = TextEditingController();
  final _dob = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _pincode = TextEditingController();
  final _village = TextEditingController();
  final _district = TextEditingController();
  final _state = TextEditingController();
  final _country = TextEditingController(text: 'India');
  final _password = TextEditingController();

  String? _gender;
  DateTime? _dobDate;
  bool _agreed = false;
  String? _genderError;
  String? _agreeError;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _lastName,
      _username,
      _dob,
      _email,
      _mobile,
      _address,
      _pincode,
      _village,
      _district,
      _state,
      _country,
      _password,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _lastLookup = '';

  /// Fills village / district / state from the pincode (public India Post API).
  Future<void> _lookupPincode(String value) async {
    final pin = value.trim();
    if (pin.length != 6 || pin == _lastLookup) return;
    _lastLookup = pin;
    final place = await PincodeLookupApi.lookup(pin);
    if (!mounted || place == null || _pincode.text.trim() != pin) return;
    setState(() {
      if (place.locality.isNotEmpty) _village.text = place.locality;
      if (place.district.isNotEmpty) _district.text = place.district;
      if (place.state.isNotEmpty) _state.text = place.state;
    });
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dobDate ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Date of birth',
    );
    if (picked == null) return;
    setState(() {
      _dobDate = picked;
      _dob.text = _iso(picked);
    });
  }

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    setState(() {
      _genderError = _gender == null ? 'Select your gender' : null;
      _agreeError = _agreed
          ? null
          : 'Please accept the Terms & Conditions and Privacy Policy';
    });
    if (!valid || _gender == null || !_agreed) return;
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().startRegistration(
      RegistrationData(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        username: _username.text.trim(),
        gender: _gender!,
        dateOfBirth: _dob.text,
        email: _email.text.trim(),
        mobile: AuthProvider.digits(_mobile.text),
        address: _address.text.trim(),
        pincode: _pincode.text.trim(),
        village: _village.text.trim(),
        district: _district.text.trim(),
        state: _state.text.trim(),
        country: _country.text.trim(),
        password: _password.text,
      ),
    );
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) {
      _password.clear(); // kept only inside AuthProvider until sign-up ends
      Navigator.pushNamed(context, AppRoutes.otpVerification);
    }
  }

  void _toLogin() => AppNav.backToLogin(context);

  Widget _link(String text, String body) => GestureDetector(
    onTap: () => AppDialogs.info(context, title: text, body: body),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        decoration: TextDecoration.underline,
      ),
    ),
  );

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
  );

  String? _required(String? v, String label) =>
      AuthProvider.validateRequired(v, label);

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      showBottomNav: false,
      children: [
        const AuthHeading(
          title: 'Create Your Account',
          subtitle: 'Join Nexstylo and start your fashion journey',
        ),
        Form(
          key: _form,
          child: Column(
            children: [
              _section('Personal details'),
              AuthTextField(
                controller: _firstName,
                hint: 'First Name',
                icon: Icons.person_outline_rounded,
                validator: (v) => _required(v, 'your first name'),
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _lastName,
                hint: 'Last Name',
                icon: Icons.person_outline_rounded,
                validator: (v) => _required(v, 'your last name'),
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _username,
                hint: 'Username (lowercase, 5+ characters)',
                icon: Icons.alternate_email_rounded,
                validator: AuthProvider.validateUsername,
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.newUsername],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickDob,
                child: AbsorbPointer(
                  child: AuthTextField(
                    controller: _dob,
                    hint: 'Date of Birth',
                    icon: Icons.cake_outlined,
                    validator: (v) => _required(v, 'your date of birth'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final g in _genders)
                      ChoiceChip(
                        label: Text(g),
                        selected: _gender == g,
                        selectedColor: AppColors.primaryBlack,
                        labelStyle: TextStyle(
                          color: _gender == g
                              ? AppColors.white
                              : AppColors.primaryText,
                        ),
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          _gender = g;
                          _genderError = null;
                        }),
                      ),
                  ],
                ),
              ),
              if (_genderError != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _genderError!,
                      style: const TextStyle(
                        color: AppColors.discountRed,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              _section('Contact'),
              AuthTextField(
                controller: _email,
                hint: 'Email Address',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: AuthProvider.validateEmail,
                action: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 12),
              MobileNumberField(controller: _mobile),
              _section('Address'),
              AuthTextField(
                controller: _address,
                hint: 'House / Street Address',
                icon: Icons.home_outlined,
                validator: (v) => _required(v, 'your address'),
                action: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _pincode,
                hint: 'Pincode',
                icon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                maxLength: 6,
                validator: AuthProvider.validatePincode,
                action: TextInputAction.next,
                onChanged: _lookupPincode,
              ),
              const SizedBox(height: 4),
              AuthTextField(
                controller: _village,
                hint: 'Village / City',
                icon: Icons.location_city_outlined,
                validator: (v) => _required(v, 'your village or city'),
                action: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _district,
                hint: 'District',
                icon: Icons.map_outlined,
                validator: (v) => _required(v, 'your district'),
                action: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _state,
                hint: 'State',
                icon: Icons.flag_outlined,
                validator: (v) => _required(v, 'your state'),
                action: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                controller: _country,
                hint: 'Country',
                icon: Icons.public_rounded,
                validator: (v) => _required(v, 'your country'),
                action: TextInputAction.next,
              ),
              _section('Password'),
              PasswordField(
                controller: _password,
                hint: 'Create Password',
                onChanged: (_) => setState(() {}),
                validator: (v) => PasswordRules.isValid(v ?? '')
                    ? null
                    : 'Use 8+ characters with a number, capital letter and '
                          'special character',
              ),
            ],
          ),
        ),
        if (_password.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          PasswordRequirementIndicator(password: _password.text),
        ],
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 32,
              child: Checkbox(
                value: _agreed,
                activeColor: AppColors.primaryBlack,
                onChanged: (v) => setState(() {
                  _agreed = v ?? false;
                  if (_agreed) _agreeError = null;
                }),
              ),
            ),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'I agree to the ',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  _link(
                    'Terms & Conditions',
                    'By creating an account you agree to the NEXSTYLO Terms & '
                        'Conditions published at nexstylo.com.',
                  ),
                  const Text(
                    ' and ',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  _link(
                    'Privacy Policy',
                    'Your details are used to create and serve your NEXSTYLO '
                        'account. See nexstylo.com for the full Privacy Policy.',
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_agreeError != null)
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 2),
            child: Text(
              _agreeError!,
              style: const TextStyle(
                color: AppColors.discountRed,
                fontSize: 12,
              ),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error!,
              style: const TextStyle(
                color: AppColors.discountRed,
                fontSize: 12.5,
              ),
            ),
          ),
        const SizedBox(height: 14),
        PrimaryButton(
          label: 'Send OTPs & Continue',
          loading: busy,
          onPressed: _submit,
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            const Text(
              'Already have an account? ',
              style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText),
            ),
            GestureDetector(
              onTap: _toLogin,
              child: const Text(
                'Sign in',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
