import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:viet_du_ky/models/voucher_model.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';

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

  Future<void> _showEditor(VoucherModel? existing) async {
    final codeController = TextEditingController(text: existing?.code ?? '');
    final discountController = TextEditingController(
      text: existing?.discountAmount.toString() ?? '',
    );
    final descriptionController =
        TextEditingController(text: existing?.description ?? '');
    var status = existing?.status ?? 'ACTIVE';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Thêm voucher' : 'Sửa voucher'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: codeController,
                  enabled: existing == null,
                  decoration: const InputDecoration(labelText: 'Mã voucher'),
                ),
                TextField(
                  controller: discountController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Giảm giá (VNĐ)'),
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items: const [
                    DropdownMenuItem(
                      value: 'ACTIVE',
                      child: Text('ACTIVE'),
                    ),
                    DropdownMenuItem(
                      value: 'INACTIVE',
                      child: Text('INACTIVE'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => status = value);
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;
    final code = codeController.text.trim().toUpperCase();
    final discount = int.tryParse(discountController.text.trim());
    if (code.isEmpty || discount == null) return;

    final now = DateTime.now();
    final voucher = VoucherModel(
      code: code,
      discountAmount: discount,
      status: status,
      description: descriptionController.text.trim(),
      validFrom: existing?.validFrom ??
          Timestamp.fromDate(now.subtract(const Duration(days: 1))),
      validUntil: existing?.validUntil ??
          Timestamp.fromDate(now.add(const Duration(days: 365))),
    );
    await AdminController.instance.saveVoucher(
      voucher,
      isCreate: existing == null,
    );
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
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final voucher in admin.vouchers)
              Card(
                child: ListTile(
                  title: Text(voucher.code),
                  subtitle: Text(
                    '${voucher.discountAmount}đ • '
                    '${voucher.status}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showEditor(voucher),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
