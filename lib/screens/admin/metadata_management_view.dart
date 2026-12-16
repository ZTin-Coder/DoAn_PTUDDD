import 'package:flutter/material.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/province_model.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';
import 'package:viet_du_ky/utils/app_colors.dart';

class MetadataManagementView extends StatefulWidget {
  const MetadataManagementView({super.key});

  @override
  State<MetadataManagementView> createState() => _MetadataManagementViewState();
}

class _MetadataManagementViewState extends State<MetadataManagementView> {
  static const List<Map<String, String>> _regionItems = [
    {'code': 'BAC', 'label': 'Miền Bắc (BAC)'},
    {'code': 'TRUNG', 'label': 'Miền Trung (TRUNG)'},
    {'code': 'NAM', 'label': 'Miền Nam (NAM)'},
  ];

  @override
  void initState() {
    super.initState();
    AdminController.instance.loadMetadata();
  }

  String _normalizeRegion(String? raw) {
    final upper = (raw ?? 'BAC').trim().toUpperCase();
    if (upper == 'BAC' || upper == 'TRUNG' || upper == 'NAM') return upper;
    return 'BAC';
  }

  Future<void> _editProvince(ProvinceModel? existing) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    var selectedRegion = _normalizeRegion(existing?.region);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Thêm tỉnh' : 'Sửa tỉnh'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Tên tỉnh *'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedRegion,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Vùng miền'),
                items: _regionItems
                    .map(
                      (item) => DropdownMenuItem(
                        value: item['code'],
                        child: Text(
                          item['label']!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedRegion = value);
                  }
                },
              ),
            ],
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

    if (saved != true || !mounted || nameController.text.trim().isEmpty) return;

    await AdminController.instance.saveProvince(
      ProvinceModel(
        provinceId: existing?.provinceId,
        name: nameController.text.trim(),
        region: selectedRegion,
        status: existing?.status ?? 'ACTIVE',
      ),
      isCreate: existing == null,
    );
  }

  Future<void> _toggleProvince(ProvinceModel province) async {
    final deactivating = province.status.toUpperCase() == 'ACTIVE';
    if (deactivating) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ngưng hoạt động tỉnh thành?'),
          content: Text(
            '${province.name} sẽ chuyển sang INACTIVE (xóa mềm) và không hiển thị khi tạo tour mới.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Chuyển INACTIVE'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    await AdminController.instance.toggleProvinceStatus(province);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deactivating
              ? 'Đã chuyển ${province.name} sang INACTIVE.'
              : 'Đã kích hoạt lại ${province.name}.',
        ),
      ),
    );
  }

  Future<void> _editCategory(CategoryModel? existing) async {
    final nameController = TextEditingController(text: existing?.name ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Thêm danh mục' : 'Sửa danh mục'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: 'Tên danh mục *'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted || nameController.text.trim().isEmpty) return;

    await AdminController.instance.saveCategory(
      CategoryModel(
        categoryId: existing?.categoryId,
        name: nameController.text.trim(),
        status: existing?.status ?? 'ACTIVE',
      ),
      isCreate: existing == null,
    );
  }

  Future<void> _toggleCategory(CategoryModel category) async {
    final deactivating = category.status.toUpperCase() == 'ACTIVE';
    if (deactivating) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Ngưng hoạt động danh mục?'),
          content: Text(
            'Danh mục ${category.name} sẽ chuyển sang INACTIVE (xóa mềm).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Chuyển INACTIVE'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    await AdminController.instance.toggleCategoryStatus(category);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deactivating
              ? 'Đã chuyển danh mục ${category.name} sang INACTIVE.'
              : 'Đã kích hoạt lại danh mục ${category.name}.',
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status.toUpperCase() == 'ACTIVE';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.secondaryContainer
            : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isActive
              ? AppColors.onSecondaryContainer
              : AppColors.onSurfaceVariant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = AdminController.instance;
    return AnimatedBuilder(
      animation: admin,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Tỉnh thành & danh mục')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tỉnh thành',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  onPressed: () => _editProvince(null),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (final province in admin.provinces)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        province.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(province.status),
                  ],
                ),
                subtitle: Text('Vùng: ${province.region}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Sửa',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editProvince(province),
                    ),
                    IconButton(
                      tooltip: province.status.toUpperCase() == 'ACTIVE'
                          ? 'Chuyển INACTIVE'
                          : 'Kích hoạt lại',
                      icon: Icon(
                        province.status.toUpperCase() == 'ACTIVE'
                            ? Icons.visibility_off_outlined
                            : Icons.restore_rounded,
                        color: province.status.toUpperCase() == 'ACTIVE'
                            ? AppColors.error
                            : AppColors.secondary,
                      ),
                      onPressed: () => _toggleProvince(province),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Danh mục',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                IconButton(
                  onPressed: () => _editCategory(null),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (final category in admin.categories)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(category.status),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Sửa',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editCategory(category),
                    ),
                    IconButton(
                      tooltip: category.status.toUpperCase() == 'ACTIVE'
                          ? 'Chuyển INACTIVE'
                          : 'Kích hoạt lại',
                      icon: Icon(
                        category.status.toUpperCase() == 'ACTIVE'
                            ? Icons.visibility_off_outlined
                            : Icons.restore_rounded,
                        color: category.status.toUpperCase() == 'ACTIVE'
                            ? AppColors.error
                            : AppColors.secondary,
                      ),
                      onPressed: () => _toggleCategory(category),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
