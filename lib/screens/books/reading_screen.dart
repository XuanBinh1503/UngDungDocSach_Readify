import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../models/book_chapter.dart';
import '../../services/book_service.dart';

class ReadingScreen extends StatefulWidget {
  final Book book;
  final BookChapter? chapter;

  const ReadingScreen({super.key, required this.book, this.chapter});

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  final _scrollController = ScrollController();
  double _fontSize = 18;
  bool _bookmarked = false;
  bool _bookmarkLoading = false;

  @override
  void initState() {
    super.initState();
    _loadReaderState();
  }

  Future<void> _loadReaderState() async {
    final service = BookService.instance;
    final bookmarked = await service.isBookmarked(bookId: widget.book.id, chapterId: widget.chapter?.id);
    final offset = await service.getReadingOffset(bookId: widget.book.id);
    if (!mounted) return;
    setState(() => _bookmarked = bookmarked);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || offset <= 0) return;
      final max = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(offset.clamp(0, max).toDouble());
    });
  }

  Future<void> _toggleBookmark() async {
    setState(() => _bookmarkLoading = true);
    try {
      final newValue = !_bookmarked;
      await BookService.instance.setBookmark(
        book: widget.book,
        chapter: widget.chapter,
        bookmarked: newValue,
        scrollOffset: _scrollController.hasClients ? _scrollController.offset : 0,
      );
      if (!mounted) return;
      setState(() => _bookmarked = newValue);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(newValue ? 'Đã đánh dấu trang.' : 'Đã bỏ đánh dấu trang.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _bookmarkLoading = false);
    }
  }

  Future<void> _savePosition() async {
    await BookService.instance.saveReadingPosition(
      book: widget.book,
      chapter: widget.chapter,
      scrollOffset: _scrollController.hasClients ? _scrollController.offset : 0,
    );
  }

  @override
  void dispose() {
    _savePosition();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.chapter?.title ?? widget.book.title;
    final content = widget.chapter?.content ?? widget.book.content;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: _bookmarked ? 'Bỏ đánh dấu trang' : 'Đánh dấu trang',
            icon: _bookmarkLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: _bookmarkLoading ? null : _toggleBookmark,
          ),
          IconButton(
            tooltip: 'Giảm cỡ chữ',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(14.0, 30.0).toDouble()),
          ),
          IconButton(
            tooltip: 'Tăng cỡ chữ',
            icon: const Icon(Icons.text_increase),
            onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(14.0, 30.0).toDouble()),
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(widget.book.author, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Chip(label: Text(widget.book.statusLabel)),
          const Divider(height: 32),
          Text(
            content.trim().isEmpty ? 'Chương này chưa có nội dung.' : content,
            style: TextStyle(fontSize: _fontSize, height: 1.65),
          ),
        ],
      ),
    );
  }
}
