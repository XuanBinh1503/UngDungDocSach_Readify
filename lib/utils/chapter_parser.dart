import '../models/book_chapter.dart';

String normalizeImportedText(String input) {
  return input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
}

List<BookChapter> parseChaptersFromText({
  required String bookId,
  required String fullText,
}) {
  final text = normalizeImportedText(fullText);
  if (text.isEmpty) return [];

  final headerPattern = RegExp(
    r'(^|\n)\s*((?:Chương|CHƯƠNG|Chapter|CHAPTER|Chap|CHAP|Phần|PHẦN)\s*[\dIVXLCivxlc]+[\.:\-\s]*[^\n]{0,120})',
    multiLine: true,
    caseSensitive: false,
  );

  final matches = headerPattern.allMatches(text).toList();
  if (matches.length < 2) {
    return [
      BookChapter(
        id: '${bookId}_ch1',
        bookId: bookId,
        orderIndex: 1,
        title: 'Toàn bộ',
        content: text,
      ),
    ];
  }

  final chapters = <BookChapter>[];
  for (var i = 0; i < matches.length; i++) {
    final start = matches[i].start;
    final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
    final block = text.substring(start, end).trim();
    final titleLine = matches[i].group(2)?.trim() ?? 'Chương ${i + 1}';
    final headerLine = matches[i].group(0)?.trim() ?? '';
    final body = headerLine.isEmpty ? block : block.replaceFirst(headerLine, '').trim();

    chapters.add(
      BookChapter(
        id: '${bookId}_ch${i + 1}',
        bookId: bookId,
        orderIndex: i + 1,
        title: titleLine,
        content: body.isNotEmpty ? body : block,
      ),
    );
  }
  return chapters;
}
