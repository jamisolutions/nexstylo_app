// Local demo pincode data for Delivery Availability (reference 22.png).
// SIMULATED: no courier or postal API is called. Known pincodes resolve to
// a city; other valid pincodes resolve to a state from their first two
// digits (postal circle) and get regional timelines.

enum DeliveryZone { metro, tier2, regional, unserviceable }

class PincodeInfo {
  final String pincode;
  final String city; // '' when only the state is known
  final String state;
  final DeliveryZone zone;

  const PincodeInfo(this.pincode, this.city, this.state, this.zone);

  bool get serviceable => zone != DeliveryZone.unserviceable;

  String get place => city.isEmpty ? state : '$city, $state';

  /// Standard delivery window in days (min, max).
  (int, int) get standardDays => switch (zone) {
    DeliveryZone.metro => (3, 5),
    DeliveryZone.tier2 => (4, 6),
    DeliveryZone.regional => (5, 8),
    DeliveryZone.unserviceable => (0, 0),
  };

  /// Express days and fee in paise, or null when express is unavailable.
  (int, int)? get express => switch (zone) {
    DeliveryZone.metro => (2, 5000),
    DeliveryZone.tier2 => (3, 8000),
    _ => null,
  };
}

const _known = <PincodeInfo>[
  PincodeInfo('560001', 'Bengaluru', 'Karnataka', DeliveryZone.metro),
  PincodeInfo('560034', 'Bengaluru', 'Karnataka', DeliveryZone.metro),
  PincodeInfo('560038', 'Bengaluru', 'Karnataka', DeliveryZone.metro),
  PincodeInfo('560103', 'Bengaluru', 'Karnataka', DeliveryZone.metro),
  PincodeInfo('110001', 'New Delhi', 'Delhi', DeliveryZone.metro),
  PincodeInfo('400001', 'Mumbai', 'Maharashtra', DeliveryZone.metro),
  PincodeInfo('600001', 'Chennai', 'Tamil Nadu', DeliveryZone.metro),
  PincodeInfo('700001', 'Kolkata', 'West Bengal', DeliveryZone.metro),
  PincodeInfo('500001', 'Hyderabad', 'Telangana', DeliveryZone.metro),
  PincodeInfo('411001', 'Pune', 'Maharashtra', DeliveryZone.metro),
  PincodeInfo('380001', 'Ahmedabad', 'Gujarat', DeliveryZone.tier2),
  PincodeInfo('302001', 'Jaipur', 'Rajasthan', DeliveryZone.tier2),
  PincodeInfo('226001', 'Lucknow', 'Uttar Pradesh', DeliveryZone.tier2),
  PincodeInfo('682001', 'Kochi', 'Kerala', DeliveryZone.tier2),
  PincodeInfo('570010', 'Mysuru', 'Karnataka', DeliveryZone.tier2),
  PincodeInfo('641001', 'Coimbatore', 'Tamil Nadu', DeliveryZone.tier2),
  PincodeInfo('160017', 'Chandigarh', 'Chandigarh', DeliveryZone.tier2),
  PincodeInfo('462001', 'Bhopal', 'Madhya Pradesh', DeliveryZone.tier2),
  PincodeInfo('751001', 'Bhubaneswar', 'Odisha', DeliveryZone.tier2),
  PincodeInfo('800001', 'Patna', 'Bihar', DeliveryZone.tier2),
  PincodeInfo('781001', 'Guwahati', 'Assam', DeliveryZone.regional),
  PincodeInfo('737101', 'Gangtok', 'Sikkim', DeliveryZone.regional),
  PincodeInfo(
    '744101',
    'Port Blair',
    'Andaman & Nicobar',
    DeliveryZone.unserviceable,
  ),
  PincodeInfo('194101', 'Leh', 'Ladakh', DeliveryZone.unserviceable),
  PincodeInfo('795001', 'Imphal', 'Manipur', DeliveryZone.unserviceable),
];

/// First two digits → state (Indian postal circles, simplified).
const Map<String, String> _circles = {
  '11': 'Delhi',
  '12': 'Haryana',
  '13': 'Haryana',
  '14': 'Punjab',
  '15': 'Punjab',
  '16': 'Punjab',
  '17': 'Himachal Pradesh',
  '18': 'Jammu & Kashmir',
  '19': 'Jammu & Kashmir',
  '20': 'Uttar Pradesh',
  '21': 'Uttar Pradesh',
  '22': 'Uttar Pradesh',
  '23': 'Uttar Pradesh',
  '24': 'Uttarakhand',
  '25': 'Uttar Pradesh',
  '26': 'Uttarakhand',
  '27': 'Uttar Pradesh',
  '28': 'Uttar Pradesh',
  '30': 'Rajasthan',
  '31': 'Rajasthan',
  '32': 'Rajasthan',
  '33': 'Rajasthan',
  '34': 'Rajasthan',
  '36': 'Gujarat',
  '37': 'Gujarat',
  '38': 'Gujarat',
  '39': 'Gujarat',
  '40': 'Maharashtra',
  '41': 'Maharashtra',
  '42': 'Maharashtra',
  '43': 'Maharashtra',
  '44': 'Maharashtra',
  '45': 'Madhya Pradesh',
  '46': 'Madhya Pradesh',
  '47': 'Madhya Pradesh',
  '48': 'Madhya Pradesh',
  '49': 'Chhattisgarh',
  '50': 'Telangana',
  '51': 'Andhra Pradesh',
  '52': 'Andhra Pradesh',
  '53': 'Andhra Pradesh',
  '56': 'Karnataka',
  '57': 'Karnataka',
  '58': 'Karnataka',
  '59': 'Karnataka',
  '60': 'Tamil Nadu',
  '61': 'Tamil Nadu',
  '62': 'Tamil Nadu',
  '63': 'Tamil Nadu',
  '64': 'Tamil Nadu',
  '67': 'Kerala',
  '68': 'Kerala',
  '69': 'Kerala',
  '70': 'West Bengal',
  '71': 'West Bengal',
  '72': 'West Bengal',
  '73': 'West Bengal',
  '74': 'West Bengal',
  '75': 'Odisha',
  '76': 'Odisha',
  '77': 'Odisha',
  '78': 'Assam',
  '79': 'North East',
  '80': 'Bihar',
  '81': 'Bihar',
  '82': 'Jharkhand',
  '83': 'Jharkhand',
  '84': 'Bihar',
  '85': 'Bihar',
};

/// Resolves a **valid** 6-digit pincode. Returns null when the pincode does
/// not belong to any known postal circle.
PincodeInfo? lookupPincode(String pincode) {
  for (final p in _known) {
    if (p.pincode == pincode) return p;
  }
  final state = _circles[pincode.substring(0, 2)];
  if (state == null) return null;
  return PincodeInfo(
    pincode,
    '',
    state,
    pincode.startsWith('79')
        ? DeliveryZone.unserviceable
        : DeliveryZone.regional,
  );
}

/// Number of demo pincodes with a known city (shown on the coverage card).
int get kKnownPincodeCount => _known.length;
