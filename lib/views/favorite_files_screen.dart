import 'package:flutter/material.dart';
import 'dart:async';
import '../services/file_history_service.dart';
import '../models/file_history_model.dart';
import '../widgets/file_item_widget.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/empty_state_widget.dart';
import 'file_details_screen.dart';

class FavoriteFilesScreen extends StatefulWidget {
  const FavoriteFilesScreen({super.key});

  @override
  FavoriteFilesScreenState createState() => FavoriteFilesScreenState();
}

class FavoriteFilesScreenState extends State<FavoriteFilesScreen> {
  final FileHistoryService _historyService = FileHistoryService();
  String _searchQuery = '';
  bool _isLoading = true;
  bool _isRefreshing = false;
  List<FileHistory> _allFavorites = [];
  List<FileHistory> _filteredFavorites = [];
  StreamSubscription<List<FileHistory>>? _historySubscription;

  @override
  void initState() {
    super.initState();
    _setupHistoryListener();
  }

  void _setupHistoryListener() {
    // Cancel any existing subscription first
    // _historySubscription?.cancel();

    // Set up a new listener
    _historyService.loadAndEmitHistory();
    _historySubscription = _historyService.historyStream.listen(
          (allFiles) {
            print(allFiles.length);
        if (mounted) {
          final favorites = allFiles.where((file) => file.isFavorite).toList();
          setState(() {
            _allFavorites = favorites;
            _filteredFavorites = _applySearchFilter(favorites, _searchQuery);
            _isLoading = false;
            _isRefreshing = false;
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _isRefreshing = false;
          });
        }
      },
    );
  }

