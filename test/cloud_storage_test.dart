import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nihongo_geemu/cloud_storage.dart';
import 'package:path/path.dart' as p;

void main() {
  group('getMD5HashFromBucket', () {
    test('requests the object metadata and returns the hash as hex', () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response(
          json.encode({
            'md5Hash': base64.encode([0x01, 0xab, 0xff]),
          }),
          200,
        );
      });

      final hash = await getMD5HashFromBucket('bucket', 'a.db', client: client);

      expect(hash, '01abff');
      expect(
        requested.toString(),
        'https://storage.googleapis.com/storage/v1/b/bucket/o/a.db'
        '?fields=md5Hash',
      );
    });

    test('returns null when the metadata has no hash', () async {
      final client = MockClient((_) async => http.Response('{}', 200));

      expect(
        await getMD5HashFromBucket('bucket', 'a.db', client: client),
        isNull,
      );
    });

    test('throws on a non-200 response', () async {
      final client = MockClient((_) async => http.Response('nope', 404));

      expect(
        getMD5HashFromBucket('bucket', 'a.db', client: client),
        throwsA(
          isA<Exception>().having((e) => '$e', 'message', contains('404')),
        ),
      );
    });
  });

  group('downloadFile', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('cloud_storage'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('writes the object to a new file, creating directories', () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response.bytes([1, 2, 3], 200);
      });
      final localPath = p.join(dir.path, 'nested', 'a.db');

      await downloadFile('bucket', 'a.db', localPath, client: client);

      expect(File(localPath).readAsBytesSync(), [1, 2, 3]);
      expect(
        requested.toString(),
        'https://storage.googleapis.com/bucket/a.db',
      );
    });

    test('overwrites an existing file', () async {
      final localPath = p.join(dir.path, 'a.db');
      File(localPath).writeAsBytesSync([9, 9, 9, 9]);
      final client = MockClient((_) async => http.Response.bytes([4], 200));

      await downloadFile('bucket', 'a.db', localPath, client: client);

      expect(File(localPath).readAsBytesSync(), [4]);
    });

    test('throws on a non-200 response and writes nothing', () async {
      final localPath = p.join(dir.path, 'a.db');
      final client = MockClient((_) async => http.Response('', 500));

      await expectLater(
        downloadFile('bucket', 'a.db', localPath, client: client),
        throwsException,
      );
      expect(File(localPath).existsSync(), isFalse);
    });
  });

  group('hasConnection', () {
    test('is true when the host resolves', () async {
      String? host;
      final result = await hasConnection(
        lookup: (h) async {
          host = h;
          return [InternetAddress('127.0.0.1')];
        },
      );

      expect(result, isTrue);
      expect(host, 'storage.googleapis.com');
    });

    test('is false when the lookup returns nothing', () async {
      expect(await hasConnection(lookup: (_) async => []), isFalse);
    });

    test('is false when the lookup fails', () async {
      expect(
        await hasConnection(
          lookup: (_) async => throw const SocketException('offline'),
        ),
        isFalse,
      );
    });
  });
}
