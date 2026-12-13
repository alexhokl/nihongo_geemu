import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nihongo_geemu/database_operation.dart';
import 'package:nihongo_geemu/local_storage.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late String dbPath;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('database_operation');
    dbPath = databasePathIn(dir);
    mockDocumentsDirectory(dir);
  });

  tearDown(() {
    clearChannelMocks();
    dir.deleteSync(recursive: true);
  });

  group('local storage', () {
    test('database path is under the documents directory', () async {
      expect(await getDatabaseLocalPath(), dbPath);
    });

    test('MD5 hash of a missing file is null', () async {
      expect(await getMD5HashFromLocalFile(dbPath), isNull);
    });

    test('MD5 hash of a file is its hex digest', () async {
      final path = '${dir.path}/abc.txt';
      File(path).writeAsStringSync('abc');

      expect(
        await getMD5HashFromLocalFile(path),
        '900150983cd24fb0d6963f7d28e17f72',
      );
    });
  });

  group('reading the database', () {
    test('getAllEntries returns every entry with decoded lists', () async {
      await createVocabDatabase(dbPath);

      final entries = await getAllEntries();

      expect(entries, hasLength(sampleEntries.length));
      final open = entries.firstWhere((e) => e.kanji == '開ける');
      expect(open.kana, 'あける');
      expect(open.english, ['to open (transitive)']);
      expect(open.labels, ['N4', 'transitive']);
      expect(open.linkedKanji, '開く');
    });

    test('getLabels returns distinct sorted labels', () async {
      await createVocabDatabase(dbPath);

      expect(await getLabels(), [
        'N1',
        'N4',
        'N5',
        'adjectives',
        'nouns',
        'transitive',
        'verb pairs',
      ]);
    });

    test('throws when the database file is missing', () async {
      await expectLater(getAllEntries(), throwsException);
    });
  });

  group('ensureDatabaseFile', () {
    MockClient remote({String? md5Hex, List<int> body = const [1, 2, 3]}) {
      return MockClient((request) async {
        if (request.url.path.startsWith('/storage/v1/')) {
          final meta = md5Hex == null
              ? <String, String>{}
              : {'md5Hash': base64.encode(_hexToBytes(md5Hex))};
          return http.Response(json.encode(meta), 200);
        }
        return http.Response.bytes(body, 200);
      });
    }

    Future<bool> ensure(String? localHash, bool online, MockClient client) {
      return ensureDatabaseFile(
        dbPath,
        localHash,
        online,
        'bucket',
        'vocab.db',
        client: client,
      );
    }

    test('offline without a local file fails', () async {
      expect(await ensure(null, false, remote()), isFalse);
    });

    test('offline with a local file uses it', () async {
      expect(await ensure('abc', false, remote()), isTrue);
      expect(File(dbPath).existsSync(), isFalse);
    });

    test('online without a local file downloads it', () async {
      expect(await ensure(null, true, remote(body: [7, 8])), isTrue);
      expect(File(dbPath).readAsBytesSync(), [7, 8]);
    });

    test('online with an up-to-date file keeps it', () async {
      final hash = md5.convert([1]).toString();

      expect(await ensure(hash, true, remote(md5Hex: hash)), isTrue);
      expect(File(dbPath).existsSync(), isFalse);
    });

    test('online with an outdated file downloads it', () async {
      final remoteHash = md5.convert([7, 8]).toString();

      expect(
        await ensure('0' * 32, true, remote(md5Hex: remoteHash, body: [7, 8])),
        isTrue,
      );
      expect(File(dbPath).readAsBytesSync(), [7, 8]);
    });

    test('online without a remote hash keeps the local file', () async {
      expect(await ensure('0' * 32, true, remote()), isTrue);
      expect(File(dbPath).existsSync(), isFalse);
    });
  });
}

List<int> _hexToBytes(String hex) => [
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];
