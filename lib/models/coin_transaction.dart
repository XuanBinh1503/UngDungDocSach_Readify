import 'package:cloud_firestore/cloud_firestore.dart';

class CoinTransaction {
  final String id;
  final String type;
  final int amount;
  final String note;
  final String bookId;
  final String bookTitle;
  final String actorUid;
  final DateTime? createdAt;

  const CoinTransaction({
    required this.id,
    required this.type,
    required this.amount,
    this.note = '',
    this.bookId = '',
    this.bookTitle = '',
    this.actorUid = '',
    this.createdAt,
  });

  factory CoinTransaction.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return CoinTransaction(
      id: doc.id,
      type: data['type'] as String? ?? 'unknown',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      note: data['note'] as String? ?? '',
      bookId: data['bookId'] as String? ?? '',
      bookTitle: data['bookTitle'] as String? ?? '',
      actorUid: data['actorUid'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  String get typeLabel {
    switch (type) {
      case 'topup':
        return 'Nạp xu';
      case 'purchase':
        return 'Mua sách';
      case 'admin_adjust':
        return 'Admin điều chỉnh';
      default:
        return 'Giao dịch';
    }
  }
}
