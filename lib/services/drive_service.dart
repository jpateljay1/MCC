import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'db_helper.dart';

class DriveService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '901386419631-joq9uvpqn0tak4d15dknjlp2b9a9ahh7.apps.googleusercontent.com',
    scopes: [
      drive.DriveApi.driveAppdataScope,
      drive.DriveApi.driveFileScope,
    ],
  );

  Future<GoogleSignInAccount?> signIn() async {
    try {
      return await _googleSignIn.signIn();
    } catch (e) {
      print("Error signing in: \$e");
      return null;
    }
  }

  Future<GoogleSignInAccount?> signInSilently() async {
    try {
      return await _googleSignIn.signInSilently();
    } catch (e) {
      print("Error signing in silently: \$e");
      return null;
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }

  Future<drive.DriveApi?> getDriveApi() async {
    final authClient = await _googleSignIn.authenticatedClient();
    if (authClient == null) return null;
    return drive.DriveApi(authClient);
  }

  Future<bool> backupDatabase() async {
    if (kIsWeb) return false;
    File? tempFile;
    try {
      final driveApi = await getDriveApi();
      if (driveApi == null) return false;

      final dbPath = await DBHelper.instance.getDatabasePathStr();
      final originalFile = File(dbPath);
      if (!await originalFile.exists()) return false;

      // Close the database connection to flush WAL changes to the main file and release locks
      await DBHelper.instance.close();

      // Copy database to a temporary location to release locks during upload
      final tempDir = Directory.systemTemp;
      tempFile = File("${tempDir.path}/cash_memo_backup_temp.db");
      if (await tempFile.exists()) {
        await tempFile.delete();
      }
      await originalFile.copy(tempFile.path);

      // Check if backup already exists
      final query = "name = 'cash_memo_backup.db' and 'appDataFolder' in parents";
      final fileList = await driveApi.files.list(q: query, spaces: 'appDataFolder');
      
      final media = drive.Media(tempFile.openRead(), tempFile.lengthSync());
      final driveFile = drive.File()
        ..name = 'cash_memo_backup.db'
        ..parents = ['appDataFolder'];

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        // Update existing file (exclude parents to prevent notSupportedForAppDataFolderFiles error)
        final fileId = fileList.files!.first.id!;
        final updateFile = drive.File()
          ..name = 'cash_memo_backup.db';
        await driveApi.files.update(
          updateFile,
          fileId,
          uploadMedia: media,
        );
      } else {
        // Create new file
        await driveApi.files.create(
          driveFile,
          uploadMedia: media,
        );
      }
      return true;
    } catch (e) {
      print("Backup error: $e");
      return false;
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  Future<bool> restoreDatabase() async {
    if (kIsWeb) return false;
    try {
      final driveApi = await getDriveApi();
      if (driveApi == null) return false;

      final query = "name = 'cash_memo_backup.db' and 'appDataFolder' in parents";
      final fileList = await driveApi.files.list(q: query, spaces: 'appDataFolder');
      
      if (fileList.files == null || fileList.files!.isEmpty) {
        return false; // No backup found
      }

      final fileId = fileList.files!.first.id!;
      final drive.Media media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final dbPath = await DBHelper.instance.getDatabasePathStr();
      final file = File(dbPath);
      
      // Close database before overwriting file to avoid file lock and DB corruption
      await DBHelper.instance.close();
      
      // Save downloaded file
      List<int> dataStore = [];
      await media.stream.forEach((element) {
        dataStore.addAll(element);
      });
      await file.writeAsBytes(dataStore);
      
      return true;
    } catch (e) {
      print("Restore error: \$e");
      return false;
    }
  }
}
