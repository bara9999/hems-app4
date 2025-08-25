import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double todayUsage = 7.5;
  double yesterdayUsage = 8.2;
  double todayCost = 0.0;
  double savingPercent = 0.0;

  double monthlyGoal = 150.0;
  double currentMonthUsage = 108.5;

  String selectedPeriod = 'أسبوع';
  List<String> periods = ['أسبوع', 'شهر'];

  String selectedChartType = 'Line';
  List<String> chartTypes = ['Line', 'Bar'];

  List<FlSpot> weeklySpots = [
    FlSpot(0, 7),
    FlSpot(1, 6),
    FlSpot(2, 8),
    FlSpot(3, 5),
    FlSpot(4, 7.5),
    FlSpot(5, 6.2),
    FlSpot(6, 7),
  ];

  List<FlSpot> monthlySpots = [
    FlSpot(0, 7),
    FlSpot(1, 6),
    FlSpot(2, 8),
    FlSpot(3, 9),
    FlSpot(4, 7),
    FlSpot(5, 8.5),
    FlSpot(6, 9),
    FlSpot(7, 8),
    FlSpot(8, 7.5),
    FlSpot(9, 6.8),
    FlSpot(10, 7.2),
    FlSpot(11, 7.9),
  ];

  @override
  void initState() {
    super.initState();
    _recalculateValues();
  }

  void _recalculateValues() {
    savingPercent = ((yesterdayUsage - todayUsage) / yesterdayUsage) * 100;
    todayCost = todayUsage * 0.18;
  }

  Widget buildChart() {
    List<FlSpot> spots = selectedPeriod == 'أسبوع' ? weeklySpots : monthlySpots;

    if (selectedChartType == 'Line') {
      return LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              barWidth: 3,
              color: Colors.teal,
              dotData: FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.teal.withOpacity(0.3),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              tooltipBgColor: Colors.black87,
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  return LineTooltipItem(
                    '${spot.y.toStringAsFixed(1)} kWh',
                    const TextStyle(color: Colors.white),
                  );
                }).toList();
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (selectedPeriod == 'أسبوع') {
                    const days = ['سبت', 'أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];
                    if (value.toInt() >= 0 && value.toInt() < days.length) {
                      return Text(days[value.toInt()], style: const TextStyle(fontSize: 10));
                    }
                  } else {
                    return Text((value.toInt() + 1).toString(), style: const TextStyle(fontSize: 10));
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
        ),
      );
    } else {
      return BarChart(
        BarChartData(
          barGroups: spots
              .map((e) {
                Color barColor;
                if (e.y > 8) {
                  barColor = Colors.red;
                } else if (e.y > 6) {
                  barColor = Colors.orange;
                } else {
                  barColor = Colors.teal;
                }
                return BarChartGroupData(x: e.x.toInt(), barRods: [
                  BarChartRodData(toY: e.y, color: barColor, width: 12)
                ]);
              })
              .toList(),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              tooltipBgColor: Colors.black87,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.toStringAsFixed(1)} kWh',
                  const TextStyle(color: Colors.white),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (selectedPeriod == 'أسبوع') {
                    const days = ['سبت', 'أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];
                    if (value.toInt() >= 0 && value.toInt() < days.length) {
                      return Text(days[value.toInt()], style: const TextStyle(fontSize: 10));
                    }
                  } else {
                    return Text((value.toInt() + 1).toString(), style: const TextStyle(fontSize: 10));
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
        ),
      );
    }
  }

  int getDaysLeftInMonth() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0);
    return lastDay.difference(now).inDays;
  }

  double get averageWeeklyUsage {
    final sum = weeklySpots.fold<double>(0, (prev, e) => prev + e.y);
    return sum / weeklySpots.length;
  }

  double get averageMonthlyUsage {
    final sum = monthlySpots.fold<double>(0, (prev, e) => prev + e.y);
    return sum / monthlySpots.length;
  }

  void showGoalEditDialog() {
    final controller = TextEditingController(text: monthlyGoal.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تعديل الهدف الشهري"),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: "الهدف (ريال)"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("إلغاء"),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                monthlyGoal = double.tryParse(controller.text) ?? monthlyGoal;
              });
              Navigator.pop(context);
            },
            child: const Text("حفظ"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = (currentMonthUsage / monthlyGoal).clamp(0.0, 1.0);
    final daysLeft = getDaysLeftInMonth();

    String recommendation = "👍 استهلاكك اليوم ممتاز، استمر!";
    Color recommendationColor = Colors.green;

    if (todayUsage > 10) {
      recommendation = "⚠️ استهلاكك مرتفع اليوم! حاول إطفاء بعض الأجهزة.";
      recommendationColor = Colors.red;
    } else if (todayUsage > 8) {
      recommendation = "💡 ضبط المكيف على 23° يوفر حتى 22% من الطاقة.";
      recommendationColor = Colors.orange;
    }

    bool isNearGoal = progress >= 0.9 && progress < 1;

    return Scaffold(
      appBar: AppBar(title: const Text("Dashboard")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isNearGoal)
              Card(
                color: Colors.red[100],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: const [
                      Icon(Icons.warning, color: Colors.red),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "⚠️ أنت قريب من تجاوز الهدف الشهري! يرجى الانتباه لاستهلاكك.",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: Colors.lightGreen[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text("🎯 الهدف الشهري: ${monthlyGoal.toStringAsFixed(0)} ريال",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text("💰 تم استهلاك: ${currentMonthUsage.toStringAsFixed(1)} ريال",
                        style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 8),
                    Text("📅 الأيام المتبقية: $daysLeft يوم", style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      color: progress >= 1 ? Colors.red : Colors.teal,
                      backgroundColor: Colors.grey[300],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: showGoalEditDialog,
                      icon: const Icon(Icons.edit),
                      label: const Text("تعديل الهدف"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    )
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: isDark ? Colors.grey[800] : Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("استهلاك اليوم",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text("$todayUsage kWh", style: const TextStyle(fontSize: 24, color: Colors.teal)),
                    const SizedBox(height: 6),
                    Text("التكلفة: ${todayCost.toStringAsFixed(2)} ريال",
                        style: const TextStyle(fontSize: 14, color: Colors.black54)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: isDark ? Colors.grey[800] : Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("مقارنة مع الأمس",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text("$yesterdayUsage kWh", style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          savingPercent >= 0 ? Icons.arrow_downward : Icons.arrow_upward,
                          color: savingPercent >= 0 ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          savingPercent >= 0
                              ? "توفير: ${savingPercent.toStringAsFixed(1)}%"
                              : "زيادة: ${savingPercent.abs().toStringAsFixed(1)}%",
                          style: TextStyle(
                            fontSize: 16,
                            color: savingPercent >= 0 ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: recommendationColor.withOpacity(0.2),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  recommendation,
                  style: TextStyle(fontSize: 16, color: recommendationColor),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
              color: isDark ? Colors.grey[800] : Colors.cyan[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("متوسط استهلاك الأسبوع",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text("${averageWeeklyUsage.toStringAsFixed(1)} kWh",
                        style: const TextStyle(fontSize: 24, color: Colors.teal)),
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),
                    const Text("متوسط استهلاك الشهر",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text("${averageMonthlyUsage.toStringAsFixed(1)} kWh",
                        style: const TextStyle(fontSize: 24, color: Colors.teal)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButton<String>(
              value: selectedPeriod,
              items: periods.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
              onChanged: (value) => setState(() => selectedPeriod = value!),
            ),
            DropdownButton<String>(
              value: selectedChartType,
              items: chartTypes
                  .map((type) => DropdownMenuItem(
                      value: type, child: Text(type == 'Line' ? 'رسم خطي' : 'رسم أعمدة')))
                  .toList(),
              onChanged: (value) => setState(() => selectedChartType = value!),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 250,
              child: buildChart(),
            ),
          ],
        ),
      ),
    );
  }
}

  