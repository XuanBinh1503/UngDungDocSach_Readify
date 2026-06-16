import 'package:flutter/material.dart';

import '../../models/book.dart';
import '../../models/book_category.dart';
import '../../models/book_chapter.dart';
import '../../services/book_service.dart';
import '../../services/storage_service.dart';
import '../../utils/chapter_parser.dart';
import '../../widgets/book_cover.dart';

class BookFormScreen extends StatefulWidget {
  final Book? book;

  const BookFormScreen({super.key, this.book});

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final String _bookId;
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _categoryController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _contentController;
  late final TextEditingController _priceController;
  late final TextEditingController _tagsController;

  String _coverUrl = '';
  String _sourceFileUrl = '';
  String _sourceFileName = '';
  String _sourceFileType = '';
  int _sourceFileSize = 0;
  String _categoryId = '';
  bool _isHot = false;
  bool _isPremium = false;
  String _status = 'completed';
  bool _loading = false;
  bool _uploadingCover = false;
  bool _importingFile = false;
  List<BookChapter> _chapters = [];
  List<BookCategory> _categories = [];

  bool get _isEditing => widget.book != null;

  @override
  void initState() {
    super.initState();
    final book = widget.book;
    _bookId = book?.id ?? 'B${DateTime.now().millisecondsSinceEpoch}';
    _titleController = TextEditingController(text: book?.title ?? '');
    _authorController = TextEditingController(text: book?.author ?? '');
    _categoryController = TextEditingController(text: book?.category ?? '');
    _descriptionController = TextEditingController(text: book?.description ?? '');
    _contentController = TextEditingController(text: book?.content ?? '');
    _priceController = TextEditingController(text: '${book?.price ?? 0}');
    _tagsController = TextEditingController(text: (book?.tags ?? const []).join(', '));
    _coverUrl = book?.coverUrl ?? '';
    _sourceFileUrl = book?.sourceFileUrl ?? '';
    _sourceFileName = book?.sourceFileName ?? '';
    _sourceFileType = book?.sourceFileType ?? '';
    _sourceFileSize = book?.sourceFileSize ?? 0;
    _categoryId = book?.categoryId ?? '';
    _isHot = book?.isHot ?? false;
    _isPremium = book?.isPremium ?? false;
    _status = book?.status ?? 'completed';
    _loadCategories();
    if (book != null) {
      _loadChapters(book.id);
    }
  }

