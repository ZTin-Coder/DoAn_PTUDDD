import 'package:flutter_test/flutter_test.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/services/destination_search_filter.dart';
import 'package:viet_du_ky/utils/vietnamese_text.dart';

void main() {
  group('VietnameseText', () {
    test('chuẩn hóa đầy đủ dấu tiếng Việt và chữ đ', () {
      expect(VietnameseText.normalize('Đà Nẵng - Phố cổ Hội An'),
          'da nang - pho co hoi an');
      expect(VietnameseText.normalize('Ẩm thực Huế'), 'am thuc hue');
      expect(VietnameseText.normalize('Săn mây Đà Lạt'), 'san may da lat');
    });

    test('matchesSearch khớp từ khóa không dấu và đảo thứ tự từ', () {
      expect(
        VietnameseText.matchesSearch('Săn mây Đà Lạt • Lâm Đồng', 'da lat san may'),
        isTrue,
      );
      expect(
        VietnameseText.matchesSearch('Cố đô Huế', 'hue'),
        isTrue,
      );
      expect(
        VietnameseText.matchesSearch('Vịnh Hạ Long VDK-HL01', 'vdk-hl01'),
        isTrue,
      );
      expect(
        VietnameseText.matchesSearch('Vịnh Hạ Long', 'phu quoc'),
        isFalse,
      );
    });
  });

  group('DestinationSearchFilter', () {
    const items = [
      DestinationModel(
        destinationId: 1,
        provinceId: 1,
        categoryId: 1,
        name: 'Vịnh Hạ Long',
        summary: 'Di sản vịnh biển',
        description: 'Du thuyền, kayak và làng chài trên vịnh.',
        address: 'Vịnh Hạ Long, Quảng Ninh',
        tourCode: 'VDK-HL01',
        basePrice: 3850000,
        duration: '3 ngày 2 đêm',
        region: 'BAC',
        provinceName: 'Quảng Ninh',
        categoryName: 'Vịnh đảo',
        travelStyles: 'Thiên nhiên hoang sơ',
        highlights: 'Chèo kayak,Du thuyền',
        isUnesco: 1,
        createdAt: '',
        updatedAt: '',
      ),
      DestinationModel(
        destinationId: 16,
        provinceId: 6,
        categoryId: 3,
        name: 'Ẩm thực Huế',
        summary: 'Tinh hoa cung đình',
        description: 'Thưởng thức bún bò, bánh bèo và ẩm thực cung đình.',
        address: 'Huế, Thừa Thiên Huế',
        tourCode: 'VDK-AH16',
        basePrice: 1500000,
        duration: '1 ngày',
        region: 'TRUNG',
        provinceName: 'Thừa Thiên Huế',
        categoryName: 'Ẩm thực phố',
        travelStyles: 'Ẩm thực',
        highlights: 'Ẩm thực',
        isUnesco: 0,
        createdAt: '',
        updatedAt: '',
      ),
      DestinationModel(
        destinationId: 5,
        provinceId: 5,
        categoryId: 4,
        name: 'Pù Luông',
        summary: 'Ruộng bậc thang',
        description: 'Bản làng, ruộng bậc thang và trekking.',
        address: 'Pù Luông, Thanh Hóa',
        tourCode: 'VDK-PL05',
        basePrice: 2600000,
        duration: '3 ngày 2 đêm',
        region: 'BAC',
        provinceName: 'Thanh Hóa',
        categoryName: 'Sinh thái',
        travelStyles: 'Thiên nhiên hoang sơ',
        highlights: 'Trekking',
        isUnesco: 0,
        createdAt: '',
        updatedAt: '',
      ),
    ];

    test('tìm không dấu theo tên, tỉnh hoặc mã tour đều ra đúng', () {
      expect(
        DestinationSearchFilter.filter(items, keyword: 'am thuc hue')
            .map((e) => e.destinationId),
        [16],
      );
      expect(
        DestinationSearchFilter.filter(items, keyword: 'quang ninh')
            .map((e) => e.destinationId),
        [1],
      );
      expect(
        DestinationSearchFilter.filter(items, keyword: 'vdk-pl05')
            .map((e) => e.destinationId),
        [5],
      );
    });

    test('khớp Trong ngày với 1 ngày và ánh xạ đúng phong cách', () {
      expect(
        DestinationSearchFilter.filter(items, duration: 'Trong ngày')
            .map((e) => e.destinationId),
        [16],
      );
      expect(
        DestinationSearchFilter.filter(
          items,
          travelStyles: ['Khám phá ẩm thực'],
        ).map((e) => e.destinationId),
        [16],
      );
      expect(
        DestinationSearchFilter.filter(
          items,
          travelStyles: ['Trekking leo núi'],
        ).map((e) => e.destinationId),
        [5],
      );
    });

    test('trả về danh sách rỗng khi không có tour khớp (không bỏ bộ lọc)', () {
      final result = DestinationSearchFilter.filter(
        items,
        region: 'NAM',
        maxPrice: 10000000,
      );
      expect(result, isEmpty);
    });
  });
}
