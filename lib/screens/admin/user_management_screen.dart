import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../profile/transaction_history_screen.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _searchController = TextEditingController();
  String _keyword = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _changeRole(AppUser user, String role) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đổi quyền tài khoản'),
        content: Text('Đổi quyền của ${user.email} thành ${role == 'admin' ? 'Admin' : 'User'}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Đổi')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await AuthService.instance.updateUserRole(uid: user.uid, role: role);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã cập nhật quyền.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AuthService.instance.friendlyAuthError(e))));
    }
  }

  Future<void> _adjustCoins(AppUser user) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController(text: 'Admin điều chỉnh xu');
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Điều chỉnh xu: ${user.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số xu',
                hintText: 'Ví dụ: 100 hoặc -50',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'amount': amountController.text,
              'note': noteController.text,
            }),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final amount = int.tryParse(result['amount']?.trim() ?? '');
    if (amount == null || amount == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Số xu không hợp lệ.')));
      return;
    }
    try {
      await AuthService.instance.adjustUserCoins(
        uid: user.uid,
        amount: amount,
        note: result['note'] ?? '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã điều chỉnh xu.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AuthService.instance.friendlyAuthError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý người dùng')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Tìm theo tên hoặc email',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _keyword = value.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: AuthService.instance.watchAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final users = (snapshot.data ?? []).where((user) {
                  if (_keyword.isEmpty) return true;
                  return user.name.toLowerCase().contains(_keyword) || user.email.toLowerCase().contains(_keyword);
                }).toList();
                if (users.isEmpty) return const Center(child: Text('Không tìm thấy người dùng.'));
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF7A9D8C).withOpacity(0.15),
                          child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?'),
                        ),
                        title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.email),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              children: [
                                Chip(label: Text(user.isAdmin ? 'Admin' : 'User'), visualDensity: VisualDensity.compact),
                                Chip(label: Text('${user.coins} Xu'), visualDensity: VisualDensity.compact),
                                Chip(
                                  label: Text(user.emailVerified ? 'Đã xác minh' : 'Chưa xác minh'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'make_admin') _changeRole(user, 'admin');
                            if (value == 'make_user') _changeRole(user, 'user');
                            if (value == 'coins') _adjustCoins(user);
                            if (value == 'transactions') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => TransactionHistoryScreen(targetUser: user)),
                              );
                            }
                          },
                          itemBuilder: (context) => [
                            if (!user.isAdmin) const PopupMenuItem(value: 'make_admin', child: Text('Cấp quyền admin')),
                            if (user.isAdmin) const PopupMenuItem(value: 'make_user', child: Text('Chuyển về user')),
                            const PopupMenuItem(value: 'coins', child: Text('Điều chỉnh xu')),
                            const PopupMenuItem(value: 'transactions', child: Text('Xem giao dịch')),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
