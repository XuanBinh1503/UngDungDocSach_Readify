import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../models/book_chapter.dart';
import '../../services/book_service.dart';
import 'reading_screen.dart';

class ChapterListScreen extends StatelessWidget {
  final Book book;

  const ChapterListScreen({super.key, required this.book});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book.title)),
      body: StreamBuilder<List<BookChapter>>(
        stream: BookService.instance.watchChapters(book.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final chapters = snapshot.data ?? [];
          if (chapters.isEmpty) {
            return Center(
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReadingScreen(book: book)),
                ),
                icon: const Icon(Icons.chrome_reader_mode_outlined),
                label: const Text('Đọc nội dung sách'),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chapters.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${chapter.orderIndex}')),
                  title: Text(chapter.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(chapter.preview, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ReadingScreen(book: book, chapter: chapter)),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
