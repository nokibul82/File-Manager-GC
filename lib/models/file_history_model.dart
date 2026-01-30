import 'dart:io';
import 'package:path/path.dart';

class FileHistory {
  final String id;
  final String filePath;
  final String fileName;
  final String? thumbnailPath;
  final DateTime processedDate;
  final FileType fileType;
  final int fileSize;
  bool isFavorite;
  DateTime lastAccessed;
  String? documentType; // Invoice, Contract, etc.
  String? ocrText; // Extracted text if available

  FileHistory({
    required this.id,
    required this.filePath,
    required this.fileName,
    this.thumbnailPath,
    required this.processedDate,
    required this.fileType,
    required this.fileSize,
    this.isFavorite = false,
    required this.lastAccessed,
    this.documentType,
    this.ocrText,
  });

  factory FileHistory.fromJson(Map<String, dynamic> json) {
    return FileHistory(
      id: json['id'],
      filePath: json['filePath'],
      fileName: json['fileName'],
      thumbnailPath: json['thumbnailPath'],
      processedDate: DateTime.parse(json['processedDate']),
      fileType: FileType.values.firstWhere(
            (e) => e.toString() == json['fileType'],
        orElse: () => FileType.other,
      ),
      fileSize: json['fileSize'],
      isFavorite: json['isFavorite'] ?? false,
      lastAccessed: DateTime.parse(json['lastAccessed']),
      documentType: json['documentType'],
      ocrText: json['ocrText'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'fileName': fileName,
      'thumbnailPath': thumbnailPath,
      'processedDate': processedDate.toIso8601String(),
      'fileType': fileType.toString(),
      'fileSize': fileSize,
      'isFavorite': isFavorite,
      'lastAccessed': lastAccessed.toIso8601String(),
      'documentType': documentType,
      'ocrText': ocrText,
    };
  }

  bool get exists {
    try {
      return File(filePath).existsSync();
    } catch (_) {
      return false;
    }
  }

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1048576) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / 1048576).toStringAsFixed(1)} MB';
  }

  String get fileExtension {
    return extension(fileName).toLowerCase();
  }
}

enum FileType {
  pdf,
  image,
  document,
  other,
}