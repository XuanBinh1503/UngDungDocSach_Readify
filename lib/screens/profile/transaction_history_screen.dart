import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/coin_transaction.dart';
import '../../services/auth_service.dart';

class TransactionHistoryScreen extends StatelessWidget {
  final AppUser? targetUser;

  const TransactionHistoryScreen({super.key, this.targetUser});

  String _formatDate(DateTime? date) {
    if (date == null) return 'Đang cập nhật';
    final local = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final stream = targetUser == null
        ? AuthService.instance.watchCurrentUserTransactions()
        : AuthService.instance.watchUserTransactions(targetUser!.uid);

    return Scaffold(
      appBar: AppBar(title: Text(targetUser == null ? 'Lịch sử giao dịch' : 'Giao dịch của ${targetUser!.name}')),
      body: StreamBuilder<List<CoinTransaction>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final transactions = snapshot.data ?? [];
          if (transactions.isEmpty) {
            return const Center(child: Text('Chưa có giao dịch nào.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: transactions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = transactions[index];
              final positive = item.amount > 0;
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: positive ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                    child: Icon(positive ? Icons.add : Icons.remove, color: positive ? Colors.green : Colors.red),
                  ),
                  title: Text(item.typeLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.bookTitle.isNotEmpty) Text('Sách: ${item.bookTitle}'),
                      if (item.note.isNotEmpty) Text(item.note),
                      Text(_formatDate(item.createdAt), style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                  trailing: Text(
                    '${positive ? '+' : ''}${item.amount} Xu',
                    style: TextStyle(
                      color: positive ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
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
