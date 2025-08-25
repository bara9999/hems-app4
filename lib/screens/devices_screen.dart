import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'add_device_screen.dart';

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  _DevicesScreenState createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  List<Map<String, dynamic>> devices = [];
  String filter = "All"; // All / On / Off
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    final prefs = await SharedPreferences.getInstance();
    String? data = prefs.getString('devices_list');

    if (data != null && data.isNotEmpty) {
      List decoded = jsonDecode(data);
      devices = decoded.map((d) => Map<String, dynamic>.from(d)).toList();
    } else {
      // 👇 أمثلة افتراضية للأجهزة
      devices = [
        {
          "name": "Air Conditioner",
          "status": true,
          "usage": 3.5,
          "icon": Icons.ac_unit.codePoint,
          "scheduleStart": "18:00",
          "scheduleEnd": "23:00",
        },
        {
          "name": "Fridge",
          "status": true,
          "usage": 1.2,
          "icon": Icons.kitchen.codePoint,
          "scheduleStart": "",
          "scheduleEnd": "",
        },
        {
          "name": "Lights",
          "status": false,
          "usage": 0.8,
          "icon": Icons.lightbulb.codePoint,
          "scheduleStart": "19:00",
          "scheduleEnd": "22:30",
        },
      ];
      await prefs.setString('devices_list', jsonEncode(devices));
    }

    setState(() => _loading = false);
  }

  Future<void> _saveDevices() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('devices_list', jsonEncode(devices));
  }

  void _toggleAll(bool turnOn) {
    setState(() {
      for (var d in devices) {
        d['status'] = turnOn;
      }
    });
    _saveDevices();
  }

  void _deleteDevice(int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Device"),
        content: Text("Are you sure you want to delete \"${devices[index]['name']}\"?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
              onPressed: () {
                setState(() {
                  devices.removeAt(index);
                });
                _saveDevices();
                Navigator.pop(context);
              },
              child: const Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  void _showDeviceDetails(Map<String, dynamic> device) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: device['status'] ? Colors.green : Colors.grey,
                    child: Icon(IconData(device['icon'], fontFamily: 'MaterialIcons'),
                        size: 32, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(device['name'],
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () {
                      Navigator.pop(context);
                      _editDevice(device);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text("Current Status: ${device['status'] ? "On" : "Off"}",
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text("Usage: ${device['usage']} kWh", style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                  "Schedule: ${device['scheduleStart'] != "" ? device['scheduleStart'] : "--"} - ${device['scheduleEnd'] != "" ? device['scheduleEnd'] : "--"}",
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.power_settings_new),
                label: Text(device['status'] ? "Turn Off" : "Turn On"),
                onPressed: () {
                  setState(() {
                    device['status'] = !device['status'];
                  });
                  _saveDevices();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: device['status'] ? Colors.red : Colors.green,
                ),
              )
            ],
          ),
        );
      },
    );
  }

  void _editDevice(Map<String, dynamic> device) async {
    int index = devices.indexOf(device);
    if (index == -1) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddDeviceScreen(
          deviceToEdit: device,
          onDeviceAdded: (editedDevice) {
            editedDevice['icon'] = (editedDevice['icon'] ?? Icons.devices).codePoint;
            setState(() {
              devices[index] = editedDevice;
            });
            _saveDevices();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> filteredDevices = devices.where((d) {
      if (filter == "On") return d["status"] == true;
      if (filter == "Off") return d["status"] == false;
      return true;
    }).toList();

    int totalDevices = devices.length;
    int onDevices = devices.where((d) => d['status'] == true).length;
    double totalUsage = devices.fold(
      0.0,
      (sum, d) => sum + (d['usage'] as num).toDouble(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text("Devices"),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) => setState(() => filter = value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: "All", child: Text("All")),
              PopupMenuItem(value: "On", child: Text("On Only")),
              PopupMenuItem(value: "Off", child: Text("Off Only")),
            ],
          ),
          IconButton(
            tooltip: "Turn All On",
            icon: const Icon(Icons.power),
            onPressed: () => _toggleAll(true),
          ),
          IconButton(
            tooltip: "Turn All Off",
            icon: const Icon(Icons.power_off),
            onPressed: () => _toggleAll(false),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // الإحصائيات
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard("Total", totalDevices.toString(), Icons.devices),
                      _buildStatCard("On", onDevices.toString(), Icons.power),
                      _buildStatCard("${totalUsage.toStringAsFixed(1)} kWh", "Usage", Icons.bolt),
                    ],
                  ),
                ),
                // قائمة الأجهزة
                Expanded(
                  child: filteredDevices.isEmpty
                      ? const Center(child: Text("No devices found."))
                      : AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          child: ListView.builder(
                            key: ValueKey<int>(filteredDevices.length),
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredDevices.length,
                            itemBuilder: (context, index) {
                              var device = filteredDevices[index];
                              return GestureDetector(
                                onTap: () => _showDeviceDetails(device),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: device['status'] ? Colors.green[50] : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 5,
                                        offset: const Offset(0, 3),
                                      )
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 28,
                                        backgroundColor:
                                            device['status'] ? Colors.green : Colors.grey,
                                        child: Icon(
                                          IconData(device['icon'], fontFamily: 'MaterialIcons'),
                                          color: Colors.white,
                                          size: 30,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(device['name'],
                                                style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold)),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: LinearProgressIndicator(
                                                    value: (device['usage'] / 5).clamp(0.0, 1.0),
                                                    backgroundColor: Colors.grey[300],
                                                    valueColor: AlwaysStoppedAnimation<Color>(
                                                      device['status']
                                                          ? Colors.green
                                                          : Colors.grey,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text("${device['usage']} kWh",
                                                    style: const TextStyle(fontSize: 12))
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              "Schedule: ${device['scheduleStart'] != "" ? device['scheduleStart'] : "--"} - ${device['scheduleEnd'] != "" ? device['scheduleEnd'] : "--"}",
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: "Delete Device",
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _deleteDevice(devices.indexOf(device)),
                                      ),
                                      Switch(
                                        value: device['status'],
                                        onChanged: (value) {
                                          setState(() {
                                            device['status'] = value;
                                          });
                                          _saveDevices();
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddDeviceScreen(
                onDeviceAdded: (newDevice) {
                  newDevice['icon'] = (newDevice['icon'] ?? Icons.devices).codePoint;
                  newDevice.putIfAbsent('scheduleStart', () => "");
                  newDevice.putIfAbsent('scheduleEnd', () => "");
                  setState(() => devices.add(newDevice));
                  _saveDevices();
                },
              ),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
        child: Column(
          children: [
            Icon(icon, size: 28, color: Colors.teal),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
// tree, read text, and verify that the values of widget properties are correct.  