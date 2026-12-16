import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';
import 'package:viet_du_ky/utils/app_formatters.dart';

class VoucherManagementView extends StatefulWidget {
  const VoucherManagementView({super.key});

  @override
  State<VoucherManagementView> createState() => _VoucherManagementViewState();
}

class _VoucherManagementViewState extends State<VoucherManagementView> {
  @override
  void initState() {
    super.initState();
    AdminController.instance.loadVouchers();
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59);

  Future<void> _showEditor(VoucherModel? existing) async {
    final codeController = TextEditingController(text: existing?.code ?? '');
    final discountController = TextEditingController(
      text: existing?.discountAmount.toString() ?? '',
    );
    final maxDiscountController = TextEditingController(
      text: (existing?.maxDiscountAmount ?? 0).toString(),
    );
    final minOrderController = TextEditingController(
      text: (existing?.minOrderAmount ?? 0).toString(),
    );
    final descriptionController =
        TextEditingController(text: existing?.description ?? '');

    final now = DateTime.now();
    var startDate = existing != null
        ? _startOfDay(existing.validFrom.toDate())
        : _startOfDay(now);
    var endDate = existing != null
        ? _startOfDay(existing.validUntil.toDate())
        : _startOfDay(now.add(const Duration(days: 30)));
    var discountType = existing?.discountType ?? VoucherModel.typeFixed;
    var status = existing?.status ?? 'ACTIVE';
    String? errorText;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isPercent = discountType == VoucherModel.typePercent;
          return AlertDialog(
            title: Text(existing == null ? 'Thêm voucher' : 'Sửa voucher'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: codeController,
                    enabled: existing == null,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Mã voucher *',
                      hintText: 'VD: VIETDUKY20',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: discountType,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: VoucherModel.typeFixed,
                        child: Text('VNĐ (Giảm số tiền cố định)'),
                      ),
                      DropdownMenuItem(
                        value: VoucherModel.typePercent,
                        child: Text('% (Giảm theo phần trăm)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          discountType = value;
                          errorText = null;
                        });
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Đơn vị giảm giá',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: discountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isPercent
                          ? 'Phần trăm giảm (%) *'
                          : 'Số tiền giảm (VNĐ) *',
                      hintText:
                          isPercent ? 'VD: 10 (từ 1 đến 100)' : 'VD: 200000',
                    ),
                  ),
                  if (isPercent) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: maxDiscountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Số tiền giảm tối đa (VNĐ)',
                        hintText: 'VD: 200000 (0 = không giới hạn)',
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: minOrderController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Đơn tối thiểu (VNĐ)',
                      hintText: 'VD: 1000000 (0 = không giới hạn)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descriptionController,
                    decoration:
                        const InputDecoration(labelText: 'Mô tả ưu đãi'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: startDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                startDate = _startOfDay(picked);
                                if (endDate.isBefore(startDate)) {
                                  endDate = startDate;
                                }
                                errorText = null;
                              });
                            }
                          },
                          icon: const Icon(Icons.date_range_rounded, size: 16),
                          label: Text(
                            'Từ: ${_formatDate(startDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: endDate.isBefore(startDate)
                                  ? startDate
                                  : endDate,
                              firstDate: startDate,
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                endDate = _startOfDay(picked);
                                errorText = null;
                              });
                            }
                          },
                          icon: const Icon(
                            Icons.event_available_rounded,
                            size: 16,
                          ),
                          label: Text(
                            'Đến: ${_formatDate(endDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(
                        value: 'ACTIVE',
                        child: Text('ACTIVE (Đang hoạt động)'),
                      ),
                      DropdownMenuItem(
                        value: 'INACTIVE',
                        child: Text('INACTIVE (Không hoạt động)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => status = value);
                      }
                    },
                    decoration: const InputDecoration(labelText: 'Trạng thái'),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorText!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () {
                  final code = codeController.text.trim().toUpperCase();
                  final discount = int.tryParse(discountController.text.trim());
                  final maxDiscount =
                      int.tryParse(maxDiscountController.text.trim()) ?? 0;
                  final minOrder =
                      int.tryParse(minOrderController.text.trim()) ?? 0;
                  if (code.isEmpty || code.contains(' ')) {
                    setDialogState(
                      () => errorText =
                          'Mã voucher không hợp lệ (không chứa khoảng trắng).',
                    );
                    return;
                  }
                  if (isPercent) {
                    if (discount == null || discount < 1 || discount > 100) {
                      setDialogState(
                        () => errorText = 'Phần trăm giảm phải từ 1% đến 100%.',
                      );
                      return;
                    }
                    if (maxDiscount < 0) {
                      setDialogState(
                        () => errorText = 'Số tiền giảm tối đa không được âm.',
                      );
                      return;
                    }
                  } else {
                    if (discount == null || discount <= 0) {
                      setDialogState(
                        () => errorText = 'Số tiền giảm phải lớn hơn 0.',
                      );
                      return;
                    }
                  }
                  if (minOrder < 0) {
                    setDialogState(
                      () => errorText = 'Đơn tối thiểu không được âm.',
                    );
                    return;
                  }
                  if (endDate.isBefore(startDate)) {
                    setDialogState(
                      () => errorText =
                          'Ngày kết thúc phải sau hoặc bằng ngày bắt đầu.',
                    );
                    return;
                  }
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );

    if (saved != true || !mounted) return;
    final code = codeController.text.trim().toUpperCase();
    final discount = int.parse(discountController.text.trim());
    final maxDiscount = discountType == VoucherModel.typePercent
        ? (int.tryParse(maxDiscountController.text.trim()) ?? 0)
        : 0;
    final minOrder = int.tryParse(minOrderController.text.trim()) ?? 0;

    final validUntilDate = _endOfDay(endDate);
    final isExpired = !validUntilDate.isAfter(DateTime.now());
    final voucher = VoucherModel(
      code: code,
      discountAmount: discount,
      discountType: discountType,
      maxDiscountAmount: maxDiscount,
      minOrderAmount: minOrder,
      status: isExpired ? 'INACTIVE' : status,
      description: descriptionController.text.trim(),
      validFrom: Timestamp.fromDate(_startOfDay(startDate)),
      validUntil: Timestamp.fromDate(validUntilDate),
    );

    try {
      final notifiedCount = await AdminController.instance.saveVoucher(
        voucher,
        isCreate: existing == null,
      );
      if (!mounted) return;
      final message = isExpired
          ? 'Voucher $code đã hết hạn nên được đặt về INACTIVE.'
          : notifiedCount > 0
              ? 'Đã lưu voucher $code và gửi thông báo ưu đãi tới $notifiedCount lữ khách!'
              : 'Đã lưu voucher $code.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Không thể lưu voucher: $error'),
        ),
      );
    }
  }

  Future<void> _confirmDelete(VoucherModel voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa voucher?'),
        content: Text('Bạn có chắc muốn xóa vĩnh viễn mã ${voucher.code}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AdminController.instance.deleteVoucher(voucher.code);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa voucher ${voucher.code}.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Không thể xóa voucher: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = AdminController.instance;
    return AnimatedBuilder(
      animation: admin,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Quản lý voucher')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showEditor(null),
          child: const Icon(Icons.add),
        ),
        body: admin.vouchers.isEmpty
            ? const Center(child: Text('Chưa có voucher nào.'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final voucher in admin.vouchers)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        voucher.code,
                                        style: GoogleFonts.beVietnamPro(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: voucher.isUsable()
                                              ? AppColors.secondaryContainer
                                              : AppColors.surfaceContainerHigh,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          voucher.isExpired()
                                              ? 'Hết hạn'
                                              : voucher.isActive
                                                  ? 'Đang hoạt động'
                                                  : 'Không hoạt động',
                                          style: GoogleFonts.beVietnamPro(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: voucher.isUsable()
                                                ? AppColors.onSecondaryContainer
                                                : AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${voucher.formatDiscountLabel(AppFormatters.formatCurrency)} • '
                                    '${voucher.minOrderAmount > 0 ? 'Đơn từ ${AppFormatters.formatCurrency(voucher.minOrderAmount)}' : 'Không giới hạn đơn tối thiểu'}',
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (voucher.description.trim().isNotEmpty)
                                    Text(
                                      voucher.description,
                                      style: GoogleFonts.beVietnamPro(
                                        fontSize: 12,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  Text(
                                    'Hiệu lực: ${_formatDate(voucher.validFrom.toDate())} - ${_formatDate(voucher.validUntil.toDate())}',
                                    style: GoogleFonts.beVietnamPro(
                                      fontSize: 11,
                                      color: AppColors.outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Sửa',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _showEditor(voucher),
                                ),
                                IconButton(
                                  tooltip: 'Xóa',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                  onPressed: () => _confirmDelete(voucher),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
