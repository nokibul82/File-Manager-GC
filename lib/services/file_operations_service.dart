import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

class FileOperationsService {
  Future<String> calculateChecksum(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final digest = sha256.convert(bytes);
      return digest.toString();
    } catch (e) {
      debugPrint('Error calculating checksum: $e');
      return '${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  Future<String?> createThumbnailPlaceholder(
      String filePath,
      String thumbnailPath,
      ) async {
    try {
      final file = File(thumbnailPath);
      final fileName = File(filePath).uri.pathSegments.last;
      final placeholder = '''
THUMBNAIL FOR:
$fileName

Generated: ${DateTime.now()}
''';
      await file.writeAsString(placeholder);
      return thumbnailPath;
    } catch (e) {
      debugPrint('Thumbnail error: $e');
      return null;
    }
  }

  Future<File> saveToPermanentStorage(File tempFile, String fileName) async {
    final appDir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newName = 'scan_${timestamp}_$fileName';
    final permanentPath = '${appDir.path}/scanned_documents/$newName';
    final permanentFile = File(permanentPath);

    // Create directory if it doesn't exist
    await permanentFile.parent.create(recursive: true);

    // Copy file
    await tempFile.copy(permanentPath);
    return permanentFile;
  }

  String formatFileSize(int bytes) {
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;

    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(1)} GB';
    } else if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    } else if (bytes >= kb) {
      return '${(bytes / kb).toStringAsFixed(1)} KB';
    } else {
      return '$bytes B';
    }
  }

  String getFileType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();

    if (ext == 'pdf') return 'PDF Document';
    if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext)) {
      return 'Image';
    }
    if (['doc', 'docx', 'txt', 'rtf'].contains(ext)) return 'Document';
    return 'File';
  }

  Future<Map<String, dynamic>> getFileInfo(String filePath) async {
    try {
      final file = File(filePath);
      final stat = await file.stat();

      return {
        'exists': await file.exists(),
        'size': stat.size,
        'modified': stat.modified,
        'accessed': stat.accessed,
        'type': getFileType(filePath.split('/').last),
      };
    } catch (e) {
      debugPrint('File info error: $e');
      return {'exists': false, 'size': 0, 'type': 'Unknown'};
    }
  }
}