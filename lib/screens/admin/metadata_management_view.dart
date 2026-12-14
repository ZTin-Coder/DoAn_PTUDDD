import 'package:flutter/material.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/province_model.dart';
import 'package:viet_du_ky/providers/admin_controller.dart';

class MetadataManagementView extends StatefulWidget {
  const MetadataManagementView({super.key});

  @override
  State<MetadataManagementView> createState() => _MetadataManagementViewState();
}

class _MetadataManagementViewState extends State<MetadataManagementView> {
  @override
  void initState() {
    super.initState();
    AdminController.instance.loadMetadata();
  }

  Future<void> _editProvince(ProvinceModel? existing) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final regionController =
        TextEditingController(text: existing?.region ?? 'BAC');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'Thêm tỉnh' : 'Sửa tỉnh'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Tên tỉnh'),
            ),
            TextField(
              controller: regionController,
              decoration:
                  const InputDecoration(labelText: 'Vùng BAC/TRUNG/NAM'),
            ),
          ],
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

    await AdminController.instance.saveProvince(
      ProvinceModel(
        provinceId: existing?.provinceId,
        name: nameController.text.trim(),
        region: regionController.text.trim().toUpperCase(),
        status: existing?.status ?? 'ACTIVE',
      ),
      isCreate: existing == null,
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
          decoration: const InputDecoration(labelText: 'Tên danh mục'),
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
                const Text('Tỉnh thành'),
                IconButton(
                  onPressed: () => _editProvince(null),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (final province in admin.provinces)
              ListTile(
                title: Text(province.name),
                subtitle: Text(province.region),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _editProvince(province),
                ),
              ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Danh mục'),
                IconButton(
                  onPressed: () => _editCategory(null),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            for (final category in admin.categories)
              ListTile(
                title: Text(category.name),
                subtitle: Text(category.status),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _editCategory(category),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
