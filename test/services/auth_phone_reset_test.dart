import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/data/repositories/auth_repository.dart';

void main() {
  test('normalizePhone removes formatting characters and whitespace', () {
    expect(AuthRepository.normalizePhone('0988 123 410'), '0988123410');
    expect(AuthRepository.normalizePhone(' (037)-217-6919 '), '0372176919');
    expect(AuthRepository.normalizePhone('+84 988 123 410'), '+84988123410');
  });
}
