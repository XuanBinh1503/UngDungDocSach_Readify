import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../main.dart';
import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../screens/admin/book_management_screen.dart';
import '../../screens/admin/user_management_screen.dart';
import '../../services/auth_service.dart';
import '../../services/book_service.dart';
import '../../widgets/book_cover.dart';
import '../books/reading_screen.dart';
import 'change_password_screen.dart';
import 'topup_screen.dart';
import 'transaction_history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _toggleTheme(bool value) async {
    themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_theme', value);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: AuthService.instance.watchCurrentUser(),
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        return Scaffold(
          appBar: AppBar(title: const Text('Cá nhân')),
          body: user == null
              ? const Center(child: CircularProgressIndicator())
              : StreamBuilder<List<Book>>(
                  stream: BookService.instance.watchBooks(),
                  builder: (context, bookSnapshot) {
                    final books = bookSnapshot.data ?? [];
                    return StreamBuilder<Set<String>>(
                      stream: BookService.instance.watchPurchasedBookIds(),
                      builder: (context, purchaseSnapshot) {
                        final purchasedIds = purchaseSnapshot.data ?? <String>{};
                        final purchasedBooks = books.where((b) => purchasedIds.contains(b.id)).toList();
                        return ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            _Header(user: user),
                            const SizedBox(height: 16),
                            _WalletCard(coins: user.coins),
                            const SizedBox(height: 18),
                            _PurchasedSection(books: purchasedBooks),
                            const SizedBox(height: 18),
                            _SettingsCard(
                              isAdmin: user.isAdmin,
                              onToggleTheme: _toggleTheme,
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                              icon: const Icon(Icons.logout),
                              label: const Text('Đăng xuất'),
                              onPressed: AuthService.instance.logout,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final AppUser user;

  const _Header({required this.user});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: const Color(0xFF7A9D8C).withOpacity(0.2),
          child: const Icon(Icons.person, size: 38, color: Color(0xFF7A9D8C)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text(user.email, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                children: [
                  Chip(
                    label: Text(user.isAdmin ? 'Admin' : 'User'),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(user.emailVerified ? 'Email đã xác minh' : 'Chưa xác minh'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  final int coins;

  const _WalletCard({required this.coins});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF7A9D8C),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.monetization_on, color: Colors.white, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Số dư hiện tại', style: TextStyle(color: Colors.white70)),
                Text('$coins Xu', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF7A9D8C)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TopupScreen())),
            child: const Text('Nạp'),
          ),
        ],
      ),
    );
  }
}

class _PurchasedSection extends StatelessWidget {
  final List<Book> books;

  const _PurchasedSection({required this.books});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Sách đã mua', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (books.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
            child: const Text('Bạn chưa mua sách nào.', style: TextStyle(color: Colors.grey)),
          )
        else
          SizedBox(
            height: 125,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: books.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final book = books[index];
                return InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReadingScreen(book: book))),
                  child: SizedBox(
                    width: 90,
                    child: Column(
                      children: [
                        BookCover(book: book, width: 70, height: 90, borderRadius: BorderRadius.circular(10)),
                        const SizedBox(height: 4),
                        Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final bool isAdmin;
  final Future<void> Function(bool value) onToggleTheme;

  const _SettingsCard({required this.isAdmin, required this.onToggleTheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, mode, child) {
              return SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined, color: Color(0xFF7A9D8C)),
                title: const Text('Giao diện tối'),
                value: mode == ThemeMode.dark,
                onChanged: onToggleTheme,
              );
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.receipt_long, color: Color(0xFF7A9D8C)),
            title: const Text('Lịch sử giao dịch'),
            subtitle: const Text('Xem nạp xu, mua sách, admin điều chỉnh'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionHistoryScreen())),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.password, color: Color(0xFF7A9D8C)),
            title: const Text('Đổi mật khẩu'),
            subtitle: const Text('Trường hợp cần đổi mật khẩu khi còn đăng nhập'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
          ),
          if (isAdmin) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.library_books, color: Color(0xFF7A9D8C)),
              title: const Text('Quản lý sách'),
              subtitle: const Text('Thêm, sửa, xóa, seed sách mẫu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookManagementScreen())),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.people_alt, color: Color(0xFF7A9D8C)),
              title: const Text('Quản lý người dùng'),
              subtitle: const Text('Đổi quyền, điều chỉnh xu, xem giao dịch'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManagementScreen())),
            ),
          ],
        ],
      ),
    );
  }
}
