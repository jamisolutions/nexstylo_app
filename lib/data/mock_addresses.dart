import '../models/address_model.dart';

/// Fictional sample delivery addresses (matches the checkout reference).
final List<Address> kMockAddresses = [
  const Address(
    id: 'addr_home',
    type: 'Home',
    name: 'Rohit Sharma',
    line1: '12, MG Road, Indiranagar',
    city: 'Bengaluru',
    state: 'Karnataka',
    pincode: '560038',
    phone: '+91 98765 43210',
    isDefault: true,
  ),
  const Address(
    id: 'addr_office',
    type: 'Office',
    name: 'Rohit Sharma',
    line1: '4th Floor, Prestige Tech Park',
    line2: 'Outer Ring Road, Marathahalli',
    city: 'Bengaluru',
    state: 'Karnataka',
    pincode: '560103',
    phone: '+91 98765 43210',
  ),
  const Address(
    id: 'addr_other',
    type: 'Other',
    name: 'Rohit Sharma',
    line1: '221, 5th Cross, Koramangala',
    city: 'Bengaluru',
    state: 'Karnataka',
    pincode: '560034',
    phone: '+91 98765 43210',
  ),
];
