import 'dart:convert';
import 'dart:io' as io;
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:nihongo_geemu/cloud_storage.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/local_storage.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<List<Entry>> getAllEntries() async {
  final Database db = await _getDatabaseConnection();
  final List<Map<String, dynamic>> maps = await db.query('entries');
  await db.close();
  return List.generate(maps.length, (i) {
    return Entry(
      kanji: maps[i]['kanji'],
      kana: maps[i]['kana'],
      english: _parseArrayInJson(maps[i]['english']),
      labels: _parseArrayInJson(maps[i]['labels']),
      linkedKanji: maps[i]['linked_kanji'],
    );
  });
}

Future<List<String>> getLabels() async {
  final Database db = await _getDatabaseConnection();
  final List<Map<String, Object?>> maps = await db.rawQuery(
    'SELECT DISTINCT l.value AS LabelName FROM Entries e, json_each(e.labels) l ORDER BY Value ASC',
  );
  await db.close();
  return List.generate(maps.length, (i) {
    return maps[i]['LabelName'].toString();
  });
}

/// Ensures the local database file is present and up-to-date.
///
/// [client] is passed to the cloud storage calls; tests pass a fake.
Future<bool> ensureDatabaseFile(
  String localPath,
  String? localHash,
  bool hasConnection,
  String bucketName,
  String bucketPath, {
  http.Client? client,
}) async {
  final databaseLocalPath = await getDatabaseLocalPath();
  if (hasConnection) {
    if (localHash != null) {
      final remoteDbMD5Hash = await getMD5HashFromBucket(
        bucketName,
        bucketPath,
        client: client,
      );
      if (remoteDbMD5Hash == null) {
        debugPrint('Failed to get MD5 hash from the remote database file');
        return true;
      }
      if (remoteDbMD5Hash == localHash) {
        debugPrint('Database file is up-to-date');
        return true;
      }
    }
    await downloadFile(
      bucketName,
      bucketPath,
      databaseLocalPath,
      client: client,
    );
    debugPrint(
      'Downloaded database file from $bucketPath to $databaseLocalPath',
    );
    return true;
  } else if (localHash != null) {
    return true;
  }
  return false;
}

Future<Database> _getDatabaseConnection() async {
  DatabaseFactory databaseFactory;

  // Use FFI on desktop, native sqflite on mobile
  if (io.Platform.isAndroid || io.Platform.isIOS) {
    databaseFactory = sqflite.databaseFactory;
  } else {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  String dbPath = await getDatabaseLocalPath();
  final isDbExist = await io.File(dbPath).exists();
  if (!isDbExist) {
    throw Exception("Database file does not exist: $dbPath");
  }
  return databaseFactory.openDatabase(dbPath);
}

List<String> _parseArrayInJson(String jsonStr) {
  List<dynamic> listObject = json.decode(jsonStr);
  List<String> items = listObject.map((e) => e.toString()).toList();
  return items;
}
