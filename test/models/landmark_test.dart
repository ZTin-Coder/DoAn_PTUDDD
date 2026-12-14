import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/landmark.dart';

void main() {
  test('parses ASP.NET Core camelCase JSON', () {
    final landmark = Landmark.fromJson({
      'id': 42,
      'name': 'Vịnh Hạ Long',
      'description': 'Di sản thiên nhiên',
      'address': 'Quảng Ninh',
      'latitude': 20.91,
      'longitude': 107.18,
    });

    expect(landmark.id, 42);
    expect(landmark.name, 'Vịnh Hạ Long');
    expect(landmark.latitude, 20.91);
    expect(landmark.longitude, 107.18);
  });

  test('accepts PascalCase API properties', () {
    final landmark = Landmark.fromJson({
      'DestinationID': 7,
      'Name': 'Tràng An',
      'Summary': 'Danh thắng',
      'Address': 'Ninh Bình',
    });

    expect(landmark.id, 7);
    expect(landmark.description, 'Danh thắng');
  });

  test('rejects a response without a name', () {
    expect(
      () => Landmark.fromJson({'id': 1}),
      throwsFormatException,
    );
  });
}
