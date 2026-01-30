import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:simplest_document_scanner/simplest_document_scanner.dart';
import '../models/file_history_model.dart';
import '../services/file_history_service.dart';
import '../widgets/file_item_widget.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/empty_state_widget.dart';
import 'favorite_files_screen.dart';
import 'file_details_screen.dart';

class FileHistoryScreen extends StatefulWidget {
  const FileHistoryScreen({super.key});

  @override
  FileHistoryScreenState createState() => FileHistoryScreenState();
}

class FileHistoryScreenState extends State<FileHistoryScreen> {
  final FileHistoryService _historyService = FileHistoryService();
  late Stream<List<FileHistory>> _historyStream;
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _historyService.loadAndEmitHistory();
    _historyStream = _historyService.historyStream;
    _isLoading = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _historyService.cleanupNonExistentFiles();
    });
  }

  Future<void> _startScanner(BuildContext context) async {
    try {
      // CORRECT USAGE based on the package documentation
      final document = await SimplestDocumentScanner.scanDocuments(
        options: const DocumentScannerOptions(
          maxPages: 8,
          returnJpegs: true,
          returnPdf: false,
          android: AndroidScannerOptions(
            scannerMode: DocumentScannerMode.full,
          ),
        ),
      );

      if (document == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Scan cancelled')),
        );
        return;
      }

      // Save each scanned page
      for (final page in document.pages) {
        // Save image bytes to file
        final tempDir = await getTemporaryDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final imagePath = '${tempDir.path}/scan_${timestamp}_${page.index}.jpg';
        final imageFile = File(imagePath);
        await imageFile.writeAsBytes(page.bytes);

        // Add to history
        await _historyService.addProcessedFile(
          imagePath,
          documentType: 'Scanned Page ${page.index + 1}',
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${document.pages.length} scanned pages'),
          duration: const Duration(seconds: 2),
        ),
      );
    } on DocumentScanException catch (error,s) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Scan failed: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
      print("$error \n $s");
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildHistoryList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<List<FileHistory>>(
      stream: _historyStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyStateWidget(
            icon: Icons.error_outline,
            message: 'Error loading files',
            actionText: 'Retry',
            onAction: _historyService.loadAndEmitHistory,
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.history,
            message: 'No files processed yet',
          );
        }

        final files = snapshot.data!;
        List<FileHistory> filteredFiles;

        if (_searchQuery.isNotEmpty) {
          filteredFiles = files.where((file) {
            return file.fileName.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ) ||
                file.documentType
                    ?.toLowerCase()
                    .contains(_searchQuery.toLowerCase()) ==
                    true;
          }).toList();
        } else {
          filteredFiles = files;
        }

        if (filteredFiles.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.search_off,
            message: 'No files found for "$_searchQuery"',
          );
        }

        return ListView.builder(
          itemCount: filteredFiles.length,
          itemBuilder: (context, index) {
            final file = filteredFiles[index];
            return Dismissible(
              key: Key(file.id),
              background: Container(color: Colors.red),
              confirmDismiss: (direction) async {
                return await showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete File'),
                    content: const Text('Are you sure you want to delete this file?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
              onDismissed: (direction) {
                _historyService.deleteFile(file.id);
              },
              child: FileItemWidget(
                file: file,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FileDetailsScreen(file: file),
                    ),
                  );
                },
                onFavorite: () => _historyService.toggleFavorite(file.id),
              ),
            );
          },
        );
      },
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('File History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite,color: Colors.redAccent,),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FavoriteFilesScreen(),
                ),
              );
            },
            tooltip: 'View Favorites',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _historyService.loadAndEmitHistory();
            },
            tooltip: 'View favorites',
          ),
        ],
      ),
      body: Column(
        children: [
          SearchBarWidget(
            onSearchChanged: (query) {
              setState(() => _searchQuery = query);
            },
          ),
          Expanded(
            child: _buildHistoryList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startScanner(context),
        icon: const Icon(Icons.camera_alt),
        label: const Text('Scan Document'),
      ),
    );
  }


  @override
  void dispose() {
    _historyService.dispose();
    super.dispose();
  }
}