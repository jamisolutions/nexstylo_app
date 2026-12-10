import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/utils/validators.dart';
import 'package:provider/provider.dart';
import '../../../models/address_model.dart';
import '../../../providers/checkout_provider.dart';
import '../../../services/pincode_lookup_api.dart';

/// Address labels offered by the form.
const List<String> kAddressTypes = [
  'Home',
  'Office',
  "Parents' House",
  'Other',
];

/// Bottom sheet form to add a new address, or edit [initial] when given.
/// Returns the created / updated [Address] (edits keep the same id).
Future<Address?> showAddressFormSheet(
  BuildContext context, {
  Address? initial,
  bool select = true,
}) {
  return showModalBottomSheet<Address>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AddressForm(initial: initial, select: select),
  );
}

class _AddressForm extends StatefulWidget {
  final Address? initial;
  final bool select;
  const _AddressForm({this.initial, this.select = true});

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final bool _remote = context.read<CheckoutProvider>().remote;
  // Demo mode keeps street + area in one field; the backend stores them
  // separately (`address` and `village`, both required).
  late final _line1 = TextEditingController(
    text: widget.initial == null
        ? null
        : _remote
        ? widget.initial!.line1
        : [
            widget.initial!.line1,
            if (widget.initial!.line2.isNotEmpty) widget.initial!.line2,
          ].join(', '),
  );
  late final _locality = TextEditingController(text: widget.initial?.line2);
  late final _city = TextEditingController(text: widget.initial?.city);
  late final _state = TextEditingController(text: widget.initial?.state);
  late final _pincode = TextEditingController(text: widget.initial?.pincode);
  late String _type = widget.initial?.type ?? 'Home';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _line1.dispose();
    _locality.dispose();
    _city.dispose();
    _state.dispose();
    _pincode.dispose();
    super.dispose();
  }

  bool _saving = false;
  String _lastLookup = '';

  /// Fills city / state (and locality when empty) from the pincode.
  Future<void> _lookupPincode(String value) async {
    final pin = value.trim();
    if (pin.length != 6 || pin == _lastLookup) return;
    _lastLookup = pin;
    final place = await PincodeLookupApi.lookup(pin);
    if (!mounted || place == null || _pincode.text.trim() != pin) return;
    setState(() {
      if (place.district.isNotEmpty) _city.text = place.district;
      if (place.state.isNotEmpty) _state.text = place.state;
      if (_remote && _locality.text.trim().isEmpty) {
        _locality.text = place.locality;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final address = Address(
      id: widget.initial?.id ?? 'addr_${DateTime.now().millisecondsSinceEpoch}',
      isDefault: widget.initial?.isDefault ?? false,
      type: _type,
      name: _name.text.trim(),
      line1: _line1.text.trim(),
      line2: _remote ? _locality.text.trim() : '',
      city: _city.text.trim(),
      state: _state.text.trim(),
      pincode: _pincode.text.trim(),
      phone: _phone.text.trim(),
    );
    if (!_remote) {
      Navigator.pop(context, address);
      return;
    }
    // Saved on the backend; the sheet closes only once the server accepts it.
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<CheckoutProvider>().saveAddress(
      address,
      isNew: widget.initial == null,
      select: widget.select,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    final saved = context.read<CheckoutProvider>().addresses;
    Navigator.pop(
      context,
      saved.firstWhere(
        (a) => a.id == (widget.initial?.id ?? saved.last.id),
        orElse: () => address,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.lg,
            12,
            AppSizes.lg,
            AppSizes.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.initial == null ? 'Add New Address' : 'Edit Address',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                Wrap(
                  runSpacing: 10,
                  children: kAddressTypes.map((t) {
                    final selected = _type == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => setState(() => _type = t),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primaryBlack
                                : AppColors.lightGrey,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            t,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.white
                                  : AppColors.primaryText,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                _field(_name, 'Full Name', validator: Validators.name),
                _field(
                  _phone,
                  'Phone Number',
                  keyboard: TextInputType.phone,
                  validator: Validators.phone,
                ),
                _field(
                  _line1,
                  _remote
                      ? 'House no, Street'
                      : 'Address (House no, Street, Area)',
                  validator: (v) => Validators.required(v, field: 'Address'),
                ),
                if (_remote)
                  _field(
                    _locality,
                    'Area / Locality',
                    validator: (v) =>
                        Validators.required(v, field: 'Area / Locality'),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _city,
                        'City',
                        validator: (v) => Validators.required(v, field: 'City'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _state,
                        'State',
                        validator: (v) =>
                            Validators.required(v, field: 'State'),
                      ),
                    ),
                  ],
                ),
                _field(
                  _pincode,
                  'Pincode',
                  keyboard: TextInputType.number,
                  maxLength: 6,
                  validator: Validators.pincode,
                  onChanged: _lookupPincode,
                ),
                const SizedBox(height: 10),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.discountRed,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving…' : 'Save Address'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboard,
    int? maxLength,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: keyboard,
        maxLength: maxLength,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          floatingLabelBehavior: FloatingLabelBehavior.never,
          hintText: label,
        ),
      ),
    );
  }
}
