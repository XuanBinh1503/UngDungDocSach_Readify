import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../models/book.dart';
import '../models/book_chapter.dart';
import '../models/book_category.dart';

class BookService {
  BookService._();
  static final BookService instance = BookService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _books => _db.collection('books');
  CollectionReference<Map<String, dynamic>> get _categories => _db.collection('categories');

  String get _requiredUid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Bạn cần đăng nhập.');
    return uid;
  }

  DocumentReference<Map<String, dynamic>> _userRef(String uid) => _db.collection('users').doc(uid);


  Stream<List<BookCategory>> watchCategories() {
    return _categories.orderBy('orderIndex').snapshots().map(
          (snapshot) => snapshot.docs.map(BookCategory.fromDoc).toList(),
        );
  }

  Future<List<BookCategory>> getCategories() async {
    final snapshot = await _categories.orderBy('orderIndex').get();
    return snapshot.docs.map(BookCategory.fromDoc).toList();
  }

  Future<void> saveCategory(BookCategory category) async {
    await _categories.doc(category.id).set(category.toMap(isCreate: false), SetOptions(merge: true));
  }

  Future<void> deleteCategory(String categoryId) async {
    await _categories.doc(categoryId).delete();
  }

  Future<void> seedCategories(List<BookCategory> categories) async {
    final batch = _db.batch();
    for (final category in categories) {
      batch.set(_categories.doc(category.id), category.toMap(isCreate: true), SetOptions(merge: true));
    }
    await batch.commit();
  }

  Stream<List<Book>> watchBooks() {
    return _books.orderBy('title').snapshots().map(
          (snapshot) => snapshot.docs.map(Book.fromDoc).toList(),
        );
  }

  Stream<Book?> watchBook(String bookId) {
    return _books.doc(bookId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Book.fromDoc(doc);
    });
  }

  Future<Book?> getBook(String bookId) async {
    final doc = await _books.doc(bookId).get();
    if (!doc.exists) return null;
    return Book.fromDoc(doc);
  }

  Stream<List<BookChapter>> watchChapters(String bookId) {
    return _books
        .doc(bookId)
        .collection('chapters')
        .orderBy('orderIndex')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(BookChapter.fromDoc).toList());
  }

  Future<List<BookChapter>> getChapters(String bookId) async {
    final snapshot = await _books.doc(bookId).collection('chapters').orderBy('orderIndex').get();
    return snapshot.docs.map(BookChapter.fromDoc).toList();
  }

  Stream<Set<String>> watchFollowedBookIds() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(<String>{});
    return _userRef(uid).collection('follows').snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => doc.id).toSet(),
        );
  }

  Future<void> setFollow({required String bookId, required bool follow}) async {
    final uid = _requiredUid;
    final ref = _userRef(uid).collection('follows').doc(bookId);
    if (follow) {
      await ref.set({
        'bookId': bookId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.delete();
    }
  }

  Stream<Set<String>> watchPurchasedBookIds() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(<String>{});
    return _userRef(uid).collection('purchases').snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => doc.id).toSet(),
        );
  }

  Future<bool> hasPurchased(String bookId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    final doc = await _userRef(uid).collection('purchases').doc(bookId).get();
    return doc.exists;
  }

  Future<bool> hasBookAccess(Book book) async {
    if (!book.isPremium || book.price <= 0) return true;
    return hasPurchased(book.id);
  }

  Future<void> buyBook(Book book) async {
    final uid = _requiredUid;
    if (!book.isPremium || book.price <= 0) return;

    final userRef = _userRef(uid);
    final bookRef = _books.doc(book.id);
    final purchaseRef = userRef.collection('purchases').doc(book.id);
    final transRef = userRef.collection('coin_transactions').doc();

    await _db.runTransaction((transaction) async {
      final userSnap = await transaction.get(userRef);
      final bookSnap = await transaction.get(bookRef);
      final purchaseSnap = await transaction.get(purchaseRef);

      if (!userSnap.exists) throw Exception('Không tìm thấy người dùng.');
      if (!bookSnap.exists) throw Exception('Không tìm thấy sách.');
      if (purchaseSnap.exists) return;

      final liveBook = Book.fromDoc(bookSnap);
      if (!liveBook.isPremium || liveBook.price <= 0) return;

      final coins = (userSnap.data()?['coins'] as num?)?.toInt() ?? 0;
      if (coins < liveBook.price) {
        throw Exception('Bạn không đủ xu để mua sách này.');
      }

      transaction.update(userRef, {'coins': coins - liveBook.price});
      transaction.set(purchaseRef, {
        'bookId': liveBook.id,
        'title': liveBook.title,
        'price': liveBook.price,
        'purchasedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(transRef, {
        'type': 'purchase',
        'bookId': liveBook.id,
        'bookTitle': liveBook.title,
        'amount': -liveBook.price,
        'note': 'Mua sách ${liveBook.title}',
        'actorUid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }


  String _readingDocId({required String bookId, String? chapterId}) {
    final safeChapterId = (chapterId == null || chapterId.isEmpty) ? 'full' : chapterId;
    return '${bookId}_$safeChapterId';
  }

  Future<void> saveReadingPosition({
    required Book book,
    BookChapter? chapter,
    double scrollOffset = 0,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _userRef(uid).collection('last_reads').doc(book.id).set({
      'bookId': book.id,
      'bookTitle': book.title,
      'chapterId': chapter?.id ?? 'full',
      'chapterTitle': chapter?.title ?? book.title,
      'scrollOffset': scrollOffset,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<double> getReadingOffset({required String bookId}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return 0;
    final doc = await _userRef(uid).collection('last_reads').doc(bookId).get();
    return (doc.data()?['scrollOffset'] as num?)?.toDouble() ?? 0;
  }

  Stream<Set<String>> watchBookmarkIds() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(<String>{});
    return _userRef(uid).collection('bookmarks').snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => doc.id).toSet(),
        );
  }

  Future<bool> isBookmarked({required String bookId, String? chapterId}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    final doc = await _userRef(uid).collection('bookmarks').doc(_readingDocId(bookId: bookId, chapterId: chapterId)).get();
    return doc.exists;
  }

  Future<void> setBookmark({
    required Book book,
    BookChapter? chapter,
    required bool bookmarked,
    double scrollOffset = 0,
  }) async {
    final uid = _requiredUid;
    final ref = _userRef(uid).collection('bookmarks').doc(_readingDocId(bookId: book.id, chapterId: chapter?.id));
    if (bookmarked) {
      await ref.set({
        'bookId': book.id,
        'bookTitle': book.title,
        'chapterId': chapter?.id ?? 'full',
        'chapterTitle': chapter?.title ?? book.title,
        'scrollOffset': scrollOffset,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await ref.delete();
    }
  }

  Future<void> saveBook(Book book, List<BookChapter> chapters) async {
    final bookRef = _books.doc(book.id);
    final oldChapters = await bookRef.collection('chapters').get();
    final batch = _db.batch();

    batch.set(bookRef, book.toMap(isCreate: oldChapters.docs.isEmpty), SetOptions(merge: true));
    for (final old in oldChapters.docs) {
      batch.delete(old.reference);
    }
    for (final chapter in chapters) {
      batch.set(bookRef.collection('chapters').doc(chapter.id), chapter.toMap());
    }
    await batch.commit();
  }

  Future<void> deleteBook(String bookId) async {
    final bookRef = _books.doc(bookId);
    final chapters = await bookRef.collection('chapters').get();
    final batch = _db.batch();
    for (final chapter in chapters.docs) {
      batch.delete(chapter.reference);
    }
    batch.delete(bookRef);
    await batch.commit();
  }

  String friendlyFirestoreError(Object error) {
    final text = error.toString();
    if (text.contains('permission-denied')) return 'Bạn không có quyền thực hiện thao tác này.';
    if (text.contains('not-found')) return 'Không tìm thấy dữ liệu.';
    if (text.contains('Bạn không đủ xu')) return 'Bạn không đủ xu để mua sách này.';
    return 'Có lỗi xảy ra: $text';
  }
}
