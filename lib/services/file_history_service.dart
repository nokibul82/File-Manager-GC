import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/file_history_model.dart';
import 'file_operations_service.dart';

class FileHistoryService {
  static final FileHistoryService _instance = FileHistoryService._internal();
  factory FileHistoryService() => _instance;
  FileHistoryService._internal();

  final FileOperationsService _fileOps = FileOperationsService();
  final _historyController = StreamController<List<FileHistory>>.broadcast();
  final Set<String> _processingFiles = {};

  Stream<List<FileHistory>> get historyStream => _historyController.stream;

  Future<void> loadAndEmitHistory() async {
    print('loadAndEmitHistory() called');
    try {
      final history = await _loadHistory();
      _historyController.add(history);
    } catch (e) {
      print('Error loading history: $e');
      _historyController.addError(e);
    }
  }

  Future<void> addProcessedFile(
      String filePath, {
        List<String>? imagePaths,
        String? documentType,
      }) async {
    try {
      // Prevent duplicate processing
      if (_processingFiles.contains(filePath)) return;
      _processingFiles.add(filePath);

      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('File does not exist: $filePath');
      }

      // Check for existing entry
      final checksum = await _fileOps.calculateChecksum(file);
      final existing = await _findByChecksum(checksum);

      if (existing != null) {
        // Update existing entry
        existing.lastAccessed = DateTime.now();
        await _updateHistory(existing);
        return;
      }

      // Create new history entry
      final history = FileHistory(
        id: '${DateTime.now().millisecondsSinceEpoch}_${p.basename(filePath)}',
        filePath: filePath,
        fileName: p.basename(filePath),
        thumbnailPath: await _createThumbnail(filePath),
        processedDate: DateTime.now(),
        fileType: _determineFileType(filePath),
        fileSize: await file.length(),
        isFavorite: false,
        lastAccessed: DateTime.now(),
        documentType: documentType,
        ocrText: null, // No OCR for simplicity
      );

      await _saveHistory(history);
    } catch (e) {
      debugPrint('Error adding processed file: $e');
      rethrow;
    } finally {
      _processingFiles.remove(filePath);
    }
  }

  Future<String?> _createThumbnail(String filePath) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final thumbnailPath =
          '${tempDir.path}/thumb_${DateTime.now().millisecondsSinceEpoch}.txt';
      return await _fileOps.createThumbnailPlaceholder(
        filePath,
        thumbnailPath,
      );
    } catch (e) {
      debugPrint('Failed to create thumbnail: $e');
      return null;
    }
  }

  FileType _determineFileType(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    switch (ext) {
      case '.pdf':
        return FileType.pdf;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.webp':
      case '.bmp':
        return FileType.image;
      case '.doc':
      case '.docx':
      case '.txt':
      case '.rtf':
        return FileType.document;
      default:
        return FileType.other;
    }
  }

  Future<FileHistory?> _findByChecksum(String checksum) async {
    final history = await _loadHistory();
    for (final item in history) {
      if (item.exists) {
        try {
          final fileChecksum =
          await _fileOps.calculateChecksum(File(item.filePath));
          if (fileChecksum == checksum) return item;
        } catch (_) {
          // Skip if file doesn't exist or can't be read
        }
      }
    }
    return null;
  }

  Future<void> _saveHistory(FileHistory history) async {
    final historyList = await _loadHistory();
    historyList.insert(0, history);
    await _saveHistoryList(historyList);
    _historyController.add(historyList);
  }

  Future<void> _updateHistory(FileHistory history) async {
    final historyList = await _loadHistory();
    final index = historyList.indexWhere((h) => h.id == history.id);
    if (index != -1) {
      historyList[index] = history;
      await _saveHistoryList(historyList);
      _historyController.add(historyList);
    }
  }

  Future<List<FileHistory>> _loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('file_history');
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = json.decode(jsonString);
        return jsonList.map((json) => FileHistory.fromJson(json)).toList();
      }
    } catch (e) {
      debugPrint('Error loading history: $e');
    }
    return [];
  }

  Future<void> _saveHistoryList(List<FileHistory> historyList) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = historyList.map((h) => h.toJson()).toList();
      await prefs.setString('file_history', json.encode(jsonList));
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
  }

  Future<void> toggleFavorite(String fileId) async {
    final historyList = await _loadHistory();
    final index = historyList.indexWhere((h) => h.id == fileId);
    if (index != -1) {
      historyList[index].isFavorite = !historyList[index].isFavorite;
      await _saveHistoryList(historyList);
      _historyController.add(historyList);
    }
  }

  Future<void> deleteFile(String fileId) async {
    final historyList = await _loadHistory();
    final fileToDelete = historyList.firstWhere((h) => h.id == fileId);

    try {
      // Delete actual file if it exists
      final file = File(fileToDelete.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting file: $e');
      // Continue to remove from history even if file deletion fails
    }

    historyList.removeWhere((h) => h.id == fileId);
    await _saveHistoryList(historyList);
    _historyController.add(historyList);
  }

  Future<List<FileHistory>> searchFiles(String query) async {
    final historyList = await _loadHistory();
    final cleanQuery = query.toLowerCase().trim();

    return historyList.where((file) {
      return file.fileName.toLowerCase().contains(cleanQuery) ||
          file.documentType?.toLowerCase().contains(cleanQuery) == true;
    }).toList();
  }

  Future<void> cleanupNonExistentFiles() async {
    final historyList = await _loadHistory();
    final validFiles = <FileHistory>[];

    for (final file in historyList) {
      if (file.exists) {
        validFiles.add(file);
      }
    }

    if (validFiles.length != historyList.length) {
      await _saveHistoryList(validFiles);
      _historyController.add(validFiles);
    }
  }

  void dispose() {
    _historyController.close();
  }
}