  Future<void> _loadCategories() async {
    final categories = await BookService.instance.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = categories;
      if (_categoryId.isEmpty && categories.isNotEmpty) {
        final matched = categories.where((c) => c.name == _categoryController.text.trim()).toList();
        _categoryId = matched.isNotEmpty ? matched.first.id : categories.first.id;
        if (_categoryController.text.trim().isEmpty) {
          _categoryController.text = matched.isNotEmpty ? matched.first.name : categories.first.name;
        }
      }
    });
  }

  Future<void> _loadChapters(String bookId) async {
    final chapters = await BookService.instance.getChapters(bookId);
    if (mounted) setState(() => _chapters = chapters);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    _priceController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    setState(() => _uploadingCover = true);
    try {
      final url = await StorageService.instance.pickAndUploadCover(_bookId);
      if (url != null && mounted) setState(() => _coverUrl = url);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi upload ảnh: $e')));
    } finally {
      if (mounted) setState(() => _uploadingCover = false);
    }
  }

  Future<void> _importFile() async {
    setState(() => _importingFile = true);
    try {
      final result = await StorageService.instance.pickAndUploadBookFile(_bookId);
      if (result == null) return;

      final importedChapters = result.extractedText.isEmpty
          ? <BookChapter>[]
          : parseChaptersFromText(bookId: _bookId, fullText: result.extractedText);

      setState(() {
        _sourceFileUrl = result.downloadUrl;
        _sourceFileName = result.fileName;
        _sourceFileType = result.extension;
        _sourceFileSize = result.sizeBytes;
        if (result.extractedText.isNotEmpty) {
          _contentController.text = result.extractedText;
          _chapters = importedChapters;
        }
      });

      if (!mounted) return;
      final message = result.extractedText.isEmpty
          ? 'Đã upload ${result.fileName}. File không có text để tách chương.'
          : 'Đã import ${result.fileName}, trích xuất ${result.extractedText.length} ký tự và tách ${importedChapters.length} chương.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi import file: $e')));
    } finally {
      if (mounted) setState(() => _importingFile = false);
    }
  }

  void _parseManualContent() {
    final chapters = parseChaptersFromText(bookId: _bookId, fullText: _contentController.text);
    setState(() => _chapters = chapters);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã tách ${chapters.length} chương từ nội dung.')));
  }

  List<String> _parseTags() {
    return _tagsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final price = int.tryParse(_priceController.text.trim()) ?? 0;
      final content = _contentController.text.trim();
      final chapters = _chapters.isNotEmpty
          ? _chapters
          : parseChaptersFromText(bookId: _bookId, fullText: content.isEmpty ? 'Nội dung đang trống.' : content);

      final selectedCategory = _categories.where((c) => c.id == _categoryId).toList();
      final categoryName = selectedCategory.isNotEmpty ? selectedCategory.first.name : _categoryController.text.trim();

      final book = Book(
        id: _bookId,
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
        category: categoryName,
        categoryId: _categoryId,
        description: _descriptionController.text.trim().isEmpty ? 'Chưa có mô tả' : _descriptionController.text.trim(),
        content: content.isEmpty ? 'Nội dung truyện đang trống...' : content,
        coverUrl: _coverUrl,
        sourceFileUrl: _sourceFileUrl,
        sourceFileName: _sourceFileName,
        sourceFileType: _sourceFileType,
        sourceFileSize: _sourceFileSize,
        chapterCount: chapters.length,
        tags: _parseTags(),
        isHot: _isHot,
        isPremium: _isPremium,
        price: _isPremium ? price : 0,
        status: _status,
      );

      await BookService.instance.saveBook(book, chapters);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu sách.')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(BookService.instance.friendlyFirestoreError(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewBook = Book(
      id: _bookId,
      title: _titleController.text.isEmpty ? 'Sách mới' : _titleController.text,
      author: _authorController.text,
      category: _categoryController.text,
      coverUrl: _coverUrl,
    );

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Sửa sách' : 'Thêm sách')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: [
                  BookCover(book: previewBook, width: 120, height: 165),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _uploadingCover ? null : _pickCover,
                    icon: _uploadingCover
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.image),
                    label: const Text('Chọn ảnh bìa'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Tên sách'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Vui lòng nhập tên sách' : null,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _authorController,
              decoration: const InputDecoration(labelText: 'Tác giả'),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Vui lòng nhập tác giả' : null,
            ),
            const SizedBox(height: 12),
            if (_categories.isNotEmpty)
              DropdownButtonFormField<String>(
                value: _categories.any((c) => c.id == _categoryId) ? _categoryId : _categories.first.id,
                decoration: const InputDecoration(labelText: 'Thể loại từ CSDL categories'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (value) {
                  final category = _categories.firstWhere((c) => c.id == value, orElse: () => _categories.first);
                  setState(() {
                    _categoryId = category.id;
                    _categoryController.text = category.name;
                  });
                },
              )
            else
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(labelText: 'Thể loại'),
                validator: (value) => (value ?? '').trim().isEmpty ? 'Vui lòng nhập thể loại' : null,
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _status,
              decoration: const InputDecoration(labelText: 'Trạng thái sách'),
              items: const [
                DropdownMenuItem(value: 'draft', child: Text('Đang viết')),
                DropdownMenuItem(value: 'completed', child: Text('Đã hoàn thành')),
                DropdownMenuItem(value: 'paused', child: Text('Tạm ngưng')),
              ],
              onChanged: (value) => setState(() => _status = value ?? 'completed'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags',
                hintText: 'Ví dụ: tình cảm, học đường, kinh điển',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Mô tả'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Truyện hot'),
              value: _isHot,
              onChanged: (value) => setState(() => _isHot = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sách Premium'),
              subtitle: const Text('Bật để yêu cầu user mua bằng xu'),
              value: _isPremium,
              onChanged: (value) => setState(() => _isPremium = value),
            ),
            if (_isPremium) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Giá xu'),
                validator: (value) {
                  final price = int.tryParse((value ?? '').trim()) ?? -1;
                  if (_isPremium && price <= 0) return 'Giá premium phải lớn hơn 0';
                  return null;
                },
              ),
            ],
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _importingFile ? null : _importFile,
              icon: _importingFile
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file),
              label: Text(_sourceFileName.isEmpty ? 'Import file sách (.txt, .docx, .pdf)' : 'File: $_sourceFileName'),
            ),
            if (_sourceFileName.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Loại: ${_sourceFileType.toUpperCase()} • Dung lượng: ${Book(id: _bookId, title: '', author: '', category: '', sourceFileSize: _sourceFileSize).sourceFileSizeLabel}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _contentController,
              minLines: 8,
              maxLines: 14,
              decoration: const InputDecoration(
                labelText: 'Nội dung sách',
                alignLabelWithHint: true,
                hintText: 'Có thể nhập thủ công hoặc import .txt/.docx/.pdf để tự tách chương.',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _parseManualContent,
              icon: const Icon(Icons.auto_fix_normal),
              label: const Text('Tách chương từ nội dung'),
            ),
            const SizedBox(height: 12),
            if (_chapters.isNotEmpty) ...[
              Text('Danh sách chương (${_chapters.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._chapters.take(8).map(
                    (c) => ListTile(
                      dense: true,
                      leading: CircleAvatar(radius: 14, child: Text('${c.orderIndex}', style: const TextStyle(fontSize: 12))),
                      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(c.preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
              if (_chapters.length > 8) Text('... và ${_chapters.length - 8} chương khác'),
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7A9D8C),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _loading ? null : _save,
              icon: _loading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: const Text('Lưu sách'),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
