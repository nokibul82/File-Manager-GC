import 'package:flutter/material.dart';
import 'dart:io';
import '../models/file_history_model.dart';
import '../services/file_history_service.dart';

class FileDetailsScreen extends StatelessWidget {
  final FileHistory file;

  const FileDetailsScreen({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(file.fileName),
        actions: [
          IconButton(
            icon: Icon(
              file.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: file.isFavorite ? Colors.red : null,
            ),
            onPressed: () {
              FileHistoryService().toggleFavorite(file.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    file.isFavorite
                        ? 'Removed from favorites'
                        : 'Added to favorites',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (file.exists)
              _buildFilePreview()
            else
              _buildMissingFileWarning(),
            const SizedBox(height: 24),
            _buildDetailItem('File Name', file.fileName),
            _buildDetailItem('File Type', file.fileType.toString()),
            _buildDetailItem('Size', file.formattedSize),
            _buildDetailItem('Processed', _formatDate(file.processedDate)),
            _buildDetailItem('Last Accessed', _formatDate(file.lastAccessed)),
            if (file.documentType != null)
              _buildDetailItem('Document Type', file.documentType!),
            if (file.ocrText != null && file.ocrText!.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Extracted Text',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  file.ocrText!,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: file.exists
          ? FloatingActionButton.extended(
        onPressed: () => _shareFile(context),
        icon: const Icon(Icons.share),
        label: const Text('Share'),
      )
          : null,
    );
  }

  Widget _buildFilePreview() {
    if (file.fileType == FileType.pdf) {
      return Container(
        height: 400,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              file.fileName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    } else if (file.fileType == FileType.image) {
      return Container(
        height: 400,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: File(file.filePath).existsSync()
            ? Image.file(
          File(file.filePath),
          fit: BoxFit.cover,
        )
            : const Icon(Icons.image, size: 64, color: Colors.green),
      );
    } else {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Icon(Icons.insert_drive_file, size: 64, color: Colors.blue),
        ),
      );
    }
  }

  Widget _buildMissingFileWarning() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'File not found',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The original file has been moved or deleted. '
                      'This entry will be automatically removed.',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _shareFile(BuildContext context) async {
    // Implement file sharing using share_plus package
    try {
      // final result = await Share.shareXFiles([XFile(file.filePath)]);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to share file'),
        ),
      );
    }
  }
}