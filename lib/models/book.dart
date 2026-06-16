import 'package:cloud_firestore/cloud_firestore.dart';

class Book {
  final String id;
  final String title;
  final String author;
  final String category;
  final String categoryId;
  final String description;
  final String content;
  final String coverUrl;
  final String coverAsset;
  final String sourceFileUrl;
  final String sourceFileName;
  final String sourceFileType;
  final int sourceFileSize;
  final int chapterCount;
  final List<String> tags;
  final bool isHot;
  final bool isPremium;
  final int price;
  /// draft: đang viết, completed: đã hoàn thành, paused: tạm ngưng
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    this.categoryId = '',
    this.description = 'Chưa có mô tả',
    this.content = 'Nội dung truyện đang trống...',
    this.coverUrl = '',
    this.coverAsset = '',
    this.sourceFileUrl = '',
    this.sourceFileName = '',
    this.sourceFileType = '',
    this.sourceFileSize = 0,
    this.chapterCount = 0,
    this.tags = const [],
    this.isHot = false,
    this.isPremium = false,
    this.price = 0,
    this.status = 'completed',
    this.createdAt,
    this.updatedAt,
  });

  Book copyWith({
    String? id,
    String? title,
    String? author,
    String? category,
    String? categoryId,
    String? description,
    String? content,
    String? coverUrl,
    String? coverAsset,
    String? sourceFileUrl,
    String? sourceFileName,
    String? sourceFileType,
    int? sourceFileSize,
    int? chapterCount,
    List<String>? tags,
    bool? isHot,
    bool? isPremium,
    int? price,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      content: content ?? this.content,
      coverUrl: coverUrl ?? this.coverUrl,
      coverAsset: coverAsset ?? this.coverAsset,
      sourceFileUrl: sourceFileUrl ?? this.sourceFileUrl,
      sourceFileName: sourceFileName ?? this.sourceFileName,
      sourceFileType: sourceFileType ?? this.sourceFileType,
      sourceFileSize: sourceFileSize ?? this.sourceFileSize,
      chapterCount: chapterCount ?? this.chapterCount,
      tags: tags ?? this.tags,
      isHot: isHot ?? this.isHot,
      isPremium: isPremium ?? this.isPremium,
      price: price ?? this.price,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool isCreate = false}) {
    return {
      'title': title,
      'author': author,
      'category': category,
      'categoryId': categoryId,
      'description': description,
      'content': content,
      'coverUrl': coverUrl,
      'coverAsset': coverAsset,
      'sourceFileUrl': sourceFileUrl,
      'sourceFileName': sourceFileName,
      'sourceFileType': sourceFileType,
      'sourceFileSize': sourceFileSize,
      'chapterCount': chapterCount,
      'tags': tags,
      'isHot': isHot,
      'isPremium': isPremium,
      'price': price,
      'status': status,
      if (isCreate) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory Book.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawTags = data['tags'];
    return Book(
      id: doc.id,
      title: data['title'] as String? ?? '',
      author: data['author'] as String? ?? '',
      category: data['category'] as String? ?? 'Khác',
      categoryId: data['categoryId'] as String? ?? '',
      description: data['description'] as String? ?? 'Chưa có mô tả',
      content: data['content'] as String? ?? 'Nội dung truyện đang trống...',
      coverUrl: data['coverUrl'] as String? ?? '',
      coverAsset: data['coverAsset'] as String? ?? '',
      sourceFileUrl: data['sourceFileUrl'] as String? ?? '',
      sourceFileName: data['sourceFileName'] as String? ?? '',
      sourceFileType: data['sourceFileType'] as String? ?? '',
      sourceFileSize: (data['sourceFileSize'] as num?)?.toInt() ?? 0,
      chapterCount: (data['chapterCount'] as num?)?.toInt() ?? 0,
      tags: rawTags is Iterable ? rawTags.map((e) => '$e').where((e) => e.trim().isNotEmpty).toList() : const [],
      isHot: data['isHot'] as bool? ?? false,
      isPremium: data['isPremium'] as bool? ?? false,
      price: (data['price'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'completed',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get statusLabel {
    switch (status) {
      case 'draft':
        return 'Đang viết';
      case 'paused':
        return 'Tạm ngưng';
      case 'completed':
      default:
        return 'Đã hoàn thành';
    }
  }

  String get sourceFileSizeLabel {
    if (sourceFileSize <= 0) return '';
    if (sourceFileSize < 1024) return '$sourceFileSize B';
    if (sourceFileSize < 1024 * 1024) return '${(sourceFileSize / 1024).toStringAsFixed(1)} KB';
    return '${(sourceFileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
