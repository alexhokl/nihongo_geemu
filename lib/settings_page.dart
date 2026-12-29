import 'package:flutter_helper/theme.dart';
import 'package:flutter_helper/ui.dart';
import 'package:material_ui/material_ui.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ThemeModeField(),
          SizedBox(height: 24),
          GitCommitField(),
        ],
      ),
    );
  }
}
