import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/providers/auth_controller.dart';
import 'package:viet_du_ky/providers/destination_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class AddDestinationView extends StatefulWidget {
  const AddDestinationView({super.key});

  @override
  State<AddDestinationView> createState() => _AddDestinationViewState();
}

class _AddDestinationViewState extends State<AddDestinationView> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _latController =
      TextEditingController(text: '20.9101');
  final TextEditingController _lngController =
      TextEditingController(text: '107.1839');
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _priceController =
      TextEditingController(text: '1850000');
  final TextEditingController _adultCapacityController =
      TextEditingController(text: '20');
  final TextEditingController _childPriceController =
      TextEditingController(text: '1200000');
  final TextEditingController _childCapacityController =
      TextEditingController(text: '10');
  final TextEditingController _managerNameController =
      TextEditingController(text: 'Vũ Khánh An');
  final TextEditingController _managerEmailController =
      TextEditingController(text: 'khanhan.vu@vietduky.vn');
  final TextEditingController _idealMonthsController = TextEditingController();
  final TextEditingController _idealSeasonLabelController =
      TextEditingController(text: '✨ Mùa đẹp nhất');

  final ImagePicker _picker = ImagePicker();

  String _selectedCategory = 'Di sản văn hóa & UNESCO';
  String _selectedProvince = 'Quảng Ninh';
  String _selectedRegion = 'Miền Bắc';
  String _selectedDuration = '3 ngày 2 đêm';
  bool _isPublished = true;
  bool _isSaving = false;

  String _coverImageUrl = AppConstants.haLongHeroUrl;
  final List<String> _galleryUrls = [
    AppConstants.haLongThumb1Url,
    AppConstants.haLongThumb2Url,
  ];

  final Set<String> _selectedBadges = {'Di sản UNESCO', 'Cảnh quan 5 sao'};
  final Set<String> _selectedHighlights = {
    'Chèo Kayak Hang Luồn',
    'Du thuyền 5 Sao',
  };

  static const List<String> _categoryChoices = [
    'Di sản văn hóa & UNESCO',
    'Du lịch sinh thái & Vịnh đảo',
    'Di tích lịch sử & Ẩm thực',
  ];

  static const Map<String, List<String>> _provinceChoicesByRegion = {
    'Miền Bắc': [
      'Hà Nội',
      'Hải Phòng',
      'Quảng Ninh',
      'Bắc Ninh',
      'Cao Bằng',
      'Điện Biên',
      'Lai Châu',
      'Lạng Sơn',
      'Sơn La',
      'Tuyên Quang',
      'Lào Cai',
      'Thái Nguyên',
      'Phú Thọ',
      'Hưng Yên',
      'Ninh Bình',
    ],
    'Miền Trung': [
      'Huế',
      'Đà Nẵng',
      'Thanh Hóa',
      'Nghệ An',
      'Hà Tĩnh',
      'Quảng Trị',
      'Quảng Ngãi',
      'Gia Lai',
      'Khánh Hòa',
      'Lâm Đồng',
      'Đắk Lắk',
    ],
    'Miền Nam': [
      'Hồ Chí Minh',
      'Cần Thơ',
      'Đồng Nai',
      'Tây Ninh',
      'Đồng Tháp',
      'Vĩnh Long',
      'An Giang',
      'Cà Mau',
    ],
  };

  static const List<String> _regionChoices = [
    'Miền Bắc',
    'Miền Trung',
    'Miền Nam',
  ];

  static const List<String> _durationChoices = [
    'Trong ngày',
    '2 ngày 1 đêm',
    '3 ngày 2 đêm',
    '4 ngày 3 đêm',
  ];

  static const List<String> _badgeOptions = [
    'Di sản UNESCO',
    'Cảnh quan 5 sao',
    'Kỳ quan mới',
    'Du lịch xanh bền vững',
  ];

  static const List<String> _highlightOptions = [
    'Chèo Kayak Hang Luồn',
    'Du thuyền 5 Sao',
    'Săn mây bình minh',
    'Thả đèn hoa đăng',
    'Lặn ngắm san hô',
    'Ẩm thực bản địa',
  ];

  @override
  void initState() {
    super.initState();
    final admin = AuthController.instance.currentUser;
    if (admin != null) {
      _managerNameController.text = admin.fullName;
      _managerEmailController.text = admin.email;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DestinationController.instance.loadFormMetadata();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _adultCapacityController.dispose();
    _childPriceController.dispose();
    _childCapacityController.dispose();
    _managerNameController.dispose();
    _managerEmailController.dispose();
    _idealMonthsController.dispose();
    _idealSeasonLabelController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() => _coverImageUrl = file.path);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _coverImageUrl = AppConstants.trangAnCardUrl);
      }
    }
  }

  Future<void> _addGalleryPhoto() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (file != null && mounted) {
        setState(() => _galleryUrls.add(file.path));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _galleryUrls.add(AppConstants.hoiAnCardUrl));
      }
    }
  }

  Future<void> _submitDestination({required bool asDraft}) async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Vui lòng nhập Tên địa danh / Hành trình trước khi lưu.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    final idealMonths = <int>{};
    final monthEntries = _idealMonthsController.text
        .split(RegExp(r'[,;\s]+'))
        .where((entry) => entry.isNotEmpty);
    for (final entry in monthEntries) {
      final month = int.tryParse(entry);
      if (month == null || month < 1 || month > 12) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tháng lý tưởng phải là các số từ 1 đến 12.'),
          ),
        );
        return;
      }
      idealMonths.add(month);
    }

    final adultPrice = double.tryParse(_priceController.text.trim());
    final childPrice = double.tryParse(_childPriceController.text.trim());
    final adultStock = int.tryParse(_adultCapacityController.text.trim());
    final childStock = int.tryParse(_childCapacityController.text.trim());

    if (adultPrice == null || adultPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Giá vé Người lớn phải lớn hơn 0.'),
        ),
      );
      return;
    }
    if (childPrice == null || childPrice < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Giá vé Trẻ em không hợp lệ.'),
        ),
      );
      return;
    }
    if (adultStock == null || adultStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Số suất Người lớn phải lớn hơn 0.'),
        ),
      );
      return;
    }
    if (childStock == null || childStock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Số suất Trẻ em không được âm.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final lat = double.tryParse(_latController.text.trim()) ?? 20.9101;
      final lng = double.tryParse(_lngController.text.trim()) ?? 107.1839;

      final desc = _descController.text.trim().isEmpty
          ? 'Hành trình khám phá di sản ${_nameController.text.trim()} tại $_selectedProvince với dịch vụ hướng dẫn viên chuyên nghiệp và trải nghiệm văn hóa bản địa đặc sắc.'
          : _descController.text.trim();

      await DestinationController.instance.createNewDestination(
        name: _nameController.text,
        categoryLabel: _selectedCategory,
        provinceName: _selectedProvince,
        regionLabel: _selectedRegion,
        latitude: lat,
        longitude: lng,
        description: desc,
        coverImagePath: _coverImageUrl,
        galleryPaths: _galleryUrls,
        selectedBadges: _selectedBadges.toList(),
        duration: _selectedDuration,
        basePrice: adultPrice,
        childPrice: childPrice,
        maxCapacity: adultStock + childStock,
        adultStock: adultStock,
        childStock: childStock,
        experienceTags: _selectedHighlights.toList(),
        managerName: _managerNameController.text.trim(),
        managerEmail: _managerEmailController.text.trim(),
        isPublished: _isPublished,
        isDraft: asDraft,
        thangLyTuong: idealMonths.toList()..sort(),
        nhanMuaDep: _idealSeasonLabelController.text.trim(),
      );

      await AdminController.instance.loadAdminData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
          content: Text(
            asDraft
                ? 'Đã lưu bản nháp "${_nameController.text.trim()}"!'
                : 'Đã xuất bản địa danh "${_nameController.text.trim()}" lên hệ thống!',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 110,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildBasicInfoCard(),
                const SizedBox(height: 16),
                _buildMediaGalleryCard(),
                const SizedBox(height: 16),
                _buildPricingAndCapacityCard(),
                const SizedBox(height: 16),
                _buildBadgesAndHighlightsCard(),
                const SizedBox(height: 16),
                _buildPublishingSettingsCard(),
              ],
            ),
          ),
          _buildFixedHeader(context),
          _buildStickyBottomActionBar(context),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: topPadding + 64,
            padding: EdgeInsets.only(
              top: topPadding,
              left: AppConstants.margin,
              right: AppConstants.margin,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withOpacity(0.88),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Transform.translate(
                      offset: const Offset(-8, 0),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => Navigator.pop(context),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: 24,
                            color: AppColors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'Thêm Địa Danh & Tour',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => _submitDestination(asDraft: true),
                  child: Text(
                    'Lưu nháp',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '1. Thông tin định danh & Vị trí địa lý',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Tên điểm đến / Tour du lịch *',
              hintText: 'VD: Cao Nguyên Đá Đồng Văn - Mã Pí Lèng',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedCategory,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Phân loại di sản'),
            items: _categoryChoices
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(
                      c,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedCategory = val);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(_selectedRegion),
                  initialValue: _selectedProvince,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tỉnh / Thành'),
                  items: _provinceChoicesByRegion[_selectedRegion]!
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(
                            p,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedProvince = val);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedRegion,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vùng miền'),
                  items: _regionChoices
                      .map(
                        (region) => DropdownMenuItem(
                          value: region,
                          child: Text(
                            region,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedRegion = value;
                        _selectedProvince =
                            _provinceChoicesByRegion[value]!.first;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Vĩ độ (Lat)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lngController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Kinh độ (Lng)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _idealMonthsController,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Tháng lý tưởng (1-12)',
              hintText: 'Ví dụ: 4, 5, 6 hoặc 9-11 nhập thành 9, 10, 11',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _idealSeasonLabelController,
            decoration: const InputDecoration(
              labelText: 'Nhãn mùa đẹp',
              hintText: 'Ví dụ: 🌾 Mùa lúa chín',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Mô tả giá trị lịch sử, văn hóa & trải nghiệm',
              hintText: 'Nhập bài giới thiệu chi tiết cho du khách...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaGalleryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '2. Ảnh bìa & Thư viện hình ảnh',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _pickCoverImage,
                icon: const Icon(
                  Icons.photo_library_outlined,
                  size: 16,
                  color: AppColors.secondary,
                ),
                label: Text(
                  'Đổi ảnh bìa',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: AppNetworkImage(
              imageUrl: _coverImageUrl,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 68,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                GestureDetector(
                  onTap: _addGalleryPhoto,
                  child: Container(
                    width: 68,
                    height: 68,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                ...List.generate(_galleryUrls.length, (idx) {
                  return Stack(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        child: AppNetworkImage(
                          imageUrl: _galleryUrls[idx],
                          width: 68,
                          height: 68,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      Positioned(
                        top: 3,
                        right: 11,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _galleryUrls.removeAt(idx)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingAndCapacityCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '3. Biểu phí, Thời lượng & Sức chứa',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedDuration,
            isExpanded: true,
            decoration:
                const InputDecoration(labelText: 'Thời lượng lịch trình'),
            items: _durationChoices
                .map(
                  (d) => DropdownMenuItem(
                    value: d,
                    child: Text(
                      d,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedDuration = val);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Vé Người lớn',
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá vé Người lớn (VNĐ)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _adultCapacityController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Số suất Người lớn',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Vé Trẻ em',
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _childPriceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá vé Trẻ em (VNĐ)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _childCapacityController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Số suất Trẻ em',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (_) {
              final adultCap =
                  int.tryParse(_adultCapacityController.text.trim()) ?? 0;
              final childCap =
                  int.tryParse(_childCapacityController.text.trim()) ?? 0;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Tổng sức chứa: ${adultCap + childCap} suất ($adultCap Người lớn • $childCap Trẻ em)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSecondaryContainer,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesAndHighlightsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '4. Danh hiệu & Điểm nhấn trải nghiệm',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _badgeOptions.map((badge) {
              final selected = _selectedBadges.contains(badge);
              return FilterChip(
                selected: selected,
                selectedColor: AppColors.tertiaryFixed,
                label: Text(
                  badge,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.onTertiaryFixed
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedBadges.add(badge);
                    } else {
                      _selectedBadges.remove(badge);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const Divider(height: 20, color: AppColors.surfaceContainer),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _highlightOptions.map((item) {
              final selected = _selectedHighlights.contains(item);
              return FilterChip(
                selected: selected,
                selectedColor: AppColors.secondaryContainer,
                label: Text(
                  item,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? AppColors.onSecondaryContainer
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedHighlights.add(item);
                    } else {
                      _selectedHighlights.remove(item);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishingSettingsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '5. Nhân sự phụ trách & Trạng thái xuất bản',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _managerNameController,
            decoration: const InputDecoration(
              labelText: 'Quản lý địa bàn phụ trách',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _managerEmailController,
            decoration: const InputDecoration(
              labelText: 'Email điều phối',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mở bán ngay trên ứng dụng Lữ Khách',
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              Switch(
                value: _isPublished,
                activeThumbColor: AppColors.primary,
                onChanged: (val) => setState(() => _isPublished = val),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomActionBar(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: EdgeInsets.only(
              left: AppConstants.margin,
              right: AppConstants.margin,
              top: 12,
              bottom: bottomPadding + 14,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest.withOpacity(0.95),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF104C3D).withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed:
                    _isSaving ? null : () => _submitDestination(asDraft: false),
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.publish_rounded, size: 19),
                label: Text(
                  _isSaving
                      ? 'Đang lưu vào Firebase...'
                      : 'Xuất Bản Địa Danh & Tour Mới',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
