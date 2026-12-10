import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/services/pincode_lookup_api.dart';

void main() {
  test('parses a successful India Post reply', () {
    final place = PincodeLookupApi.parse([
      {
        'Message': 'Number of pincode(s) found:2',
        'Status': 'Success',
        'PostOffice': [
          {'Name': 'Connaught Place', 'District': 'Central Delhi', 'State': 'Delhi'},
          {'Name': 'Baroda House', 'District': 'Central Delhi', 'State': 'Delhi'},
        ],
      },
    ], '110001');
    expect(place, isNotNull);
    expect(place!.locality, 'Connaught Place');
    expect(place.localities.length, 2);
    expect(place.district, 'Central Delhi');
    expect(place.state, 'Delhi');
  });

  test('returns null for unknown pincode / bad shapes', () {
    expect(
      PincodeLookupApi.parse([
        {'Status': 'Error', 'PostOffice': null},
      ], '000000'),
      isNull,
    );
    expect(PincodeLookupApi.parse({'a': 1}, '110001'), isNull);
    expect(PincodeLookupApi.parse([], '110001'), isNull);
  });
}
