import 'dart:async';
import '../models/file_history_model.dart';

abstract class FileHistoryRepository {
  Stream<List<FileHistory>> watchAll();
  Stream<List<FileHistory>> watchFavorites();
  Future<void> add(FileHistory file);
  Future<void> update(FileHistory file);
  Future<void> delete(String fileId);
  Future<List<FileHistory>> search(String query);
  Future<void> cleanup();
}