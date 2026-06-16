import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../services/book_service.dart';
import '../../utils/book_access_helper.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/empty_state.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Readify')),
      body: StreamBuilder<List<Book>>(
        stream: BookService.instance.watchBooks(),
        builder: (context, bookSnapshot) {
          if (bookSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (bookSnapshot.hasError) {
            return Center(child: Text('Lỗi tải sách: ${bookSnapshot.error}'));
          }
          final books = bookSnapshot.data ?? [];
          if (books.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'Chưa có sách',
              message: 'Admin hãy vào Cá nhân > Quản lý sách để thêm hoặc seed sách mẫu.',
            );
          }

          return StreamBuilder<Set<String>>(
            stream: BookService.instance.watchFollowedBookIds(),
            builder: (context, followSnapshot) {
              final followedIds = followSnapshot.data ?? <String>{};
              final hotBooks = books.where((b) => b.isHot).toList();
              final followedBooks = books.where((b) => followedIds.contains(b.id)).toList();
              final freeBooks = books.where((b) => !b.isPremium || b.price <= 0).toList();

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Section(title: 'Truyện hot', books: hotBooks, followedIds: followedIds),
                  const SizedBox(height: 18),
                  _Section(title: 'Đang theo dõi', books: followedBooks, followedIds: followedIds),
                  const SizedBox(height: 18),
                  _Section(title: 'Sách miễn phí', books: freeBooks, followedIds: followedIds),
                  const SizedBox(height: 18),
                  _Section(title: 'Tất cả sách', books: books, followedIds: followedIds),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Book> books;
  final Set<String> followedIds;

  const _Section({required this.title, required this.books, required this.followedIds});

  @override
  Widget build(BuildContext context) {
    if (books.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text('Chưa có dữ liệu.', style: TextStyle(color: Colors.grey)),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SizedBox(
          height: 245,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _BookCard(
              book: books[index],
              isFollowed: followedIds.contains(books[index].id),
            ),
          ),
        ),
      ],
    );
  }
}

class _BookCard extends StatefulWidget {
  final Book book;
  final bool isFollowed;

  const _BookCard({required this.book, required this.isFollowed});

  @override
  State<_BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<_BookCard> {
  bool _saving = false;

  Future<void> _toggleFollow() async {
    setState(() => _saving = true);
    try {
      await BookService.instance.setFollow(
        bookId: widget.book.id,
        follow: !widget.isFollowed,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => BookAccessHelper.openBook(context, widget.book),
      child: SizedBox(
        width: 150,
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Center(child: BookCover(book: widget.book, width: 120, height: 145)),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.black.withOpacity(0.35),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          onPressed: _saving ? null : _toggleFollow,
                          icon: Icon(
                            widget.isFollowed ? Icons.favorite : Icons.favorite_border,
                            color: widget.isFollowed ? Colors.redAccent : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (widget.book.isPremium && widget.book.price > 0)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text('${widget.book.price} Xu', style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(widget.book.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text(widget.book.statusLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF7A9D8C), fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
