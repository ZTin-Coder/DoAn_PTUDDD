const provinces = [
  { id: 1, name: 'Quảng Ninh', region: 'BAC' },
  { id: 2, name: 'Lạng Sơn', region: 'BAC' },
  { id: 3, name: 'Ninh Bình', region: 'BAC' },
  { id: 4, name: 'Hà Nội', region: 'BAC' },
  { id: 5, name: 'Thanh Hóa', region: 'BAC' },
  { id: 6, name: 'Thừa Thiên Huế', region: 'TRUNG' },
  { id: 7, name: 'Đà Nẵng', region: 'TRUNG' },
  { id: 8, name: 'Quảng Nam', region: 'TRUNG' },
  { id: 9, name: 'Quảng Ngãi', region: 'TRUNG' },
  { id: 10, name: 'Gia Lai', region: 'TRUNG' },
  { id: 11, name: 'Lâm Đồng', region: 'NAM' },
  { id: 12, name: 'Đồng Nai', region: 'NAM' },
];

const categories = [
  { id: 1, name: 'Vịnh đảo' },
  { id: 2, name: 'Núi & Đèo' },
  { id: 3, name: 'Ẩm thực phố' },
  { id: 4, name: 'Sinh thái' },
  { id: 5, name: 'Di sản UNESCO' },
  { id: 6, name: 'Biển & Nghỉ dưỡng' },
  { id: 7, name: 'Văn hóa & Làng nghề' },
];

const photoIds = [
  '1528127269322-539801943592',
  '1588416936097-41850ab3d86d',
  '1557750255-c76072a7aad1',
  '1507525428034-b723cf961d3e',
  '1500530855697-b586d89ba3ee',
  '1507525428034-b723cf961d3e',
  '1470770841072-f978cf4d019e',
  '1499856871958-5b9627545d1a',
  '1510414842594-a61c69b5ae57',
  '1530789253388-582c481c54b0',
  '1470252649378-9c29740c9fa8',
  '1500534314209-a25ddb2bd429',
  '1500534314209-a25ddb2bd429',
  '1499856871958-5b9627545d1a',
  '1470252649378-9c29740c9fa8',
  '1500530855697-b586d89ba3ee',
  '1500534314209-a25ddb2bd429',
  '1499856871958-5b9627545d1a',
  '1510414842594-a61c69b5ae57',
  '1530789253388-582c481c54b0',
];

function imageUrl(id, offset) {
  const photo = photoIds[(id - 1 + offset) % photoIds.length];
  return `https://images.unsplash.com/photo-${photo}?auto=format&fit=crop&w=1200&q=80`;
}

function makeDestination(seed) {
  const images = [0, 1, 2].map(offset => ({
    imageUrl: imageUrl(seed.id, offset),
    sortOrder: offset,
  }));
  const province = provinces.find(item => item.id === seed.provinceId);
  const category = categories.find(item => item.id === seed.categoryId);

  return {
    id: seed.id,
    provinceId: seed.provinceId,
    categoryId: seed.categoryId,
    provinceName: province.name,
    region: province.region,
    categoryName: category.name,
    name: seed.name,
    summary: seed.summary,
    description: seed.description,
    address: seed.address,
    latitude: seed.latitude,
    longitude: seed.longitude,
    isFeatured: seed.id <= 8,
    status: 'PUBLISHED',
    tourCode: seed.tourCode,
    basePrice: seed.basePrice,
    duration: seed.duration,
    maxCapacity: seed.maxCapacity,
    bookedCount: seed.bookedCount,
    isUnesco: seed.isUnesco,
    badges: seed.badges,
    activities: seed.activities,
    travelStyles: seed.travelStyles,
    guideName: 'Quân HDV',
    managerName: 'Vũ Khánh An',
    coverImageUrl: images[0].imageUrl,
    images,
  };
}

