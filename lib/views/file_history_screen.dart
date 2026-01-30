import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
    _historyStream = _historyService.historyStream;
    _loadHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _historyService.cleanupNonExistentFiles();
    });
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('File History'),
        actions: [
          // IconButton(
          //   icon: const Icon(Icons.favorite),
          //   onPressed: () {
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(
          //         builder: (context) => FavoriteFilesScreen(),
          //       ),
          //     );
          //   },
          //   tooltip: 'View favorites',
          // ),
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
    );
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
            onAction: _loadHistory,
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.history,
            message: 'No files processed yet',
            actionText: 'Scan a document',
            onAction: () {
              // Navigate to scanner
            },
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
  void dispose() {
    _historyService.dispose();
    super.dispose();
  }
}