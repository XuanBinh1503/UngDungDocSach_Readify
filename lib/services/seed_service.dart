import '../data/default_books.dart';
import 'book_service.dart';

class SeedService {
  SeedService._();
  static final SeedService instance = SeedService._();

  Future<void> seedDefaultBooks() async {
    await BookService.instance.seedCategories(defaultCategories());
    for (final book in defaultBooks()) {
      await BookService.instance.saveBook(book, defaultChaptersFor(book));
    }
  }
}
