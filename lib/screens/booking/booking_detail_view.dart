import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/booking_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/services/booking_pricing.dart';
import 'package:viet_du_ky/services/booking_schedule.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';
import 'package:viet_du_ky/widgets/common/cancellation_policy_dialog.dart';

class BookingDetailView extends StatefulWidget {
  const BookingDetailView({super.key});

  @override
  State<BookingDetailView> createState() => _BookingDetailViewState();
}

class _BookingDetailViewState extends State<BookingDetailView> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  bool _acceptedPolicy = false;
  late final TapGestureRecognizer _policyTapRecognizer;

  static const List<Map<String, String>> _cabinOptions = [
    {
      'name': BookingPricing.cabinStandard,
      'desc': 'Ban công riêng hướng vịnh • Tiêu chuẩn 5 sao',
      'surcharge': '+0đ',
    },
    {
      'name': BookingPricing.cabinPanorama,
      'desc': 'Tầng thượng toàn cảnh 180° • Tặng rượu vang chào mừng',
      'surcharge': '+300.000đ/đơn',
    },
    {
      'name': BookingPricing.cabinRoyal,
      'desc': 'Bể sục Jacuzzi riêng & quản gia phục vụ 24/7',
      'surcharge': '+650.000đ/đơn',
    },
  ];

  @override
  void initState() {
    super.initState();
    final ctrl = BookingController.instance;
    _nameController.text = ctrl.contactName;
    _phoneController.text = ctrl.contactPhone;
    _emailController.text = ctrl.contactEmail;
    _noteController.text = ctrl.specialRequest;
    _policyTapRecognizer = TapGestureRecognizer()..onTap = _openPolicyDialog;
    ctrl.addListener(_onChanged);
  }

  @override
  void dispose() {
    BookingController.instance.removeListener(_onChanged);
    _policyTapRecognizer.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openPolicyDialog() async {
    final agreed = await CancellationPolicyDialog.show(
      context,
      showAgreeButton: true,
    );
    if (agreed == true && mounted) {
      setState(() => _acceptedPolicy = true);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pickDepartureDate(BookingController ctrl) async {
    final earliest = BookingSchedule.earliestDeparture();
    final current = BookingSchedule.tryParse(ctrl.departureDate);
    final initial = current != null && !current.isBefore(earliest)
        ? current
        : BookingSchedule.defaultDeparture();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: earliest.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.onPrimary,
              surface: AppColors.surfaceContainerLowest,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final days = BookingSchedule.daysFromDuration(
        ctrl.bookingDestination?.duration,
      );
      ctrl.setDepartureDates(
        BookingSchedule.format(picked),
        BookingSchedule.format(BookingSchedule.returnDate(picked, days)),
      );
    }
  }

  void _proceedToCheckout(BookingController ctrl) {
    final parsedDeparture = BookingSchedule.tryParse(ctrl.departureDate);
    if (parsedDeparture == null ||
        !BookingSchedule.isDepartureAfterToday(parsedDeparture)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Ngày khởi hành phải sau ngày hiện tại.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    if (ctrl.totalRemainingSeats < ctrl.adultCount + ctrl.childCount ||
        ctrl.adultCount > ctrl.adultRemainingStock ||
        ctrl.childCount > ctrl.childRemainingStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Số suất còn lại không đủ cho số lượng hành khách đã chọn.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Vui lòng điền đầy đủ Họ tên, Số điện thoại và Email nhận vé điện tử.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    if (!_acceptedPolicy) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            'Vui lòng chấp nhận chính sách Đặt và hủy tour trước khi tiếp tục.',
            style: GoogleFonts.beVietnamPro(fontSize: 12),
          ),
        ),
      );
      return;
    }

    ctrl.updateContactInfo(
      name: _nameController.text,
      phone: _phoneController.text,
      email: _emailController.text,
    );
    ctrl.setSpecialRequest(_noteController.text);
    Navigator.pushNamed(context, AppRoutes.checkout);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = BookingController.instance;
    final dest = ctrl.bookingDestination;
    if (dest == null) {
      return const Scaffold(
        body: Center(
          child: Text('Không có địa danh để đặt vé.'),
        ),
      );
    }

    final estimate = ctrl.getEstimatedPrice();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 112,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTourSummaryCard(dest, ctrl),
                const SizedBox(height: 16),
                _buildScheduleAndPickupCard(ctrl),
                const SizedBox(height: 16),
                _buildPassengerCounterCard(ctrl, estimate),
                const SizedBox(height: 16),
                _buildCabinClassSelector(ctrl),
                const SizedBox(height: 16),
                _buildContactInfoCard(),
                const SizedBox(height: 12),
                _buildPolicyConsentCard(),
              ],
            ),
          ),
          _buildFixedHeader(context),
          _buildStickyBottomContinueBar(
              context, ctrl, estimate.subTotalBeforeTax),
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
                  'Chi Tiết Đặt Chỗ',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Bước 1/2',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSecondaryContainer,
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

  Widget _buildTourSummaryCard(
    DestinationModel dest,
    BookingController ctrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          AppNetworkImage(
            imageUrl: dest.coverImagePath ?? AppConstants.haLongCardUrl,
            width: 82,
            height: 82,
            borderRadius: BorderRadius.circular(16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryFixed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${dest.tourCode} • ${dest.duration}',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onTertiaryFixed,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  dest.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Còn ${dest.remainingSeats} suất trống cho đoàn này',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleAndPickupCard(BookingController ctrl) {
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
            'Lịch khởi hành & Điểm đón',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _pickDepartureDate(ctrl),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ngày khởi hành - Ngày về',
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 11,
                                  color: AppColors.outline,
                                ),
                              ),
                              Text(
                                '${ctrl.departureDate} → ${ctrl.returnDate}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.beVietnamPro(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Đổi ngày',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Điểm đón / Tập trung',
            style: GoogleFonts.beVietnamPro(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          ...ctrl.pickupOptions.map((opt) {
            final isSelected = ctrl.pickupPoint == opt;
            return GestureDetector(
              onTap: () => ctrl.setPickupPoint(opt),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.secondaryContainer.withOpacity(0.45)
                      : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                        isSelected ? AppColors.secondary : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: isSelected ? AppColors.primary : AppColors.outline,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        opt,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPassengerCounterCard(
    BookingController ctrl,
    dynamic estimate,
  ) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Số lượng hành khách',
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ctrl.totalRemainingSeats > 0
                      ? AppColors.secondaryContainer
                      : AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  ctrl.totalRemainingSeats > 0
                      ? 'Còn ${ctrl.totalRemainingSeats} suất'
                      : 'Hết chỗ',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ctrl.totalRemainingSeats > 0
                        ? AppColors.onSecondaryContainer
                        : AppColors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCounterRow(
            title: 'Người lớn (>12 tuổi)',
            subtitle:
                '${AppFormatters.formatCurrency(estimate.adultUnitPrice)} / khách • Còn ${ctrl.adultRemainingStock} suất',
            count: ctrl.adultCount,
            canDecrement: ctrl.adultCount > 1,
            canIncrement: ctrl.canIncrementAdult,
            onDecrement: () => ctrl.updateAdultCount(-1),
            onIncrement: () => ctrl.updateAdultCount(1),
          ),
          const Divider(height: 22, color: AppColors.surfaceContainer),
          _buildCounterRow(
            title: 'Trẻ em (4 - 11 tuổi)',
            subtitle:
                '${AppFormatters.formatCurrency(estimate.childUnitPrice)} / bé • Còn ${ctrl.childRemainingStock} suất',
            count: ctrl.childCount,
            canDecrement: ctrl.childCount > 0,
            canIncrement: ctrl.canIncrementChild,
            onDecrement: () => ctrl.updateChildCount(-1),
            onIncrement: () => ctrl.updateChildCount(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterRow({
    required String title,
    required String subtitle,
    required int count,
    required bool canDecrement,
    required bool canIncrement,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          children: [
            _buildRoundStepButton(
              icon: Icons.remove_rounded,
              onTap: canDecrement ? onDecrement : null,
            ),
            SizedBox(
              width: 36,
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            _buildRoundStepButton(
              icon: Icons.add_rounded,
              onTap: canIncrement ? onIncrement : null,
              isPrimary: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoundStepButton({
    required IconData icon,
    required VoidCallback? onTap,
    bool isPrimary = false,
  }) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color:
                isPrimary ? AppColors.primary : AppColors.surfaceContainerHigh,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: isPrimary ? AppColors.onPrimary : AppColors.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildCabinClassSelector(BookingController ctrl) {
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
            'Hạng Cabin Du Thuyền / Lưu Trú',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          ..._cabinOptions.map((item) {
            final name = item['name']!;
            final isSelected = ctrl.cabinClass == name;
            return GestureDetector(
              onTap: () => ctrl.setCabinClass(name),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withOpacity(0.06)
                      : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 20,
                      color: isSelected ? AppColors.primary : AppColors.outline,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onSurface,
                            ),
                          ),
                          Text(
                            item['desc']!,
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      item['surcharge']!,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildContactInfoCard() {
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
            'Thông tin người đặt & Nhận vé E-Ticket',
            style: GoogleFonts.beVietnamPro(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          _buildInputField(
            controller: _nameController,
            label: 'Họ và tên trưởng đoàn *',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 10),
          _buildInputField(
            controller: _phoneController,
            label: 'Số điện thoại liên hệ *',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 10),
          _buildInputField(
            controller: _emailController,
            label: 'Email nhận mã QR E-Ticket *',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 10),
          _buildInputField(
            controller: _noteController,
            label: 'Yêu cầu đặc biệt (ăn chay, đón sân bay...)',
            icon: Icons.note_alt_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildPolicyConsentCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _acceptedPolicy
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Checkbox(
            value: _acceptedPolicy,
            activeColor: AppColors.primary,
            onChanged: (val) => setState(() => _acceptedPolicy = val ?? false),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: GoogleFonts.beVietnamPro(
                  fontSize: 12,
                  color: AppColors.onSurface,
                  height: 1.4,
                ),
                children: [
                  const TextSpan(text: 'Tôi chấp nhận '),
                  TextSpan(
                    text: 'chính sách Đặt và hủy tour',
                    recognizer: _policyTapRecognizer,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.primary,
                    ),
                  ),
                  const TextSpan(text: ' của ứng dụng.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: GoogleFonts.beVietnamPro(
          fontSize: 13,
          color: AppColors.onSurface,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          icon: Icon(icon, size: 19, color: AppColors.primary),
          labelText: label,
          labelStyle: GoogleFonts.beVietnamPro(
            fontSize: 12,
            color: AppColors.outline,
          ),
        ),
      ),
    );
  }

  Widget _buildStickyBottomContinueBar(
    BuildContext context,
    BookingController ctrl,
    double subTotal,
  ) {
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TẠM TÍNH (${ctrl.adultCount + ctrl.childCount} KHÁCH)',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.outline,
                      ),
                    ),
                    Text(
                      AppFormatters.formatCurrency(subTotal),
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () => _proceedToCheckout(ctrl),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(
                      'Tiếp Tục Thanh Toán',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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
}
