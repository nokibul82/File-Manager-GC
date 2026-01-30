import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/file_history_model.dart';

class FileItemWidget extends StatelessWidget {
  final FileHistory file;
  final VoidCallback? onTap;
  final VoidCallback? onFavorite;
  final VoidCallback? onDelete;
  final bool showFavorite;

  const FileItemWidget({
    super.key,
    required this.file,
    this.onTap,
    this.onFavorite,
    this.onDelete,
    this.showFavorite = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        leading: _buildThumbnail(),
        title: Text(
          file.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: file.isFavorite ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${file.formattedSize} • ${_formatDate(file.processedDate)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (file.documentType != null)
              Chip(
                label: Text(file.documentType!),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        trailing: _buildTrailing(),
        onTap: onTap,
      ),
    );
  }

  Widget _buildThumbnail() {
    if (file.thumbnailPath != null && File(file.thumbnailPath!).existsSync()) {
      return Image.file(
        File(file.thumbnailPath!),
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildIcon(),
      );
    }
    return _buildIcon();
  }

  Widget _buildIcon() {
    IconData icon;
    Color color;

    switch (file.fileType) {
      case FileType.pdf:
        icon = Icons.picture_as_pdf;
        color = Colors.red;
        break;
      case FileType.image:
        icon = Icons.image;
        color = Colors.green;
        break;
      case FileType.document:
        icon = Icons.description;
        color = Colors.blue;
        break;
      default:
        icon = Icons.insert_drive_file;
        color = Colors.grey;
    }

    return CircleAvatar(
      backgroundColor: color.withOpacity(0.1),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildTrailing() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showFavorite)
          IconButton(
            icon: Icon(
              file.isFavorite ? Icons.favorite : Icons.favorite_border,
              color: file.isFavorite ? Colors.red : null,
            ),
            onPressed: onFavorite,
            tooltip: file.isFavorite ? 'Remove from favorites' : 'Add to favorites',
          ),
        if (onDelete != null)
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: onDelete,
            tooltip: 'Delete file',
          ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}