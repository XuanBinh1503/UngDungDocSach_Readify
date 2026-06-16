import 'package:cloud_firestore/cloud_firestore.dart';

class BookCategory {
  final String id;
  final String name;
  final String description;
  final int orderIndex;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const BookCategory({
    required this.id,
    required this.name,
    this.description = '',
    this.orderIndex = 0,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap({bool isCreate = false}) {
    return {
      'name': name,
      'description': description,
      'orderIndex': orderIndex,
      if (isCreate) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory BookCategory.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return BookCategory(
      id: doc.id,
      name: data['name'] as String? ?? doc.id,
      description: data['description'] as String? ?? '',
      orderIndex: (data['orderIndex'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
