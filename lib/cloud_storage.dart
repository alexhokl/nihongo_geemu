import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// Returns the MD5 hash (hex) of an object in a public GCS bucket.
///
/// [client] defaults to the top-level `http.get`; tests pass a fake.
Future<String?> getMD5HashFromBucket(
  String bucketName,
  String bucketPath, {
  http.Client? client,
}) async {
  final url =
      'https://storage.googleapis.com/storage/v1/b/$bucketName/o/$bucketPath?fields=md5Hash';

  final response = await _get(Uri.parse(url), client);

  if (response.statusCode != 200) {
    throw Exception(
      'Failed to load metadata from GCP Cloud Storage: ${response.statusCode}',
    );
  }

  final data = json.decode(response.body);
  final md5Hash = data['md5Hash'];
  if (md5Hash == null) {
    return null;
  }

  // decode base64 string
  final bytes = base64.decode(md5Hash);
  // convert bytes to hex string
  final hexString = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return hexString;
}

/// Downloads an object of a public GCS bucket to [localPath].
///
/// [client] defaults to the top-level `http.get`; tests pass a fake.
Future<void> downloadFile(
  String bucketName,
  String bucketPath,
  String localPath, {
  http.Client? client,
}) async {
  final url = 'https://storage.googleapis.com/$bucketName/$bucketPath';

  final response = await _get(Uri.parse(url), client);

  if (response.statusCode != 200) {
    throw Exception(
      'Failed to download file from GCP Cloud Storage: ${response.statusCode}',
    );
  }

  if (!File(localPath).existsSync()) {
    File(localPath).createSync(recursive: true);
  }

  File(localPath).writeAsBytesSync(response.bodyBytes);
}

/// Whether `storage.googleapis.com` resolves.
///
/// [lookup] defaults to [InternetAddress.lookup]; tests pass a fake.
Future<bool> hasConnection({
  Future<List<InternetAddress>> Function(String host) lookup =
      InternetAddress.lookup,
}) async {
  try {
    final result = await lookup('storage.googleapis.com');
    return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
  } on SocketException catch (_) {
    return false;
  }
}

Future<http.Response> _get(Uri uri, http.Client? client) {
  return client == null ? http.get(uri) : client.get(uri);
}
