import 'dart:convert';
import 'dart:typed_data';

import 'package:docx_to_text/docx_to_text.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class ImportedBookFile {
  final String fileName;
  final String extension;
  final String downloadUrl;
  final String extractedText;
  final int sizeBytes;

  const ImportedBookFile({
    required this.fileName,
    required this.extension,
    required this.downloadUrl,
    required this.extractedText,
    required this.sizeBytes,
  });

  String get sizeLabel {
    if (sizeBytes <= 0) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  Future<String?> pickAndUploadCover(String bookId) async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final ext = p.extension(picked.name).replaceAll('.', '').toLowerCase();
    final safeExt = ext.isEmpty ? 'jpg' : ext;
    final ref = _storage.ref('book_covers/$bookId.$safeExt');
    final metadata = SettableMetadata(contentType: _imageContentType(safeExt));
    await ref.putData(bytes, metadata);
    return ref.getDownloadURL();
  }

  Future<ImportedBookFile?> pickAndUploadBookFile(String bookId) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt', 'docx', 'pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      throw Exception('Không đọc được dữ liệu file. Hãy chọn lại file khác.');
    }

    final ext = p.extension(file.name).replaceAll('.', '').toLowerCase();
    if (!['txt', 'docx', 'pdf'].contains(ext)) {
      throw Exception('Chỉ hỗ trợ file .txt, .docx và .pdf.');
    }

    // Extract trước khi upload để nếu file lỗi thì không tạo file rác trên Storage.
    final extracted = await _extractText(bytes, ext);
    final safeName = file.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final ref = _storage.ref('book_files/$bookId/$safeName');
    await ref.putData(bytes, SettableMetadata(contentType: _fileContentType(ext)));
    final url = await ref.getDownloadURL();

    return ImportedBookFile(
      fileName: file.name,
      extension: ext,
      downloadUrl: url,
      extractedText: extracted,
      sizeBytes: file.size,
    );
  }

  Future<String> _extractText(Uint8List bytes, String ext) async {
    switch (ext) {
      case 'txt':
        return utf8.decode(bytes, allowMalformed: true).trim();
      case 'docx':
        return docxToText(bytes).trim();
      case 'pdf':
        return _extractPdfText(bytes).trim();
      default:
        return '';
    }
  }

  String _extractPdfText(Uint8List bytes) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final text = extractor.extractText();
      return text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    } catch (e) {
      throw Exception('Không thể tách chữ từ PDF này. Nếu PDF là ảnh scan, hãy dùng OCR hoặc chuyển sang DOCX/TXT. Chi tiết: $e');
    } finally {
      document?.dispose();
    }
  }

  String _imageContentType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  String _fileContentType(String ext) {
    switch (ext) {
      case 'txt':
        return 'text/plain; charset=utf-8';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }
}
