import 'package:flutter/material.dart';

import '../models/book.dart';

class BookCover extends StatelessWidget {
  final Book book;
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const BookCover({
    super.key,
    required this.book,
    this.width = 90,
    this.height = 130,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius;
    Widget child;
    if (book.coverUrl.isNotEmpty) {
      child = Image.network(
        book.coverUrl,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    } else if (book.coverAsset.isNotEmpty) {
      child = Image.asset(
        book.coverAsset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    } else {
      child = _placeholder(context);
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: width, height: height, child: child),
    );
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.primary.withOpacity(0.18),
      child: Icon(
        Icons.menu_book_rounded,
        color: Theme.of(context).colorScheme.primary,
        size: width * 0.42,
      ),
    );
  }
}
