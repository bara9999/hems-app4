import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:excel/excel.dart';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime selectedDate = DateTime.now();
  String selectedFilter = 'شهر';
  final List<String> filterOptions = ['أسبوع', 'شهر', 'سنة'];
  String selectedDevice = 'الكل';
  bool showLineChart = true;

  DateTime? startDate;
  DateTime? endDate;

  List<Map<String, dynamic>> dummyData = List.generate(10, (i) {
    DateTime date = DateTime.now().subtract(Duration(days: i));
    return {
      'timestamp': date,
      'usage': (5 + i * 0.5),
      'cost': (5 + i * 0.5) * 0.18,
      'device': i % 2 == 0 ? 'المكيف' : 'السخان'
    };
  }).reversed.toList();

  final List<Map<String, dynamic>> deviceData = [
    {'device': 'المكيف', 'usage': 45.0, 'color': Colors.blue},
    {'device': 'السخان', 'usage': 25.0, 'color': Colors.orange},
    {'device': 'الثلاجة', 'usage': 20.0, 'color': Colors.green},
    {'device': 'أجهزة أخرى', 'usage': 10.0, 'color': Colors.purple},
  ];

  @override
  void initState() {
    super.initState();
    _loadChartPreference();
  }

  Future<void> _loadChartPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      showLineChart = prefs.getBool('chartType') ?? true;
    });
  }

  Future<void> _saveChartPreference() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('chartType', showLineChart);
  }

  Future<void> _selectStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: endDate ?? DateTime.now(),
      locale: const Locale('ar'),
    );
    if (picked != null &&
        (endDate == null || picked.isBefore(endDate!) || picked.isAtSameMomentAs(endDate!))) {
      setState(() {
        startDate = picked;
      });
    } else if (picked != null) {
      // يمكن هنا تضيف رسالة خطأ توضح التاريخ غير صالح
    }
  }

  Future<void> _selectEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate ?? DateTime.now(),
      firstDate: startDate ?? DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('ar'),
    );
    if (picked != null &&
        (startDate == null || picked.isAfter(startDate!) || picked.isAtSameMomentAs(startDate!))) {
      setState(() {
        endDate = picked;
      });
    } else if (picked != null) {
      // يمكن هنا تضيف رسالة خطأ توضح التاريخ غير صالح
    }
  }

  void _generateAndPrintPdf(List filteredData) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Energy Usage Report - ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 10),
              pw.Table.fromTextArray(
                headers: ['Time', 'Usage (kWh)', 'Cost (SAR)'],
                data: filteredData.map((doc) {
                  final usage = doc['usage'] ?? 0.0;
                  final cost = doc['cost'] ?? 0.0;
                  final time = DateFormat('HH:mm').format(doc['timestamp']);
                  return [time, usage.toStringAsFixed(2), cost.toStringAsFixed(2)];
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  void _exportExcel(List filteredData) {
    final excel = Excel.createExcel();
    final sheet = excel['Usage Report'];
    sheet.appendRow(['Time', 'Usage (kWh)', 'Cost (SAR)']);
    for (var doc in filteredData) {
      sheet.appendRow([
        DateFormat('HH:mm').format(doc['timestamp']),
        doc['usage'],
        doc['cost']
      ]);
    }
    final fileBytes = excel.save();
    Printing.sharePdf(
        bytes: Uint8List.fromList(fileBytes!), filename: 'usage_report.xlsx');
  }

  List<FlSpot> _generateSpots(List<Map<String, dynamic>> data) =>
      List.generate(data.length, (i) => FlSpot(i.toDouble(), data[i]['usage']));

  List<BarChartGroupData> _generateBarGroups(List<Map<String, dynamic>> data) =>
      List.generate(data.length, (i) {
        return BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: data[i]['usage'],
              color: Colors.teal,
              width: 16,
              borderRadius: BorderRadius.circular(4),
            )
          ],
        );
      });

  List<PieChartSectionData> _generatePieSections() {
    double total = deviceData.fold(0.0, (sum, d) => sum + d['usage']);
    return List.generate(deviceData.length, (i) {
      final item = deviceData[i];
      final value = (item['usage'] / total) * 100;
      return PieChartSectionData(
        color: item['color'],
        value: value,
        title: "${value.toStringAsFixed(1)}%",
        radius: 50,
        titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      );
    });
  }

  void _showComparisonDialog(double current, double previous) {
    double diff = current - previous;
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('مقارنة بين الشهرين'),
              content: Text(
                  diff == 0
                      ? 'لا يوجد فرق بين الشهرين'
                      : diff > 0
                          ? 'الاستهلاك زاد بمقدار ${diff.toStringAsFixed(1)} kWh'
                          : 'الاستهلاك انخفض بمقدار ${diff.abs().toStringAsFixed(1)} kWh',
                  style: const TextStyle(fontSize: 16)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إغلاق'))
              ],
            ));
  }

  @override
  Widget build(BuildContext context) {
    // فلترة البيانات حسب الجهاز ونطاق التاريخ
    List<Map<String, dynamic>> filtered = dummyData.where((d) {
      final ts = d['timestamp'] as DateTime;
      final withinStart = startDate == null || !ts.isBefore(startDate!);
      final withinEnd = endDate == null || !ts.isAfter(endDate!);
      final matchesDevice = selectedDevice == 'الكل' || d['device'] == selectedDevice;
      return withinStart && withinEnd && matchesDevice;
    }).toList();

    double totalUsage = filtered.fold(0.0, (sum, d) => sum + d['usage']);
    double totalCost = filtered.fold(0.0, (sum, d) => sum + d['cost']);
    double avgUsage = filtered.isNotEmpty ? totalUsage / filtered.length : 0;
    double predictedNext =
        avgUsage * (selectedFilter == 'شهر' ? 30 : selectedFilter == 'أسبوع' ? 7 : 365);

    final topDevice = deviceData.reduce((a, b) => a['usage'] > b['usage'] ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('التقارير')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('اختر الفترة:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: selectedFilter,
                items: filterOptions
                    .map<DropdownMenuItem<String>>(
                        (e) => DropdownMenuItem<String>(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selectedFilter = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('اختر الجهاز:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: selectedDevice,
                items: ['الكل', ...deviceData.map((d) => d['device'] as String)]
                    .map<DropdownMenuItem<String>>(
                        (e) => DropdownMenuItem<String>(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selectedDevice = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // أزرار اختيار نطاق التاريخ
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _selectStartDate,
                  child: Text(startDate == null
                      ? 'اختر تاريخ البداية'
                      : 'من: ${DateFormat('yyyy-MM-dd').format(startDate!)}'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton(
                  onPressed: _selectEndDate,
                  child: Text(endDate == null
                      ? 'اختر تاريخ النهاية'
                      : 'إلى: ${DateFormat('yyyy-MM-dd').format(endDate!)}'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Text("إجمالي الاستهلاك: ${totalUsage.toStringAsFixed(2)} kWh",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text("إجمالي التكلفة: ${totalCost.toStringAsFixed(2)} ريال",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text("المتوسط اليومي: ${avgUsage.toStringAsFixed(2)} kWh"),
                Text("التوقع القادم: ${predictedNext.toStringAsFixed(2)} kWh",
                    style: const TextStyle(color: Colors.orange)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("مخطط استهلاك الطاقة",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.show_chart,
                        color: showLineChart ? Colors.teal : Colors.grey),
                    onPressed: () {
                      setState(() {
                        showLineChart = true;
                      });
                      _saveChartPreference();
                    },
                    tooltip: "عرض خطي",
                  ),
                  IconButton(
                    icon: Icon(Icons.bar_chart,
                        color: !showLineChart ? Colors.teal : Colors.grey),
                    onPressed: () {
                      setState(() {
                        showLineChart = false;
                      });
                      _saveChartPreference();
                    },
                    tooltip: "عرض أعمدة",
                  ),
                  IconButton(
                      icon: const Icon(Icons.compare_arrows, color: Colors.orange),
                      tooltip: "مقارنة شهرين",
                      onPressed: () => _showComparisonDialog(80, 70))
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 250,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: showLineChart
                  ? LineChart(LineChartData(
                      lineBarsData: [
                        LineChartBarData(
                          spots: _generateSpots(filtered),
                          isCurved: true,
                          barWidth: 3,
                          gradient: const LinearGradient(
                            colors: [Colors.teal, Colors.lightBlueAccent],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          belowBarData: BarAreaData(show: true),
                          dotData: FlDotData(show: true),
                        ),
                        LineChartBarData(
                          spots: _generateSpots(filtered)
                              .map((s) => FlSpot(s.x, s.y * 1.05))
                              .toList(),
                          isCurved: true,
                          color: Colors.redAccent,
                          dashArray: [5, 5],
                          barWidth: 2,
                        )
                      ],
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= 0 &&
                                  value.toInt() < filtered.length) {
                                final date = filtered[value.toInt()]['timestamp']
                                    as DateTime;
                                return Text(DateFormat('d/M').format(date),
                                    style: const TextStyle(fontSize: 10));
                              }
                              return const Text('');
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(show: false),
                    ))
                  : BarChart(BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: filtered.isNotEmpty
                          ? filtered.map((e) => e['usage'] as double).reduce((a, b) => a > b ? a : b) + 2
                          : 10,
                      barGroups: _generateBarGroups(filtered),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() >= 0 &&
                                  value.toInt() < filtered.length) {
                                final date = filtered[value.toInt()]['timestamp']
                                    as DateTime;
                                return Text(DateFormat('d/M').format(date),
                                    style: const TextStyle(fontSize: 10));
                              }
                              return const Text('');
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(show: false),
                    )),
            ),
          ),
          const SizedBox(height: 24),
          const Text("نسب استهلاك الأجهزة",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(
            height: 200,
            child: PieChart(PieChartData(
              sections: _generatePieSections(),
              centerSpaceRadius: 40,
              sectionsSpace: 4,
            )),
          ),
          ...deviceData.map((d) => ListTile(
                leading: Icon(Icons.devices, color: d['color']),
                title: Text("${d['device']} - ${d['usage']} kWh"),
              )),
          Card(
            color: Colors.teal.withOpacity(0.1),
            child: ListTile(
              leading: const Icon(Icons.star, color: Colors.teal),
              title: Text("الجهاز الأعلى استهلاكًا: ${topDevice['device']}"),
              subtitle: Text("الاستهلاك: ${topDevice['usage'].toStringAsFixed(2)} kWh"),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('📅 ${DateFormat('yyyy-MM-dd').format(selectedDate)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Row(children: [
                IconButton(
                  onPressed: () => _generateAndPrintPdf(filtered),
                  icon: const Icon(Icons.picture_as_pdf, color: Colors.red),
                  tooltip: "تصدير PDF",
                ),
                IconButton(
                  onPressed: () => _exportExcel(filtered),
                  icon: const Icon(Icons.grid_on, color: Colors.green),
                  tooltip: "تصدير Excel",
                ),
              ]),
            ],
          ),
        ]),
      ),
    );
  }
}


