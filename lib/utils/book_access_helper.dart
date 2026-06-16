import 'package:flutter/material.dart';

import '../models/book.dart';
import '../screens/books/chapter_list_screen.dart';
import '../screens/books/reading_screen.dart';
import '../services/book_service.dart';

class BookAccessHelper {
  static Future<void> openBook(BuildContext context, Book book) async {
    try {
      final service = BookService.instance;
      final hasAccess = await service.hasBookAccess(book);
      if (!hasAccess) {
        final shouldBuy = await _showBuyDialog(context, book);
        if (shouldBuy != true) return;
        await service.buyBook(book);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã mua "${book.title}" thành công.')),
        );
      }

      final chapters = await service.getChapters(book.id);
      if (!context.mounted) return;
      if (chapters.isEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReadingScreen(book: book)),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChapterListScreen(book: book)),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(BookService.instance.friendlyFirestoreError(e))),
      );
    }
  }

  static Future<bool?> _showBuyDialog(BuildContext context, Book book) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sách Premium'),
        content: Text('Bạn cần mua "${book.title}" với giá ${book.price} Xu để đọc.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mua ngay'),
          ),
        ],
      ),
    );
  }
}
