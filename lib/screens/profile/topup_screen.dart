import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

class TopupScreen extends StatefulWidget {
  const TopupScreen({super.key});

  @override
  State<TopupScreen> createState() => _TopupScreenState();
}

class _TopupScreenState extends State<TopupScreen> {
  bool _loading = false;

  Future<void> _topup(int amount) async {
    setState(() => _loading = true);
    try {
      await AuthService.instance.addCoins(amount);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nạp thành công $amount Xu.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.instance.friendlyAuthError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildTopupCard(int coins, int price, Color color) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(Icons.monetization_on, color: color),
        ),
        title: Text('$coins Xu', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Text('Giá demo: ${price}k VNĐ'),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: color),
          onPressed: _loading ? null : () => _topup(coins),
          child: const Text('Nạp ngay', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nạp Xu')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF7A9D8C),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Column(
              children: [
                Icon(Icons.account_balance_wallet, color: Colors.white, size: 44),
                SizedBox(height: 8),
                Text('Chọn gói nạp xu mô phỏng', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('Bản đồ án chưa tích hợp cổng thanh toán thật.', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _buildTopupCard(50, 20, Colors.orange),
          _buildTopupCard(100, 39, Colors.blue),
          _buildTopupCard(500, 159, Colors.red),
          _buildTopupCard(1000, 299, Colors.purple),
        ],
      ),
    );
  }
}
