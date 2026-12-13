import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/question.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
const urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

/// Vocabulary used across the tests.
const sampleEntries = [
  Entry(
    kanji: '猫',
    kana: 'ねこ',
    english: ['cat'],
    labels: ['N5', 'nouns'],
    linkedKanji: '',
  ),
  Entry(
    kanji: '犬',
    kana: 'いぬ',
    english: ['dog'],
    labels: ['N5', 'nouns'],
    linkedKanji: '',
  ),
  Entry(
    kanji: '本',
    kana: 'ほん',
    english: ['book'],
    labels: ['N4', 'nouns'],
    linkedKanji: '',
  ),
  Entry(
    kanji: '開く',
    kana: 'あく',
    english: ['to open (intransitive)'],
    labels: ['N4', 'verb pairs'],
    linkedKanji: '',
  ),
  Entry(
    kanji: '開ける',
    kana: 'あける',
    english: ['to open (transitive)'],
    labels: ['N4', 'transitive'],
    linkedKanji: '開く',
  ),
  Entry(
    kanji: '',
    kana: 'きれい',
    english: ['pretty'],
    labels: ['N1', 'adjectives'],
    linkedKanji: '',
  ),
];

/// Builds a [Question] from [entry], optionally with a verb-pair [subEntry].
Question questionOf(Entry entry, {Entry? subEntry}) {
  return Question(
    kanji: entry.kanji,
    kana: entry.kana,
    english: entry.english,
    labels: entry.labels,
    linkedKanji: entry.linkedKanji,
  )..subEntry = subEntry;
}

/// Makes `getApplicationDocumentsDirectory` return [dir].
void mockDocumentsDirectory(Directory dir) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(pathProviderChannel, (call) async => dir.path);
}

/// Records the URLs passed to `launchUrl` in [launched].
void mockUrlLauncher(List<String> launched) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(urlLauncherChannel, (call) async {
        final args = call.arguments as Map<Object?, Object?>;
        launched.add(args['url']! as String);
        return true;
      });
}

/// Makes `launchUrl` fail with a [PlatformException].
void mockUrlLauncherFailure() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(urlLauncherChannel, (call) async {
        throw PlatformException(code: 'unavailable');
      });
}

/// Removes the platform channel mocks set by this file.
void clearChannelMocks() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(pathProviderChannel, null);
  messenger.setMockMethodCallHandler(urlLauncherChannel, null);
}

/// The path `getDatabaseLocalPath` resolves to under [documentsDir].
String databasePathIn(Directory documentsDir) =>
    p.join(documentsDir.path, 'databases', 'vocab.db');

/// Writes a vocabulary database with [entries] to [path].
Future<void> createVocabDatabase(
  String path, [
  List<Entry> entries = sampleEntries,
]) async {
  sqfliteFfiInit();
  await Directory(p.dirname(path)).create(recursive: true);
  final db = await databaseFactoryFfi.openDatabase(path);
  await db.execute(
    'CREATE TABLE entries (kanji TEXT, kana TEXT, english TEXT, '
    'labels TEXT, linked_kanji TEXT)',
  );
  for (final entry in entries) {
    await db.insert('entries', {
      'kanji': entry.kanji,
      'kana': entry.kana,
      'english': json.encode(entry.english),
      'labels': json.encode(entry.labels),
      'linked_kanji': entry.linkedKanji,
    });
  }
  await db.close();
}