  List<FileHistory> _applySearchFilter(List<FileHistory> files, String query) {
    if (query.isEmpty) return files;

    final cleanQuery = query.toLowerCase().trim();
    return files.where((file) {
      return file.fileName.toLowerCase().contains(cleanQuery) ||
          file.documentType?.toLowerCase().contains(cleanQuery) == true ||
          file.ocrText?.toLowerCase().contains(cleanQuery) == true;
    }).toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filteredFavorites = _applySearchFilter(_allFavorites, query);
    });
  }

  Future<void> _refreshFavorites() async {
    if (_isRefreshing) return;

    setState(() => _isRefreshing = true);

    // Force a refresh by triggering cleanup
    await _historyService.cleanupNonExistentFiles();

    // Wait a moment for the stream to update
    await Future.delayed(const Duration(milliseconds: 300));

    // If still refreshing after delay, stop it
    if (mounted && _isRefreshing) {
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _removeAllFavorites() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove All Favorites'),
        content: const Text('Are you sure you want to remove all files from favorites?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final file in _allFavorites) {
        await _historyService.toggleFavorite(file.id);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All files removed from favorites'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  AppBar _buildAppBar() {
    return AppBar(
      title: const Text('Favorites'),
      centerTitle: false,
      actions: [
        if (_allFavorites.isNotEmpty) ...[
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _removeAllFavorites,
            tooltip: 'Remove all favorites',
          ),
          const SizedBox(width: 8),
        ],
        IconButton(
          icon: const Icon(Icons.sort),
          onPressed: _showSortOptions,
          tooltip: 'Sort favorites',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildSortBottomSheet(),
    );
  }

  Widget _buildSortBottomSheet() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Sort By',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.sort_by_alpha),
            title: const Text('Name (A-Z)'),
            onTap: () {
              Navigator.pop(context);
              _sortFavorites((a, b) => a.fileName.compareTo(b.fileName));
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Date Added (Newest)'),
            onTap: () {
              Navigator.pop(context);
              _sortFavorites((a, b) => b.processedDate.compareTo(a.processedDate));
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('Date Added (Oldest)'),
            onTap: () {
              Navigator.pop(context);
              _sortFavorites((a, b) => a.processedDate.compareTo(b.processedDate));
            },
          ),
          ListTile(
            leading: const Icon(Icons.data_usage),
            title: const Text('File Size (Largest)'),
            onTap: () {
              Navigator.pop(context);
              _sortFavorites((a, b) => b.fileSize.compareTo(a.fileSize));
            },
          ),
          ListTile(
            leading: const Icon(Icons.type_specimen),
            title: const Text('File Type'),
            onTap: () {
              Navigator.pop(context);
              _sortFavorites((a, b) => a.fileType.toString().compareTo(b.fileType.toString()));
            },
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _sortFavorites(Comparator<FileHistory> comparator) {
    setState(() {
      _allFavorites.sort(comparator);
      _filteredFavorites = _applySearchFilter(_allFavorites, _searchQuery);
    });
  }

  Widget _buildEmptyState() {
    if (_searchQuery.isNotEmpty) {
      return NoFilesEmptyState(
        isSearchEmpty: true,
        onScanPressed: () {
          setState(() => _searchQuery = '');
        },
      );
    }

    return NoFavoritesEmptyState(
      onBrowseHistory: () {
        Navigator.pop(context);
      },
    );
  }

  Widget _buildFavoritesList() {
    return RefreshIndicator(
      onRefresh: _refreshFavorites,
      child: _isRefreshing
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _filteredFavorites.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final file = _filteredFavorites[index];
          return Dismissible(
            key: Key('fav_${file.id}'),
            direction: DismissDirection.endToStart,
            background: Container(
              color: Colors.red,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: const Icon(Icons.delete, color: Colors.white, size: 30),
            ),
            confirmDismiss: (direction) async {
              return await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Remove from Favorites'),
                  content: const Text('Remove this file from favorites?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              );
            },
            onDismissed: (direction) {
              _historyService.toggleFavorite(file.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Removed "${file.fileName}" from favorites'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () {
                      _historyService.toggleFavorite(file.id);
                    },
                  ),
                ),
              );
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
              showFavorite: false,
            ),
          );
        },
      ),
    );
  }


  Future<void> _exportFavorites() async {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Export Favorites',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export as PDF'),
              subtitle: const Text('Combine all files into a single PDF'),
              onTap: () {
                Navigator.pop(context);
                _exportAsPdf();
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_zip),
              title: const Text('Export as ZIP'),
              subtitle: const Text('Download all files as a ZIP archive'),
              onTap: () {
                Navigator.pop(context);
                _exportAsZip();
              },
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportAsPdf() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Exporting as PDF...'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _exportAsZip() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Exporting as ZIP...'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildStatistics() {
    if (_allFavorites.isEmpty || _searchQuery.isNotEmpty) {
      return const SizedBox.shrink();
    }

    final totalSize = _allFavorites.fold<int>(
      0,
          (sum, file) => sum + file.fileSize,
    );

    final pdfCount = _allFavorites.where((f) => f.fileType == FileType.pdf).length;
    final imageCount = _allFavorites.where((f) => f.fileType == FileType.image).length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Theme.of(context).cardColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.insert_drive_file,
            value: '${_allFavorites.length}',
            label: 'Files',
          ),
          _buildStatItem(
            icon: Icons.picture_as_pdf,
            value: '$pdfCount',
            label: 'PDFs',
          ),
          _buildStatItem(
            icon: Icons.image,
            value: '$imageCount',
            label: 'Images',
          ),
          _buildStatItem(
            icon: Icons.storage,
            value: _formatSize(totalSize),
            label: 'Total Size',
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          SearchBarWidget(
            onSearchChanged: _onSearchChanged,
            onCancel: () {
              setState(() => _searchQuery = '');
            },
          ),
          _buildStatistics(),
          Expanded(
            child:
            // _isLoading
            //     ? const LoadingEmptyState(message: 'Loading favorites...')
            //     : _filteredFavorites.isEmpty
            //     ? _buildEmptyState()
            //     :
            _buildFavoritesList(),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    super.dispose();
  }
}