const destinationSeeds = [
  { id: 1, provinceId: 1, categoryId: 1, name: 'Vịnh Hạ Long', summary: 'Di sản vịnh biển', description: 'Du thuyền, kayak và làng chài trên vịnh.', address: 'Vịnh Hạ Long, Quảng Ninh', latitude: 20.9101, longitude: 107.1839, tourCode: 'VDK-HL01', basePrice: 3850000, duration: '3 ngày 2 đêm', maxCapacity: 20, bookedCount: 14, isUnesco: true, badges: ['Di sản UNESCO'], activities: ['Chèo kayak', 'Du thuyền'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 2, provinceId: 3, categoryId: 5, name: 'Tràng An Bái Đính', summary: 'Non nước cố đô', description: 'Hang động, cố đô Hoa Lư và quần thể danh thắng.', address: 'Tràng An, Ninh Bình', latitude: 20.2539, longitude: 105.9019, tourCode: 'VDK-TA02', basePrice: 2250000, duration: '2 ngày 1 đêm', maxCapacity: 24, bookedCount: 9, isUnesco: true, badges: ['Di sản UNESCO'], activities: ['Thăm hang động'], travelStyles: ['Văn hóa tâm linh'] },
  { id: 3, provinceId: 4, categoryId: 7, name: 'Phố cổ Hà Nội', summary: 'Hà Nội xưa và nay', description: 'Phố cổ, hồ Hoàn Kiếm và ẩm thực thủ đô.', address: 'Phố Cổ, Hà Nội', latitude: 21.0285, longitude: 105.8542, tourCode: 'VDK-HN03', basePrice: 1800000, duration: '2 ngày 1 đêm', maxCapacity: 30, bookedCount: 11, isUnesco: false, badges: ['Văn hóa'], activities: ['Tản bộ phố cổ'], travelStyles: ['Ẩm thực'] },
  { id: 4, provinceId: 2, categoryId: 2, name: 'Động Tam Thanh', summary: 'Núi đá và hang động', description: 'Khám phá động Tam Thanh và cảnh quan Lạng Sơn.', address: 'Tam Thanh, Lạng Sơn', latitude: 21.8537, longitude: 106.7615, tourCode: 'VDK-LS04', basePrice: 1950000, duration: '2 ngày 1 đêm', maxCapacity: 22, bookedCount: 7, isUnesco: false, badges: ['Sinh thái'], activities: ['Leo núi'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 5, provinceId: 5, categoryId: 4, name: 'Pù Luông', summary: 'Ruộng bậc thang', description: 'Bản làng, ruộng bậc thang và trekking.', address: 'Pù Luông, Thanh Hóa', latitude: 20.4625, longitude: 105.112, tourCode: 'VDK-PL05', basePrice: 2600000, duration: '3 ngày 2 đêm', maxCapacity: 18, bookedCount: 6, isUnesco: false, badges: ['Sinh thái'], activities: ['Trekking'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 6, provinceId: 6, categoryId: 5, name: 'Cố đô Huế', summary: 'Di sản triều Nguyễn', description: 'Đại Nội, chùa Thiên Mụ và ca Huế trên sông Hương.', address: 'Huế, Thừa Thiên Huế', latitude: 16.4637, longitude: 107.5909, tourCode: 'VDK-HU06', basePrice: 2450000, duration: '2 ngày 1 đêm', maxCapacity: 25, bookedCount: 10, isUnesco: true, badges: ['Di sản UNESCO'], activities: ['Tham quan di tích'], travelStyles: ['Văn hóa tâm linh'] },
  { id: 7, provinceId: 7, categoryId: 3, name: 'Phố cổ Hội An', summary: 'Sắc màu miền Trung', description: 'Phố cổ, ẩm thực và đèn lồng bên sông Hoài.', address: 'Hội An, Đà Nẵng', latitude: 15.8801, longitude: 108.338, tourCode: 'VDK-HA07', basePrice: 2900000, duration: '3 ngày 2 đêm', maxCapacity: 18, bookedCount: 8, isUnesco: true, badges: ['Di sản UNESCO'], activities: ['Tản bộ phố cổ'], travelStyles: ['Ẩm thực'] },
  { id: 8, provinceId: 8, categoryId: 7, name: 'Làng gốm Thanh Hà', summary: 'Làng nghề truyền thống', description: 'Trải nghiệm làm gốm và văn hóa làng nghề.', address: 'Thanh Hà, Quảng Nam', latitude: 15.859, longitude: 108.273, tourCode: 'VDK-TH08', basePrice: 1700000, duration: '1 ngày', maxCapacity: 28, bookedCount: 12, isUnesco: false, badges: ['Làng nghề'], activities: ['Làm gốm'], travelStyles: ['Văn hóa'] },
  { id: 9, provinceId: 9, categoryId: 6, name: 'Sa Huỳnh', summary: 'Biển và di sản', description: 'Bãi biển Sa Huỳnh và di tích văn hóa cổ.', address: 'Sa Huỳnh, Quảng Ngãi', latitude: 14.664, longitude: 109.044, tourCode: 'VDK-SH09', basePrice: 2100000, duration: '2 ngày 1 đêm', maxCapacity: 20, bookedCount: 5, isUnesco: false, badges: ['Biển'], activities: ['Tắm biển'], travelStyles: ['Nghỉ dưỡng'] },
  { id: 10, provinceId: 10, categoryId: 4, name: 'Kon Chu Rang', summary: 'Rừng nguyên sinh', description: 'Trekking rừng, thác và văn hóa dân tộc.', address: 'Kon Chu Rang, Gia Lai', latitude: 14.453, longitude: 108.436, tourCode: 'VDK-KC10', basePrice: 2750000, duration: '3 ngày 2 đêm', maxCapacity: 16, bookedCount: 4, isUnesco: false, badges: ['Sinh thái'], activities: ['Trekking'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 11, provinceId: 11, categoryId: 2, name: 'Săn mây Đà Lạt', summary: 'Bình minh cao nguyên', description: 'Đồi chè, rừng thông và săn mây.', address: 'Đà Lạt, Lâm Đồng', latitude: 11.9404, longitude: 108.4583, tourCode: 'VDK-DL11', basePrice: 3150000, duration: '3 ngày 2 đêm', maxCapacity: 16, bookedCount: 5, isUnesco: false, badges: ['Cao nguyên'], activities: ['Ngắm bình minh'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 12, provinceId: 12, categoryId: 6, name: 'Hồ Trị An', summary: 'Hồ nước miền Đông', description: 'Cắm trại, chèo kayak và ngắm hoàng hôn.', address: 'Hồ Trị An, Đồng Nai', latitude: 11.065, longitude: 107.1, tourCode: 'VDK-TA12', basePrice: 2050000, duration: '2 ngày 1 đêm', maxCapacity: 26, bookedCount: 9, isUnesco: false, badges: ['Sinh thái'], activities: ['Kayak'], travelStyles: ['Nghỉ dưỡng'] },
  { id: 13, provinceId: 1, categoryId: 6, name: 'Bãi Cháy', summary: 'Biển Quảng Ninh', description: 'Nghỉ dưỡng biển và trải nghiệm ẩm thực.', address: 'Bãi Cháy, Quảng Ninh', latitude: 20.954, longitude: 107.044, tourCode: 'VDK-BC13', basePrice: 2300000, duration: '2 ngày 1 đêm', maxCapacity: 30, bookedCount: 14, isUnesco: false, badges: ['Biển'], activities: ['Tắm biển'], travelStyles: ['Nghỉ dưỡng'] },
  { id: 14, provinceId: 3, categoryId: 4, name: 'Vân Long', summary: 'Đầm nước tự nhiên', description: 'Du ngoạn đầm và quan sát chim trời.', address: 'Vân Long, Ninh Bình', latitude: 20.37, longitude: 105.86, tourCode: 'VDK-VL14', basePrice: 1900000, duration: '1 ngày', maxCapacity: 24, bookedCount: 8, isUnesco: false, badges: ['Sinh thái'], activities: ['Du thuyền'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 15, provinceId: 4, categoryId: 7, name: 'Làng gốm Bát Tràng', summary: 'Làng nghề thủ công', description: 'Tham quan lò gốm và trải nghiệm làm đồ gốm.', address: 'Bát Tràng, Hà Nội', latitude: 21.0, longitude: 105.92, tourCode: 'VDK-BT15', basePrice: 1200000, duration: '1 ngày', maxCapacity: 32, bookedCount: 15, isUnesco: false, badges: ['Làng nghề'], activities: ['Làm gốm'], travelStyles: ['Văn hóa'] },
  { id: 16, provinceId: 6, categoryId: 3, name: 'Ẩm thực Huế', summary: 'Tinh hoa cung đình', description: 'Thưởng thức bún bò, bánh bèo và ẩm thực cung đình.', address: 'Huế, Thừa Thiên Huế', latitude: 16.469, longitude: 107.591, tourCode: 'VDK-AH16', basePrice: 1500000, duration: '1 ngày', maxCapacity: 35, bookedCount: 19, isUnesco: false, badges: ['Ẩm thực'], activities: ['Ẩm thực'], travelStyles: ['Ẩm thực'] },
  { id: 17, provinceId: 7, categoryId: 6, name: 'Bán đảo Sơn Trà', summary: 'Rừng và biển', description: 'Chùa Linh Ứng, rừng Sơn Trà và biển Mỹ Khê.', address: 'Sơn Trà, Đà Nẵng', latitude: 16.12, longitude: 108.28, tourCode: 'VDK-ST17', basePrice: 2200000, duration: '2 ngày 1 đêm', maxCapacity: 22, bookedCount: 10, isUnesco: false, badges: ['Sinh thái'], activities: ['Xe jeep'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 18, provinceId: 8, categoryId: 5, name: 'Mỹ Sơn', summary: 'Thánh địa Chăm', description: 'Khảo cổ thánh địa Mỹ Sơn và văn hóa Chăm.', address: 'Mỹ Sơn, Quảng Nam', latitude: 15.76, longitude: 108.12, tourCode: 'VDK-MS18', basePrice: 2400000, duration: '2 ngày 1 đêm', maxCapacity: 20, bookedCount: 7, isUnesco: true, badges: ['Di sản UNESCO'], activities: ['Tham quan di tích'], travelStyles: ['Văn hóa tâm linh'] },
  { id: 19, provinceId: 11, categoryId: 4, name: 'Thác Pongour', summary: 'Thác và rừng thông', description: 'Ngắm thác, picnic và khám phá cao nguyên.', address: 'Đức Trọng, Lâm Đồng', latitude: 11.677, longitude: 107.9, tourCode: 'VDK-PG19', basePrice: 1850000, duration: '1 ngày', maxCapacity: 28, bookedCount: 13, isUnesco: false, badges: ['Sinh thái'], activities: ['Picnic'], travelStyles: ['Thiên nhiên hoang sơ'] },
  { id: 20, provinceId: 12, categoryId: 7, name: 'Làng bưởi Tân Triều', summary: 'Làng trái cây', description: 'Tham quan vườn bưởi và thưởng thức trái cây.', address: 'Tân Triều, Đồng Nai', latitude: 10.93, longitude: 106.94, tourCode: 'VDK-TT20', basePrice: 950000, duration: '1 ngày', maxCapacity: 40, bookedCount: 21, isUnesco: false, badges: ['Làng nghề'], activities: ['Tham quan vườn'], travelStyles: ['Ẩm thực'] },
];

const destinations = destinationSeeds.map(makeDestination);

let nextTicketLegacyId = 1;
const tickets = destinations.flatMap(destination => [
  {
    id: nextTicketLegacyId++,
    destinationId: destination.id,
    ticketName: 'Vé người lớn',
    ticketType: 'ADULT',
    price: destination.basePrice,
    stockQuantity:
      destination.maxCapacity - destination.bookedCount,
    status: 'AVAILABLE',
  },
  {
    id: nextTicketLegacyId++,
    destinationId: destination.id,
    ticketName: 'Vé trẻ em',
    ticketType: 'CHILD',
    price: Math.round(destination.basePrice * 0.65),
    stockQuantity:
      destination.maxCapacity - destination.bookedCount,
    status: 'AVAILABLE',
  },
]);

const vouchers = [
  { code: 'VIETDUKY20', discountAmount: 200000, description: 'Giảm 200.000đ' },
  { code: 'VDK-GOLD20', discountAmount: 250000, description: 'Giảm 250.000đ' },
  { code: 'MUAVANG20', discountAmount: 200000, description: 'Giảm 200.000đ' },
  { code: 'HALONG50', discountAmount: 150000, description: 'Giảm 150.000đ' },
  { code: 'TRAVEL50', discountAmount: 50000, description: 'Giảm 50.000đ' },
];

module.exports = {
  provinces,
  categories,
  destinations,
  tickets,
  vouchers,
};
