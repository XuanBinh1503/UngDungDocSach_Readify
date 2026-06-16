import 'package:cloud_firestore/cloud_firestore.dart';

class BookChapter {
  final String id;
  final String bookId;
  final int orderIndex;
  final String title;
  final String content;

  const BookChapter({
    required this.id,
    required this.bookId,
    required this.orderIndex,
    required this.title,
    required this.content,
  });

  String get preview {
    final trimmed = content.trim();
    if (trimmed.length <= 80) return trimmed;
    return '${trimmed.substring(0, 80)}...';
  }

  Map<String, dynamic> toMap() {
    return {
      'bookId': bookId,
      'orderIndex': orderIndex,
      'title': title,
      'content': content,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BookChapter.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return BookChapter(
      id: doc.id,
      bookId: data['bookId'] as String? ?? '',
      orderIndex: (data['orderIndex'] as num?)?.toInt() ?? 0,
      title: data['title'] as String? ?? 'Chương',
      content: data['content'] as String? ?? '',
    );
  }
}
