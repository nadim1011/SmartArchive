import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}

class DriveService {
  final AuthService _authService;

  DriveService(this._authService);

  Future<drive.DriveApi?> _getDriveApi() async {
    final headers = await _authService.getAuthHeaders();
    if (headers.isEmpty) return null;
    final client = GoogleAuthClient(headers);
    return drive.DriveApi(client);
  }

  Future<String?> _getOrCreateFolder(drive.DriveApi driveApi, String folderName, {String? parentId}) async {
    String query = "name = '$folderName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false";
    if (parentId != null) {
      query += " and '$parentId' in parents";
    }
    
    final result = await driveApi.files.list(q: query, $fields: 'files(id)');
    if (result.files != null && result.files!.isNotEmpty) {
      return result.files!.first.id;
    }

    final folder = drive.File();
    folder.name = folderName;
    folder.mimeType = 'application/vnd.google-apps.folder';
    if (parentId != null) {
      folder.parents = [parentId];
    }

    final createdFolder = await driveApi.files.create(folder);
    return createdFolder.id;
  }

  Future<String?> uploadFile(File file, String name, {String? category, String? note}) async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return null;

    // Get or create SmartArchive root folder
    final rootFolderId = await _getOrCreateFolder(driveApi, "SmartArchive");
    
    // Get or create Category folder
    final String categoryName = category ?? 'Others';
    final categoryFolderId = await _getOrCreateFolder(driveApi, categoryName, parentId: rootFolderId);

    final driveFile = drive.File();
    driveFile.name = name;
    driveFile.description = "$categoryName|${note ?? ''}";
    driveFile.parents = [categoryFolderId!];

    final response = await driveApi.files.create(
      driveFile,
      uploadMedia: drive.Media(file.openRead(), file.lengthSync()),
    );

    return response.id;
  }

  Future<List<drive.File>> listFiles() async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return [];

    final result = await driveApi.files.list(
      spaces: 'drive',
      q: "mimeType != 'application/vnd.google-apps.folder' and trashed = false",
      $fields: 'files(id, name, createdTime, description, webViewLink, permissions, thumbnailLink)',
    );

    return result.files ?? [];
  }

  Future<drive.About?> getAbout() async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return null;

    return await driveApi.about.get($fields: 'storageQuota');
  }

  Future<void> deleteFile(String fileId) async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return;
    await driveApi.files.delete(fileId);
  }

  Future<void> renameFile(String fileId, String newName) async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return;
    final driveFile = drive.File();
    driveFile.name = newName;
    await driveApi.files.update(driveFile, fileId);
  }

  Future<void> updateAccess(String fileId, bool isPublic) async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return;

    if (isPublic) {
      final perm = drive.Permission();
      perm.role = 'reader';
      perm.type = 'anyone';
      await driveApi.permissions.create(perm, fileId);
    } else {
      final perms = await driveApi.permissions.list(fileId);
      if (perms.permissions != null) {
        for (var p in perms.permissions!) {
          if (p.type == 'anyone') {
            await driveApi.permissions.delete(fileId, p.id!);
          }
        }
      }
    }
  }

  Future<List<int>?> downloadFile(String fileId) async {
    final driveApi = await _getDriveApi();
    if (driveApi == null) return null;

    final response = await driveApi.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final List<int> data = [];
    await for (var chunk in response.stream) {
      data.addAll(chunk);
    }
    return data;
  }
}
