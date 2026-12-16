import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_constants.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';
import 'package:viet_du_ky/utils/app_routes.dart';
import 'package:viet_du_ky/widgets/common/admin_bottom_nav.dart';
import 'package:viet_du_ky/widgets/common/app_network_image.dart';

class TourManagementView extends StatefulWidget {
  const TourManagementView({super.key});

  @override
  State<TourManagementView> createState() => _TourManagementViewState();
}

class _TourManagementViewState extends State<TourManagementView> {
  final TextEditingController _searchController = TextEditingController();

  static const List<Map<String, String>> _regionFilters = [
    {'code': 'ALL', 'label': 'Tất cả'},
    {'code': 'UNESCO', 'label': 'Di sản UNESCO'},
    {'code': 'BAC', 'label': 'Miền Bắc'},
    {'code': 'TRUNG', 'label': 'Miền Trung'},
    {'code': 'NAM', 'label': 'Miền Nam'},
  ];

  @override
  void initState() {
    super.initState();
    AdminController.instance.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdminController.instance.loadManagedTours();
    });
  }

  @override
  void dispose() {
    AdminController.instance.removeListener(_onChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _showEditTourBottomSheet(
    AdminController adminCtrl,
    DestinationModel tour,
  ) async {
    List<TicketModel> tickets = const [];
    var booked = (adultBooked: 0, childBooked: 0);
    if (tour.destinationId != null) {
      try {
        final results = await Future.wait([
          adminCtrl.loadTicketsForDestination(tour.destinationId!),
          adminCtrl.loadActiveBookedCounts(tour.destinationId!),
        ]);
        tickets = results[0] as List<TicketModel>;
        booked = results[1] as ({int adultBooked, int childBooked});
      } catch (_) {
        tickets = const [];
      }
    }
    if (!mounted) return;

    TicketModel? findTicket(String type) {
      for (final t in tickets) {
        final tType = t.ticketType?.toUpperCase();
        final name = t.ticketName.toLowerCase();
        if (tType == type ||
            (type == 'ADULT' &&
                (name.contains('người lớn') || name.contains('adult'))) ||
            (type == 'CHILD' &&
                (name.contains('trẻ em') || name.contains('child')))) {
          return t;
        }
      }
      return null;
    }

    final adultTicket = findTicket('ADULT');
    final childTicket = findTicket('CHILD');

    final initialAdultTotal =
        (adultTicket?.stockQuantity ?? tour.maxCapacity) + booked.adultBooked;
    final initialChildTotal =
        (childTicket?.stockQuantity ?? 0) + booked.childBooked;

    final nameCtrl = TextEditingController(text: tour.name);
    final priceCtrl = TextEditingController(
      text: (adultTicket?.price ?? tour.basePrice).toStringAsFixed(0),
    );
    final childPriceCtrl = TextEditingController(
      text: (childTicket?.price ?? (tour.basePrice * 0.65).roundToDouble())
          .toStringAsFixed(0),
    );
    final adultStockCtrl = TextEditingController(text: '$initialAdultTotal');
    final childStockCtrl = TextEditingController(text: '$initialChildTotal');
    final imageUrlsCtrl = TextEditingController();
    final guideCtrl = TextEditingController(text: tour.guideName);
    String? errorText;
    var isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final adultTotal = int.tryParse(adultStockCtrl.text.trim()) ?? -1;
          final childTotal = int.tryParse(childStockCtrl.text.trim()) ?? -1;
          final adultRemaining =
              adultTotal >= 0 ? adultTotal - booked.adultBooked : 0;
          final childRemaining =
              childTotal >= 0 ? childTotal - booked.childBooked : 0;

          Widget buildCapacityStepper({
            required String label,
            required TextEditingController controller,
            required int currentTotal,
            required int minBooked,
          }) {
            final canDecrement = currentTotal > minBooked;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: canDecrement
                        ? () {
                            setSheetState(() {
                              controller.text = '${currentTotal - 1}';
                              errorText = null;
                            });
                          }
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() => errorText = null),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        labelText: label,
                        labelStyle: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: () {
                      setSheetState(() {
                        final base = currentTotal < minBooked
                            ? minBooked
                            : currentTotal;
                        controller.text = '${base + 1}';
                        errorText = null;
                      });
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Cập nhật Tour ${tour.tourCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên điểm đến / Hành trình',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá vé Người lớn',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: buildCapacityStepper(
                        label: 'Tổng suất ADULT',
                        controller: adultStockCtrl,
                        currentTotal: adultTotal,
                        minBooked: booked.adultBooked,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'ADULT • Đang đặt: ${booked.adultBooked} • Còn trống: ${adultRemaining < 0 ? 0 : adultRemaining} • Tối thiểu: ${booked.adultBooked}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    color: adultTotal < booked.adultBooked
                        ? AppColors.error
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: childPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá vé Trẻ em',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: buildCapacityStepper(
                        label: 'Tổng suất CHILD',
                        controller: childStockCtrl,
                        currentTotal: childTotal,
                        minBooked: booked.childBooked,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'CHILD • Đang đặt: ${booked.childBooked} • Còn trống: ${childRemaining < 0 ? 0 : childRemaining} • Tối thiểu: ${booked.childBooked}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    color: childTotal < booked.childBooked
                        ? AppColors.error
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Tổng sức chứa: ${(adultTotal < 0 ? 0 : adultTotal) + (childTotal < 0 ? 0 : childTotal)} suất • '
                  'Đang giữ chỗ: ${booked.adultBooked + booked.childBooked} • '
                  'Còn trống: ${(adultRemaining < 0 ? 0 : adultRemaining) + (childRemaining < 0 ? 0 : childRemaining)}',
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: imageUrlsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'URL ảnh (phân tách bằng dấu phẩy)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: guideCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hướng dẫn viên phụ trách',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final adultPrice =
                                double.tryParse(priceCtrl.text.trim());
                            final childPrice =
                                double.tryParse(childPriceCtrl.text.trim());
                            final parsedAdultTotal =
                                int.tryParse(adultStockCtrl.text.trim());
                            final parsedChildTotal =
                                int.tryParse(childStockCtrl.text.trim());

                            if (adultPrice == null || adultPrice <= 0) {
                              setSheetState(
                                () => errorText =
                                    'Giá vé Người lớn phải lớn hơn 0.',
                              );
                              return;
                            }
                            if (childPrice == null || childPrice < 0) {
                              setSheetState(
                                () => errorText = 'Giá vé Trẻ em không hợp lệ.',
                              );
                              return;
                            }
                            if (parsedAdultTotal == null ||
                                parsedAdultTotal < booked.adultBooked) {
                              setSheetState(
                                () => errorText =
                                    'Tổng suất ADULT không thể nhỏ hơn số khách đang đặt (${booked.adultBooked}).',
                              );
                              return;
                            }
                            if (parsedChildTotal == null ||
                                parsedChildTotal < booked.childBooked) {
                              setSheetState(
                                () => errorText =
                                    'Tổng suất CHILD không thể nhỏ hơn số khách đang đặt (${booked.childBooked}).',
                              );
                              return;
                            }

                            setSheetState(() {
                              isSaving = true;
                              errorText = null;
                            });
                            try {
                              final destinationId = tour.destinationId;
                              if (destinationId != null) {
                                await adminCtrl.updateTicketPriceStock(
                                  destinationId: destinationId,
                                  adultPrice: adultPrice,
                                  childPrice: childPrice,
                                  adultStock: parsedAdultTotal,
                                  childStock: parsedChildTotal,
                                  treatInputsAsTotalCapacity: true,
                                );
                                final imageUrls = imageUrlsCtrl.text
                                    .split(',')
                                    .map((value) => value.trim())
                                    .where((value) => value.isNotEmpty)
                                    .toList(growable: false);
                                if (imageUrls.isNotEmpty) {
                                  await adminCtrl.updateDestinationImages(
                                    destinationId: destinationId,
                                    imageUrls: imageUrls,
                                  );
                                }
                              }
                              await adminCtrl.updateTourDetails(
                                tour: tour,
                                newName: nameCtrl.text.trim().isEmpty
                                    ? tour.name
                                    : nameCtrl.text.trim(),
                                newPrice: adultPrice,
                                newMaxCapacity:
                                    parsedAdultTotal + parsedChildTotal,
                                newBookedCount:
                                    booked.adultBooked + booked.childBooked,
                                newGuideName: guideCtrl.text.trim().isEmpty
                                    ? tour.guideName
                                    : guideCtrl.text.trim(),
                              );
                              if (!mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: AppColors.secondary,
                                  content: Text(
                                    'Đã cập nhật thông tin tour "${nameCtrl.text}"!',
                                    style: GoogleFonts.beVietnamPro(fontSize: 12),
                                  ),
                                ),
                              );
                            } catch (error) {
                              if (sheetCtx.mounted) {
                                setSheetState(() {
                                  isSaving = false;
                                  errorText = error
                                      .toString()
                                      .replaceFirst('Bad state: ', '');
                                });
                              }
                            }
                          },
                    child: Text(
                      isSaving ? 'Đang lưu...' : 'Lưu Cấu Hình Tour',
                      style: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminCtrl = AdminController.instance;
    final tours = adminCtrl.allTours;

    final activeCount =
        tours.where((t) => t.status == 'PUBLISHED' && t.isDraft == 0).length;
    final soldOutCount = tours.where((t) => t.isSoldOut).length;
    final draftCount = tours.where((t) => t.isDraft == 1).length;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 64 + 12,
              left: AppConstants.margin,
              right: AppConstants.margin,
              bottom: MediaQuery.of(context).padding.bottom + 104,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryStatusRow(activeCount, soldOutCount, draftCount),
                const SizedBox(height: 14),
                _buildSearchAndRegionBar(adminCtrl),
                const SizedBox(height: 16),
                if (tours.isEmpty)
                  _buildEmptyToursCard()
                else if (adminCtrl.isTableViewMode)
                  _buildCompactTableView(adminCtrl, tours)
                else
                  ...tours.map((t) => _buildTourManagementCard(adminCtrl, t)),
              ],
            ),
          ),
          _buildFixedHeader(context, adminCtrl),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AdminBottomNav(currentIndex: 1),
          ),
        ],
      ),
    );
  }

  Widget _buildFixedHeader(
    BuildContext context,
    AdminController adminCtrl,
  ) {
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
                Expanded(
                  child: Text(
                    'Quản Lý Tour & Di Sản',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: adminCtrl.isTableViewMode
                          ? 'Xem dạng thẻ'
                          : 'Xem dạng bảng',
                      onPressed: () => adminCtrl
                          .toggleTourViewMode(!adminCtrl.isTableViewMode),
                      icon: Icon(
                        adminCtrl.isTableViewMode
                            ? Icons.view_agenda_outlined
                            : Icons.table_rows_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.addDestination,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: Text(
                        'Tạo mới',
                        style: GoogleFonts.beVietnamPro(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStatusRow(int active, int soldOut, int draft) {
    return Row(
      children: [
        _buildStatusPill('Đang mở bán', '$active', AppColors.secondaryContainer,
            AppColors.onSecondaryContainer),
        const SizedBox(width: 8),
        _buildStatusPill('Hết chỗ', '$soldOut', AppColors.errorContainer,
            AppColors.onErrorContainer),
        const SizedBox(width: 8),
        _buildStatusPill('Bản nháp', '$draft', AppColors.tertiaryFixed,
            AppColors.onTertiaryFixed),
      ],
    );
  }

  Widget _buildStatusPill(
    String label,
    String count,
    Color bg,
    Color fg,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              count,
              style: GoogleFonts.beVietnamPro(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.beVietnamPro(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndRegionBar(AdminController adminCtrl) {
    return Column(
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => adminCtrl.setTourSearchQuery(val),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    hintText: 'Tìm theo tên tour, mã VDK-..., tỉnh thành...',
                    hintStyle: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      color: AppColors.outline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _regionFilters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final item = _regionFilters[idx];
              final code = item['code']!;
              final isSelected = adminCtrl.tourRegionFilter == code;
              return GestureDetector(
                onTap: () => adminCtrl.setTourRegionFilter(code),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item['label']!,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTourManagementCard(
    AdminController adminCtrl,
    DestinationModel tour,
  ) {
    final isPublished = tour.status == 'PUBLISHED';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF104C3D).withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppNetworkImage(
                imageUrl: tour.coverImagePath ?? AppConstants.haLongCardUrl,
                width: 82,
                height: 82,
                borderRadius: BorderRadius.circular(16),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tour.tourCode,
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tour.isSoldOut
                                ? AppColors.errorContainer
                                : isPublished
                                    ? AppColors.secondaryContainer
                                    : AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            tour.isSoldOut
                                ? 'Hết suất'
                                : isPublished
                                    ? 'Đang mở bán'
                                    : 'Tạm ẩn',
                            style: GoogleFonts.beVietnamPro(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: tour.isSoldOut
                                  ? AppColors.onErrorContainer
                                  : isPublished
                                      ? AppColors.onSecondaryContainer
                                      : AppColors.outline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tour.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${AppFormatters.formatCurrency(tour.basePrice)} • HDV: ${tour.guideName}',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: tour.occupancyRatio,
                              minHeight: 6,
                              backgroundColor: AppColors.surfaceContainer,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                tour.isSoldOut
                                    ? AppColors.error
                                    : AppColors.secondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${tour.bookedCount}/${tour.maxCapacity} chỗ',
                          style: GoogleFonts.beVietnamPro(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tour.discountProposal != null &&
              tour.discountProposal!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.tertiaryFixed.withOpacity(0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tour.discountProposal!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onTertiaryFixed,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => adminCtrl.approveTourDiscountPrice(tour),
                    child: Text(
                      'Duyệt giá ngay',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () => _showEditTourBottomSheet(adminCtrl, tour),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(
                      'Sửa Tour',
                      style: GoogleFonts.beVietnamPro(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 36,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondaryContainer,
                    foregroundColor: AppColors.onSecondaryContainer,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () => adminCtrl.addMoreTourCapacity(tour, 10),
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: Text(
                    '+10 Suất',
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: isPublished ? 'Ẩn tour' : 'Hiển thị tour',
                onPressed: () => adminCtrl.toggleTourPublishStatus(tour),
                icon: Icon(
                  isPublished
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTableView(
    AdminController adminCtrl,
    List<DestinationModel> tours,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Mã Tour')),
            DataColumn(label: Text('Tên Điểm Đến')),
            DataColumn(label: Text('Giá Niêm Yết')),
            DataColumn(label: Text('Lấp Đầy')),
            DataColumn(label: Text('Trạng Thái')),
          ],
          rows: tours.map((t) {
            return DataRow(
              cells: [
                DataCell(Text(t.tourCode)),
                DataCell(Text(t.name)),
                DataCell(Text(AppFormatters.formatCurrency(t.basePrice))),
                DataCell(Text('${t.bookedCount}/${t.maxCapacity}')),
                DataCell(Text(t.status)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyToursCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.map_outlined,
            size: 38,
            color: AppColors.outline,
          ),
          const SizedBox(height: 8),
          Text(
            'Không tìm thấy tour hoặc di sản nào khớp với bộ lọc.',
            style: GoogleFonts.beVietnamPro(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
