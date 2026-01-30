import 'package:flutter/material.dart';

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionText;
  final VoidCallback? onAction;
  final String? secondaryMessage;
  final double iconSize;
  final Color iconColor;
  final bool showLoading;
  final Widget? customIcon;

  const EmptyStateWidget({
    Key? key,
    required this.icon,
    required this.message,
    this.actionText,
    this.onAction,
    this.secondaryMessage,
    this.iconSize = 64,
    this.iconColor = Colors.grey,
    this.showLoading = false,
    this.customIcon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showLoading)
              const CircularProgressIndicator()
            else
              _buildIcon(),
            const SizedBox(height: 24),
            _buildMessage(context),
            if (secondaryMessage != null) ...[
              const SizedBox(height: 8),
              _buildSecondaryMessage(context),
            ],
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              _buildActionButton(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIcon() {
    if (customIcon != null) {
      return customIcon!;
    }

    return Container(
      width: iconSize * 1.5,
      height: iconSize * 1.5,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor,
      ),
    );
  }

  Widget _buildMessage(BuildContext context) {
    return Text(
      message,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Colors.grey[700],
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildSecondaryMessage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Text(
        secondaryMessage!,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    return ElevatedButton(
      onPressed: onAction,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        actionText!,
        style: const TextStyle(fontSize: 16),
      ),
    );
  }
}

// Specialized Empty State Widgets

class NoFilesEmptyState extends StatelessWidget {
  final VoidCallback? onScanPressed;
  final bool isSearchEmpty;

  const NoFilesEmptyState({
    Key? key,
    this.onScanPressed,
    this.isSearchEmpty = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: isSearchEmpty ? Icons.search_off : Icons.history,
      message: isSearchEmpty
          ? 'No files found'
          : 'No files processed yet',
      secondaryMessage: isSearchEmpty
          ? 'Try a different search term'
          : 'Start by scanning your first document',
      actionText: isSearchEmpty ? 'Clear Search' : 'Scan Document',
      onAction: isSearchEmpty
          ? () {
        // Clear search logic here
      }
          : onScanPressed,
      iconColor: isSearchEmpty ? Colors.blueGrey : Theme.of(context).primaryColor,
    );
  }
}

class NoFavoritesEmptyState extends StatelessWidget {
  final VoidCallback? onBrowseHistory;

  const NoFavoritesEmptyState({
    Key? key,
    this.onBrowseHistory,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.favorite_border,
      message: 'No favorites yet',
      secondaryMessage: 'Mark files as favorites to see them here',
      actionText: 'Browse History',
      onAction: onBrowseHistory,
      iconColor: Colors.pink,
    );
  }
}

class ErrorEmptyState extends StatelessWidget {
  final String errorMessage;
  final VoidCallback? onRetry;
  final String errorType;

  const ErrorEmptyState({
    Key? key,
    required this.errorMessage,
    this.onRetry,
    this.errorType = 'Error',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: _getErrorIcon(),
      message: errorType,
      secondaryMessage: errorMessage,
      actionText: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
      iconColor: Colors.red,
    );
  }

  IconData _getErrorIcon() {
    switch (errorType.toLowerCase()) {
      case 'network error':
        return Icons.wifi_off;
      case 'permission denied':
        return Icons.block;
      case 'storage full':
        return Icons.storage;
      default:
        return Icons.error_outline;
    }
  }
}

class LoadingEmptyState extends StatelessWidget {
  final String message;

  const LoadingEmptyState({
    Key? key,
    this.message = 'Loading files...',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      icon: Icons.hourglass_empty,
      message: message,
      showLoading: true,
      iconColor: Colors.blue,
    );
  }
}

class PermissionEmptyState extends StatelessWidget {
  final String permissionType;
  final VoidCallback? onRequestPermission;
  final String? customMessage;

  const PermissionEmptyState({
    Key? key,
    required this.permissionType,
    this.onRequestPermission,
    this.customMessage,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final permissionIcons = {
      'camera': Icons.camera_alt,
      'storage': Icons.folder,
      'photos': Icons.photo_library,
      'location': Icons.location_on,
    };

    return EmptyStateWidget(
      icon: permissionIcons[permissionType.toLowerCase()] ?? Icons.lock,
      message: '$permissionType Permission Required',
      secondaryMessage: customMessage ??
          'Please grant $permissionType permission to use this feature',
      actionText: 'Grant Permission',
      onAction: onRequestPermission,
      iconColor: Colors.orange,
    );
  }
}

// Empty State with Image (for more visual appeal)
class IllustratedEmptyState extends StatelessWidget {
  final String imageAsset;
  final String title;
  final String description;
  final String? buttonText;
  final VoidCallback? onButtonPressed;

  const IllustratedEmptyState({
    Key? key,
    required this.imageAsset,
    required this.title,
    required this.description,
    this.buttonText,
    this.onButtonPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              imageAsset,
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 32),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
            ),
            if (buttonText != null && onButtonPressed != null) ...[
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: onButtonPressed,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  buttonText!,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Usage Examples in Different Screens:

/*
1. File History Screen (No Files):
return NoFilesEmptyState(
  onScanPressed: () {
    // Navigate to scanner
    Navigator.push(context, MaterialPageRoute(
      builder: (context) => ScannerScreen(),
    ));
  },
);

2. Search Results (No Matches):
return NoFilesEmptyState(
  isSearchEmpty: true,
  onScanPressed: () {
    // Clear search
    searchController.clear();
  },
);

3. Favorites Screen (No Favorites):
return NoFavoritesEmptyState(
  onBrowseHistory: () {
    Navigator.pop(context); // Go back to history
  },
);

4. Error State:
return ErrorEmptyState(
  errorMessage: 'Failed to load files. Please check your connection.',
  errorType: 'Network Error',
  onRetry: () {
    // Retry loading
    loadFiles();
  },
);

5. Loading State:
return LoadingEmptyState(
  message: 'Loading your documents...',
);

6. Permission State:
return PermissionEmptyState(
  permissionType: 'Camera',
  customMessage: 'Camera access is needed to scan documents',
  onRequestPermission: () async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      // Permission granted, proceed
    }
  },
);

7. Illustrated Empty State (with assets):
return IllustratedEmptyState(
  imageAsset: 'assets/images/empty_folder.png',
  title: 'No Documents Yet',
  description: 'Start scanning documents to build your digital archive',
  buttonText: 'Scan First Document',
  onButtonPressed: () {
    // Start scanning
  },
);
*/