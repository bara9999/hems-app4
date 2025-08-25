import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  final Function(bool) toggleDarkMode;
  final bool isDarkMode;

  const SettingsScreen({
    super.key,
    required this.toggleDarkMode,
    required this.isDarkMode,
  });

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true; // قيمة افتراضية
  late bool darkModeEnabled;
  String selectedLanguage = 'English';

  @override
  void initState() {
    super.initState();
    darkModeEnabled = widget.isDarkMode;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      selectedLanguage = prefs.getString('language') ?? 'English';
    });
  }

  Future<void> _saveNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', value);
  }

  Future<void> _saveLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text("General",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          SwitchListTile(
            title: const Text("Enable Notifications"),
            value: notificationsEnabled,
            onChanged: (value) {
              setState(() {
                notificationsEnabled = value;
              });
              _saveNotificationsEnabled(value);
              // لاحقًا تقدر تربطها بـ notifications حقيقية
            },
          ),
          SwitchListTile(
            title: const Text("Dark Mode"),
            value: darkModeEnabled,
            onChanged: (value) {
              setState(() {
                darkModeEnabled = value;
              });
              widget.toggleDarkMode(value);
            },
          ),
          const Divider(height: 32),
          const Text("Language",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ListTile(
            title: const Text("Select Language"),
            subtitle: Text(selectedLanguage),
            leading: const Icon(Icons.language),
            onTap: () async {
              final lang = await showDialog<String>(
                context: context,
                builder: (context) => SimpleDialog(
                  title: const Text('Select Language'),
                  children: [
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 'English'),
                      child: const Text('English'),
                    ),
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 'Arabic'),
                      child: const Text('Arabic'),
                    ),
                  ],
                ),
              );
              if (lang != null && lang != selectedLanguage) {
                setState(() {
                  selectedLanguage = lang;
                });
                _saveLanguage(lang);
                // لاحقًا ممكن تضيف دعم ترجمة كامل
              }
            },
          ),
          const Divider(height: 32),
          ListTile(
            title: const Text("Logout"),
            leading: const Icon(Icons.logout),
            onTap: () {
              // مجرد ديمو
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Logout clicked (demo)!")),
              );
            },
          ),
        ],
      ),
    );
  }
}
// This is a basic Flutter widget test.
//  To perform an interaction with a widget in your test, use the WidgetTester  // utility in the flutter_test package. For example, you can send tap and scroll