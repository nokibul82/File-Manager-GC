import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:simplest_document_scanner/simplest_document_scanner.dart';
import './services/file_history_service.dart';
import './views/file_history_screen.dart';
import './views/favorite_files_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Document Scanner',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true
      ),
      home: const ScannerHomePage(),
    );
  }
}

class ScannerHomePage extends StatefulWidget {
  const ScannerHomePage({super.key});

  @override
  ScannerHomePageState createState() => ScannerHomePageState();
}

class ScannerHomePageState extends State<ScannerHomePage> {
  final FileHistoryService _historyService = FileHistoryService();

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Scanner'),
        actions: [
          // IconButton(
          //   icon: const Icon(Icons.history),
          //   onPressed: () {
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(
          //         builder: (context) => const FileHistoryScreen(),
          //       ),
          //     );
          //   },
          //   tooltip: 'View History',
          // ),
          IconButton(
            icon: const Icon(Icons.favorite),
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
        ],
      ),
      body: const FileHistoryScreen(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startScanner(context),
        icon: const Icon(Icons.camera_alt),
        label: const Text('Scan Document'),
      ),
    );
  }
}