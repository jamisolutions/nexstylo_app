/// A delivery address. These are fictional mock values only.
class Address {
  final String id;
  final String type; // Home, Office, Other
  final String name;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String pincode;
  final String phone;
  final bool isDefault;

  /// Backend `country` (required by the API; always India in practice).
  final String country;

  const Address({
    required this.id,
    required this.type,
    required this.name,
    required this.line1,
    this.line2 = '',
    required this.city,
    required this.state,
    required this.pincode,
    required this.phone,
    this.isDefault = false,
    this.country = 'India',
  });

  /// From a backend `user.address[]` entry:
  /// `{_id, name, mobile, addresstype, address, pincode, village, district,
  /// state, country}` -> street = line1, village (locality) = line2,
  /// district = city.
  factory Address.fromApi(Map<String, dynamic> j, {bool isDefault = false}) {
    String s(String k) => '${j[k] ?? ''}'.trim();
    return Address(
      id: s('_id'),
      type: s('addresstype').isEmpty ? 'Home' : s('addresstype'),
      name: s('name'),
      line1: s('address'),
      line2: s('village'),
      city: s('district'),
      state: s('state'),
      pincode: s('pincode'),
      phone: s('mobile'),
      isDefault: isDefault,
      country: s('country').isEmpty ? 'India' : s('country'),
    );
  }

  /// Body for `add-new-address` / `update-user-address` (the latter also
  /// needs `addressId`). The backend stores mobile and pincode as numbers.
  Map<String, dynamic> toApi() => {
    'name': name,
    'addresstype': type,
    'mobile': phone
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^91(?=\d{10}$)'), ''),
    'address': line1,
    'village': line2,
    'district': city,
    'state': state,
    'pincode': pincode,
    'country': country,
  };

  /// Multi-line formatted address body (excludes name / phone).
  String get formatted {
    final parts = <String>[
      line1,
      if (line2.isNotEmpty) line2,
      '$city, $state – $pincode',
    ];
    return parts.join('\n');
  }

  String get singleLine {
    final parts = <String>[
      line1,
      if (line2.isNotEmpty) line2,
      city,
      state,
      pincode,
    ];
    return parts.join(', ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'name': name,
    'line1': line1,
    'line2': line2,
    'city': city,
    'state': state,
    'pincode': pincode,
    'phone': phone,
    'isDefault': isDefault,
  };

  factory Address.fromJson(Map<String, dynamic> a) => Address(
    id: a['id'] as String,
    type: a['type'] as String,
    name: a['name'] as String,
    line1: a['line1'] as String,
    line2: a['line2'] as String? ?? '',
    city: a['city'] as String,
    state: a['state'] as String,
    pincode: a['pincode'] as String,
    phone: a['phone'] as String,
    isDefault: a['isDefault'] as bool? ?? false,
  );

  Address copyWith({
    String? type,
    String? name,
    String? line1,
    String? line2,
    String? city,
    String? state,
    String? pincode,
    String? phone,
    bool? isDefault,
    String? country,
  }) {
    return Address(
      id: id,
      type: type ?? this.type,
      name: name ?? this.name,
      line1: line1 ?? this.line1,
      line2: line2 ?? this.line2,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      phone: phone ?? this.phone,
      isDefault: isDefault ?? this.isDefault,
      country: country ?? this.country,
    );
  }
}
