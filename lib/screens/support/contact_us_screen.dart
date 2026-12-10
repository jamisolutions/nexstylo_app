import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_exception.dart';
import '../../core/routes/app_routes.dart';
import '../../models/support_models.dart';
import '../../providers/profile_provider.dart';
import '../../providers/support_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/demo_note.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/support/support_widgets.dart';

/// Configurable demo contact details. These are placeholders, not verified
/// business contacts — nothing here dials, emails or navigates.
class DemoContactInfo {
  DemoContactInfo._();
  static const phone = '+91 98765 43210';
  static const phoneHours = 'Mon – Sat, 9 AM – 8 PM';
  static const email = 'support@nexstylo.example';
  static const emailNote = 'We reply within 24 hours';
  static const whatsapp = '+91 98765 43210';
  static const store = 'Nexstylo Experience Store';
  static const storeArea = 'Indiranagar, Bengaluru';
}

/// Phase 3 · Screen 7 — Contact Us (11.png, top row, panel 7).
class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  /// Simulated send delay (tests set this to zero).
  static Duration sendDelay = const Duration(milliseconds: 900);

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String _topic = 'orders';
  final _orderId = TextEditingController();
  final List<String> _images = [];
  String? _serverError;

  SupportProvider? get _support =>
      Provider.of<SupportProvider?>(context, listen: false);

  @override
  void initState() {
    super.initState();
    // Real tickets: prefill from the account (name, email).
    if (_support != null) {
      final p = context.read<ProfileProvider>().profile;
      _name.text = p.name;
      _email.text = p.email;
    }
  }

  Future<void> _pickImages() async {
    final files = await ImagePicker().pickMultiImage(limit: 3);
    if (!mounted || files.isEmpty) return;
    setState(() {
      _images
        ..clear()
        ..addAll(files.take(3).map((f) => f.path));
    });
  }

  Future<void> _createTicket(SupportProvider support) async {
    final profile = context.read<ProfileProvider>().profile;
    setState(() {
      _sending = true;
      _serverError = null;
    });
    try {
      final id = await support.create(
        name: _name.text,
        email: _email.text,
        mobile: profile.mobile,
        relatedTo: _topic,
        orderId: _orderId.text,
        description: _message.text,
        imagePaths: List.of(_images),
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _message.clear();
        _orderId.clear();
        _images.clear();
      });
      Navigator.pushNamed(context, AppRoutes.supportThread, arguments: id);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _serverError = e.message;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    _orderId.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return; // prevents repeated submissions
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final support = _support;
    if (support != null) {
      await _createTicket(support);
      return;
    }
    setState(() => _sending = true);
    await Future<void>.delayed(ContactUsScreen.sendDelay);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = true;
      _name.clear();
      _email.clear();
      _message.clear();
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Message saved (demo) — nothing was actually sent'),
        ),
      );
  }

  void _info(String title, List<String> lines, {String? copy}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        ),
        title: Text(title),
        content: Text(
          '${lines.join('\n')}\n\nDemo contact details for the prototype — '
          'no call, message or map is opened.',
          style: const TextStyle(color: AppColors.secondaryText, height: 1.5),
        ),
        actions: [
          if (copy != null)
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: copy));
                Navigator.pop(context);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text('Copied: $copy')));
              },
              child: const Text(
                'Copy',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.border),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.profile,
      children: [
        const ScreenHeading(
          title: 'Contact Us',
          subtitle: "We'd love to hear from you!",
        ),
        const SizedBox(height: 10),
        ContactOptionTile(
          icon: Icons.call_outlined,
          title: 'Call Us',
          lines: const [DemoContactInfo.phone, DemoContactInfo.phoneHours],
          onTap: () => _info('Call Us', const [
            DemoContactInfo.phone,
            DemoContactInfo.phoneHours,
          ], copy: DemoContactInfo.phone),
        ),
        ContactOptionTile(
          icon: Icons.mail_outline_rounded,
          title: 'Email Us',
          lines: const [DemoContactInfo.email, DemoContactInfo.emailNote],
          onTap: () => _info('Email Us', const [
            DemoContactInfo.email,
            DemoContactInfo.emailNote,
          ], copy: DemoContactInfo.email),
        ),
        ContactOptionTile(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Live Chat',
          lines: const ['Chat with our support team', 'Available in app'],
          onTap: () => _support != null
              ? Navigator.pushNamed(context, AppRoutes.supportTickets)
              : showSupportChat(context),
        ),
        ContactOptionTile(
          icon: Icons.chat_rounded,
          iconColor: AppColors.successGreen,
          title: 'WhatsApp',
          lines: const [DemoContactInfo.whatsapp, 'Quick support on WhatsApp'],
          onTap: () => _info('WhatsApp', const [
            DemoContactInfo.whatsapp,
            'Quick support on WhatsApp',
          ]),
        ),
        ContactOptionTile(
          icon: Icons.location_on_rounded,
          title: 'Visit Our Store',
          lines: const [DemoContactInfo.store, DemoContactInfo.storeArea],
          onTap: () => _info('Visit Our Store', const [
            DemoContactInfo.store,
            DemoContactInfo.storeArea,
            'Open daily, 10 AM – 9 PM',
          ]),
        ),
        const Divider(height: 28, color: AppColors.border),
        const Text(
          'Send us a Message',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (_support != null) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final t in kSupportTopics)
                ChoiceChip(
                  label: Text(t.$2),
                  selected: _topic == t.$1,
                  onSelected: (_) => setState(() => _topic = t.$1),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_topic == 'orders') ...[
            TextField(
              controller: _orderId,
              decoration: _field('Order ID (optional)'),
            ),
            const SizedBox(height: 10),
          ],
        ],
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: _field('Name'),
                validator: AuthProvider.validateName,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _field('Email'),
                validator: AuthProvider.validateEmail,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _message,
                maxLines: 4,
                maxLength: 500,
                decoration: _field('Your Message'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Please enter your message'
                    : null,
              ),
            ],
          ),
        ),
        if (_support != null) ...[
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _sending ? null : _pickImages,
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: Text(
                  _images.isEmpty
                      ? 'Attach images (max 3)'
                      : '${_images.length} image(s) attached',
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.supportTickets),
                child: const Text('My tickets'),
              ),
            ],
          ),
          if (_serverError != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _serverError!,
                style: const TextStyle(
                  color: AppColors.discountRed,
                  fontSize: 13,
                ),
              ),
            ),
        ],
        const SizedBox(height: 6),
        PrimaryButton(
          label: _support != null ? 'Create Ticket' : 'Send Message',
          loading: _sending,
          onPressed: _send,
        ),
        const SizedBox(height: 10),
        if (_sent)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.successGreen,
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Thanks! Your message was recorded in this demo.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.successGreen,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_support == null)
          const DemoNote(
            'Demo form — messages are not emailed or sent to anyone.',
          ),
      ],
    );
  }
}
