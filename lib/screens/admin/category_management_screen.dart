import 'package:flutter/material.dart';

import '../../models/book_category.dart';
import '../../services/book_service.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() => _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  Future<void> _showForm({BookCategory? category}) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descriptionController = TextEditingController(text: category?.description ?? '');
    final orderController = TextEditingController(text: '${category?.orderIndex ?? 0}');
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Thêm thể loại' : 'Sửa thể loại'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Tên thể loại'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: orderController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Thứ tự hiển thị'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'name': nameController.text,
              'description': descriptionController.text,
              'orderIndex': orderController.text,
            }),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final name = result['name']?.trim() ?? '';
    if (name.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tên thể loại không được trống.')));
      return;
    }
    final id = category?.id ?? name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9à-ỹ]+', unicode: true), '_').replaceAll(RegExp(r'_+'), '_');
    try {
      await BookService.instance.saveCategory(
        BookCategory(
          id: id,
          name: name,
          description: result['description']?.trim() ?? '',
          orderIndex: int.tryParse(result['orderIndex'] ?? '') ?? 0,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu thể loại.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(BookService.instance.friendlyFirestoreError(e))));
    }
  }

  Future<void> _delete(BookCategory category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa thể loại'),
        content: Text('Xóa thể loại "${category.name}"? Sách đã gán thể loại này sẽ không tự đổi thể loại.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await BookService.instance.deleteCategory(category.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa thể loại.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(BookService.instance.friendlyFirestoreError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý thể loại')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF7A9D8C),
        foregroundColor: Colors.white,
        onPressed: () => _showForm(),
        icon: const Icon(Icons.add),
        label: const Text('Thêm'),
      ),
      body: StreamBuilder<List<BookCategory>>(
        stream: BookService.instance.watchCategories(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final categories = snapshot.data ?? [];
          if (categories.isEmpty) {
            return const Center(child: Text('Chưa có thể loại. Seed sách mẫu để tạo danh sách thể loại mặc định.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final category = categories[index];
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${category.orderIndex}')),
                  title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(category.description.isEmpty ? 'Không có mô tả' : category.description),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') _showForm(category: category);
                      if (value == 'delete') _delete(category);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Sửa')),
                      PopupMenuItem(value: 'delete', child: Text('Xóa')),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
