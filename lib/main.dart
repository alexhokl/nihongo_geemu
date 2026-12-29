import 'package:material_ui/material_ui.dart';
import 'package:flutter_helper/theme.dart';
import 'package:flutter_helper/ui.dart';
import 'package:http/http.dart' as http;
import 'package:nihongo_geemu/cloud_storage.dart';
import 'package:nihongo_geemu/data_operations.dart';
import 'package:nihongo_geemu/database_operation.dart';
import 'package:nihongo_geemu/entry.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/local_storage.dart';
import 'package:nihongo_geemu/question.dart';
import 'package:nihongo_geemu/settings_page.dart';
import 'package:nihongo_geemu/widgets/button.dart';
import 'package:nihongo_geemu/widgets/route.dart';
import 'package:nihongo_geemu/widgets/snack_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Loaded before the first frame, so the app never flashes the wrong theme.
  runApp(NihongoGeemu(initialThemeMode: await loadThemeMode()));
}

class NihongoGeemu extends StatelessWidget {
  const NihongoGeemu({
    super.key,
    this.initialThemeMode = ThemeMode.system,
    this.checkConnection = hasConnection,
    this.httpClient,
  });

  /// Checks whether the question database can be downloaded.
  final Future<bool> Function() checkConnection;

  /// HTTP client for cloud storage; `null` uses the default `http` client.
  final http.Client? httpClient;

  /// The theme mode to start with, as stored by the settings page.
  final ThemeMode initialThemeMode;

  static final _themes = themesFromSeed(Colors.teal);

  @override
  Widget build(BuildContext context) {
    const title = '日本語ゲーム';
    return ThemeModeScope(
      initialMode: initialThemeMode,
      builder: (context, mode) => MaterialApp(
        title: title,
        home: GameHomePage(
          title: title,
          checkConnection: checkConnection,
          httpClient: httpClient,
        ),
        theme: _themes.light,
        darkTheme: _themes.dark,
        themeMode: mode,
      ),
    );
  }
}

class GameHomePage extends StatefulWidget {
  const GameHomePage({
    super.key,
    required this.title,
    this.checkConnection = hasConnection,
    this.httpClient,
  });

  final String title;

  /// Checks whether the question database can be downloaded.
  final Future<bool> Function() checkConnection;

  /// HTTP client for cloud storage; `null` uses the default `http` client.
  final http.Client? httpClient;

  @override
  State<GameHomePage> createState() => _GameHomePageState();
}

class _GameHomePageState extends State<GameHomePage> {
  static const possibleLevels = ['N5', 'N4', 'N3', 'N2', 'N1', 'N0'];
  List<Entry> entries = [];
  List<String> labels = [];
  List<String> levels = [];
  String selectedLevel = 'N5';
  String selectedLabel = 'nouns';
  bool studyMode = false;

  @override
  void initState() {
    super.initState();
    _setDatabase();
  }

  Future<void> _setDatabase() async {
    final databaseLocalPath = await getDatabaseLocalPath();
    final localDbMD5Hash = await getMD5HashFromLocalFile(databaseLocalPath);
    final hasWiFi = await widget.checkConnection();
    final hasDatabaseFile = await ensureDatabaseFile(
      databaseLocalPath,
      localDbMD5Hash,
      hasWiFi,
      'alexhokl_public',
      'japanese_vocab.db',
      client: widget.httpClient,
    );

    await _loadEntries(hasDatabaseFile, localDbMD5Hash, hasWiFi);
  }

  Future<void> _loadEntries(
    bool hasDatabaseFile,
    String? localDbMD5Hash,
    bool hasWiFi,
  ) async {
    final List<Entry> loadedEntries = hasDatabaseFile
        ? await getAllEntries()
        : [];

    final loadedLevels = getLevelsFromEntries(possibleLevels, loadedEntries);
    final loadedLabels = getLabelFromEntries(possibleLevels, loadedEntries);

    setState(() {
      if (localDbMD5Hash == null && !hasWiFi) {
        noInternetConnectinoSnackBar(context);
      } else if (!hasWiFi) {
        workingOfflineSnackBar(context);
      }
      entries = loadedEntries;
      levels = loadedLevels;
      labels = loadedLabels;
    });
  }

  List<String> getLevelsFromEntries(
    List<String> possibleLevels,
    List<Entry> entries,
  ) {
    final list = entries
        .map((entry) => entry.labels)
        .expand((element) => element)
        .toSet()
        .where((element) => possibleLevels.contains(element))
        .toList();

    return list..sort((a, b) => b.compareTo(a));
  }

  List<String> getLabelFromEntries(
    List<String> possibleLevels,
    List<Entry> entries,
  ) {
    return entries
        .map((entry) => entry.labels)
        .expand((element) => element)
        .where((element) => !possibleLevels.contains(element))
        .toSet()
        .toList()
      ..sort();
  }

  void _onStartGame() {
    final isVerbPairs = selectedLabel.contains('verb pairs');
    final questions = isVerbPairs
        ? getQuestionsByVerbPairs(entries, selectedLevel, selectedLabel)
        : getEntriesByLabel(entries, [selectedLevel, selectedLabel])
              .map(
                (entry) => Question(
                  kanji: entry.kanji,
                  kana: entry.kana,
                  english: entry.english,
                  labels: entry.labels,
                  linkedKanji: entry.linkedKanji,
                ),
              )
              .toList();
    if (questions.isEmpty) {
      noQuestionsFoundSnackBar(context);
      return;
    }

    final gameState = GameState(
      questions: questions,
      level: selectedLevel,
      label: selectedLabel,
      studyMode: studyMode,
    );
    Navigator.of(context).push(createRoute(gameState));
  }

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Scaffold(
        appBar: _buildAppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: _buildAppBar(),
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      Text('JLPT Level'),
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        alignment: WrapAlignment.center,
                        children: levels
                            .sublist(0, (levels.length / 2).ceil())
                            .map(
                              (level) => ChoiceChip(
                                label: Text(level),
                                selected: selectedLevel == level,
                                onSelected: (bool selected) {
                                  if (selected) {
                                    setState(() {
                                      selectedLevel = level;
                                    });
                                  }
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8.0),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 8.0,
                        alignment: WrapAlignment.center,
                        children: levels
                            .sublist((levels.length / 2).ceil())
                            .map(
                              (level) => ChoiceChip(
                                label: Text(level),
                                selected: selectedLevel == level,
                                onSelected: (bool selected) {
                                  if (selected) {
                                    setState(() {
                                      selectedLevel = level;
                                    });
                                  }
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: getLabelDropdownButton(labels),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: SwitchListTile(
                    title: const Text('Study mode (flashcards)'),
                    value: studyMode,
                    onChanged: (bool value) {
                      setState(() {
                        studyMode = value;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: const GitCommitFooter(),
          ),
        ],
      ),
      floatingActionButton: getButtonStack([
        FloatingActionButton(
          onPressed: _onStartGame,
          tooltip: 'start game',
          child: const Icon(Icons.play_arrow),
        ),
      ]),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      title: Text(widget.title),
      actions: [
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: 'settings',
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
        ),
      ],
    );
  }

  DropdownButton<String> getLabelDropdownButton(List<String> labels) {
    return DropdownButton<String>(
      value: selectedLabel,
      onChanged: (String? newValue) {
        setState(() {
          selectedLabel = newValue!;
        });
      },
      items: labels.map<DropdownMenuItem<String>>((String value) {
        return DropdownMenuItem<String>(value: value, child: Text(value));
      }).toList(),
    );
  }
}
