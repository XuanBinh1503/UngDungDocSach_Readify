import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../services/book_service.dart';
import '../../utils/book_access_helper.dart';
import '../../widgets/book_cover.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'Tất cả';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm')),
      body: StreamBuilder<List<Book>>(
        stream: BookService.instance.watchBooks(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final books = snapshot.data ?? [];
          final categories = ['Tất cả', ...books.map((b) => b.category).toSet().toList()..sort()];
          final filtered = books.where((book) {
            final q = _query.toLowerCase().trim();
            final matchQuery = q.isEmpty ||
                book.title.toLowerCase().contains(q) ||
                book.author.toLowerCase().contains(q) ||
                book.category.toLowerCase().contains(q);
            final matchCategory = _category == 'Tất cả' || book.category == _category;
            return matchQuery && matchCategory;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Nhập tên sách, tác giả, thể loại...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, index) {
                    final item = categories[index];
                    return ChoiceChip(
                      label: Text(item),
                      selected: _category == item,
                      onSelected: (_) => setState(() => _category = item),
                    );
                  },
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemCount: categories.length,
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('Không tìm thấy sách phù hợp.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _SearchBookTile(book: filtered[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchBookTile extends StatelessWidget {
  final Book book;

  const _SearchBookTile({required this.book});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: BookCover(book: book, width: 58, height: 82, borderRadius: BorderRadius.circular(10)),
        title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${book.author}\n${book.category} • ${book.statusLabel}', maxLines: 2),
        trailing: book.isPremium && book.price > 0 ? Text('${book.price} Xu') : const Text('Free'),
        onTap: () => BookAccessHelper.openBook(context, book),
      ),
    );
  }
}
