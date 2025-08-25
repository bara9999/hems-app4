import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddDeviceScreen extends StatefulWidget {
  final Function(Map<String, dynamic>) onDeviceAdded;
  final Map<String, dynamic>? deviceToEdit;

  const AddDeviceScreen({
    super.key,
    required this.onDeviceAdded,
    this.deviceToEdit,
  });

  @override
  State<AddDeviceScreen> createState() => _AddDeviceScreenState();
}

class _AddDeviceScreenState extends State<AddDeviceScreen> {
  final _nameController = TextEditingController();
  double _usage = 1.0;
  bool status = false;
  IconData selectedIcon = Icons.devices;
  String selectedType = 'Other';

  TimeOfDay? _scheduleStart;
  TimeOfDay? _scheduleEnd;

  final List<Map<String, dynamic>> iconOptions = [
    {"label": "Air Conditioner", "icon": Icons.ac_unit},
    {"label": "Water Heater", "icon": Icons.water},
    {"label": "Washer", "icon": Icons.local_laundry_service},
    {"label": "Lights", "icon": Icons.lightbulb},
    {"label": "Fridge", "icon": Icons.kitchen},
    {"label": "Other", "icon": Icons.devices},
  ];

  @override
  void initState() {
    super.initState();

    if (widget.deviceToEdit != null) {
      var d = widget.deviceToEdit!;
      _nameController.text = d['name'] ?? '';
      _usage = (d['usage'] ?? 1.0).toDouble();
      status = d['status'] ?? false;

      int iconCode = d['icon'] ?? Icons.devices.codePoint;
      selectedIcon = IconData(iconCode, fontFamily: 'MaterialIcons');

      selectedType = iconOptions.firstWhere(
        (e) => e['icon'].codePoint == iconCode,
        orElse: () => {"label": "Other"},
      )['label'];

      String startStr = d['scheduleStart'] ?? "";
      String endStr = d['scheduleEnd'] ?? "";

      if (startStr.isNotEmpty) _scheduleStart = _parseTime(startStr);
      if (endStr.isNotEmpty) _scheduleEnd = _parseTime(endStr);
    }
  }

  TimeOfDay? _parseTime(String str) {
    try {
      var parts = str.split(":");
      if (parts.length == 2) {
        int h = int.parse(parts[0]);
        int m = int.parse(parts[1]);
        return TimeOfDay(hour: h, minute: m);
      }
    } catch (_) {}
    return null;
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return "";
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return "$hour:$minute";
  }

  Future<void> _pickTime({required bool isStart}) async {
    TimeOfDay initialTime = isStart
        ? (_scheduleStart ?? TimeOfDay(hour: 18, minute: 0))
        : (_scheduleEnd ?? TimeOfDay(hour: 22, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _scheduleStart = picked;
        } else {
          _scheduleEnd = picked;
        }
      });
    }
  }

  Future<void> _saveDeviceToPrefs(Map<String, dynamic> device) async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString('devices_list');
    List devices = data != null ? jsonDecode(data) : [];
    devices.add(device);
    await prefs.setString('devices_list', jsonEncode(devices));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.deviceToEdit != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? "Edit Device" : "Add Device")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: selectedType,
              items: iconOptions
                  .map((e) => DropdownMenuItem<String>(
                        value: e['label'] as String,
                        child: Text(e['label'] as String),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedType = value!;
                  selectedIcon = iconOptions
                      .firstWhere((icon) => icon['label'] == value)['icon'];
                  _nameController.text = value;
                });
              },
              decoration: const InputDecoration(
                labelText: "Device Type",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: "Device Name",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Estimated Usage (kWh)",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                Slider(
                  value: _usage,
                  min: 0.5,
                  max: 10,
                  divisions: 95,
                  label: "${_usage.toStringAsFixed(1)} kWh",
                  activeColor: Colors.teal,
                  onChanged: (val) => setState(() => _usage = val),
                ),
                Text("Current: ${_usage.toStringAsFixed(1)} kWh",
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text("Status (On/Off)"),
              value: status,
              onChanged: (value) => setState(() => status = value),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(isStart: true),
                    child: Text(_scheduleStart == null
                        ? "Select Schedule Start"
                        : "Start: ${_formatTimeOfDay(_scheduleStart)}"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(isStart: false),
                    child: Text(_scheduleEnd == null
                        ? "Select Schedule End"
                        : "End: ${_formatTimeOfDay(_scheduleEnd)}"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.teal.withOpacity(0.2),
              child: Icon(selectedIcon, size: 36, color: Colors.teal),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: Icon(isEditing ? Icons.save : Icons.add),
              label: Text(isEditing ? "Save Device" : "Add Device"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              onPressed: () async {
                if (_nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please enter device name")),
                  );
                  return;
                }

                final newDevice = {
                  "name": _nameController.text,
                  "status": status,
                  "usage": _usage,
                  "icon": selectedIcon.codePoint, // ✅ تخزين كـ codePoint
                  "scheduleStart": _formatTimeOfDay(_scheduleStart),
                  "scheduleEnd": _formatTimeOfDay(_scheduleEnd),
                };

                widget.onDeviceAdded(newDevice);

                if (!isEditing) {
                  await _saveDeviceToPrefs(newDevice);
                }

                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll  