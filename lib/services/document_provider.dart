import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/document_model.dart';
import 'auth_service.dart';
import 'drive_service.dart';

class DocumentProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  late final DriveService _driveService;

  List<DocumentModel> _documents = [];
  List<DocumentModel> get documents => _documents;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  double _usedStorage = 0;
  double _totalStorage = 15; // Default 15GB for Google Drive

  double get usedStorage => _usedStorage;
  double get totalStorage => _totalStorage;

  List<String> _categories = ['All', 'Personal', 'ID', 'Certificates', 'Education'];
  List<String> get categories => _categories;

  String _selectedCategory = 'All';
  String get selectedCategory => _selectedCategory;

  Set<String> _offlineFiles = {};
  Set<String> get offlineFiles => _offlineFiles;

  Future<void> _updateOfflineFilesList() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final offlinePath = Directory('${directory.path}/SmartArchive_Offline');
      if (await offlinePath.exists()) {
        final files = offlinePath.listSync();
        _offlineFiles = files.map((f) => f.path.split(Platform.pathSeparator).last).toSet();
        notifyListeners();
      }
    } catch (e) {
      print("Error updating offline list: $e");
    }
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void addCategory(String category) {
    if (!_categories.contains(category)) {
      _categories.add(category);
      notifyListeners();
    }
  }

  DocumentProvider() {
    _driveService = DriveService(_authService);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  GoogleSignInAccount? get currentUser => _authService.currentUser;

  Future<void> loginAndFetch() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await _authService.signIn();
      if (user != null) {
        await fetchDocuments();
      }
    } catch (e) {
      _errorMessage = "Login failed: $e";
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> checkLoginStatus() async {
    _isLoading = true;
    notifyListeners();
    try {
      final user = await _authService.trySilentSignIn();
      if (user != null) {
        await fetchDocuments();
      }
    } catch (e) {
      print("Silent sign in failed: $e");
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchDocuments() async {
    await _updateOfflineFilesList();
    try {
      final driveFiles = await _driveService.listFiles();
      final List<DocumentModel> newDocs = [];
      final Set<String> newCategories = {'All', 'Personal', 'ID', 'Certificates', 'Education'};

      for (var file in driveFiles) {
        String category = 'Uncategorized';
        String note = '';
        
        if (file.description != null && file.description!.contains('|')) {
          final parts = file.description!.split('|');
          category = parts[0];
          note = parts.length > 1 ? parts[1] : '';
        } else if (file.description != null) {
          category = file.description!;
        }

        newCategories.add(category);

        bool isPublic = false;
        if (file.permissions != null) {
          isPublic = file.permissions!.any((p) => p.type == 'anyone');
        }

        newDocs.add(DocumentModel(
          id: file.id ?? '',
          name: file.name ?? 'Unknown',
          category: category,
          note: note,
          date: file.createdTime ?? DateTime.now(),
          driveUrl: file.webViewLink,
          thumbnailLink: file.thumbnailLink,
          isPublic: isPublic,
        ));
      }

      _documents = newDocs;
      _categories = newCategories.toList();

      // Fetch storage info
      final about = await _driveService.getAbout();
      if (about != null && about.storageQuota != null) {
        // Convert bytes to GB
        _usedStorage = (int.parse(about.storageQuota!.usage ?? '0')) / (1024 * 1024 * 1024);
        _totalStorage = (int.parse(about.storageQuota!.limit ?? '16106127360')) / (1024 * 1024 * 1024);
      }
    } catch (e) {
      _errorMessage = "Failed to fetch documents: $e";
      print("Fetch error: $e");
    }
    notifyListeners();
  }

  Future<void> uploadDocument(File file, String name, String category, String note) async {
    _isLoading = true;
    notifyListeners();

    try {
      final fileId = await _driveService.uploadFile(file, name, category: category, note: note);
      if (fileId != null) {
        await fetchDocuments();
      }
    } catch (e) {
      _errorMessage = "Upload failed: $e";
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _documents = [];
    notifyListeners();
  }

  Future<void> deleteDocument(String fileId) async {
    try {
      await _driveService.deleteFile(fileId);
      await fetchDocuments();
    } catch (e) {
      _errorMessage = "Delete failed: $e";
      notifyListeners();
    }
  }

  Future<void> renameDocument(String fileId, String newName) async {
    try {
      await _driveService.renameFile(fileId, newName);
      await fetchDocuments();
    } catch (e) {
      _errorMessage = "Rename failed: $e";
      notifyListeners();
    }
  }

  Future<void> updateDocumentAccess(String fileId, bool isPublic) async {
    try {
      await _driveService.updateAccess(fileId, isPublic);
      await fetchDocuments();
    } catch (e) {
      _errorMessage = "Access update failed: $e";
      notifyListeners();
    }
  }

  Future<String?> saveForOffline(DocumentModel doc) async {
    try {
      final data = await _driveService.downloadFile(doc.id);
      if (data == null) return null;

      final directory = await getApplicationDocumentsDirectory();
      final offlinePath = Directory('${directory.path}/SmartArchive_Offline');
      
      if (!await offlinePath.exists()) {
        await offlinePath.create(recursive: true);
      }

      final file = File('${offlinePath.path}/${doc.name}');
      await file.writeAsBytes(data);
      await _updateOfflineFilesList();
      return file.path;
    } catch (e) {
      _errorMessage = "Failed to save offline: $e";
      notifyListeners();
      return null;
    }
  }

  Future<bool> isFileOffline(String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/SmartArchive_Offline/$fileName');
    return await file.exists();
  }
}
