import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen>
    with SingleTickerProviderStateMixin {
  String selectedCategory = 'الكل';
  Map<String, bool> appliedStatus = {};
  late AnimationController _animationController;

  final List<String> categories = [
    'الكل',
    'تكييف',
    'سخانات',
    'ثلاجات',
    'أجهزة أخرى',
  ];

  final List<Map<String, String>> suggestions = [
    {
      'id': 'ac_23',
      'category': 'تكييف',
      'title': 'اضبط المكيف على 23°',
      'savings': '22.3%',
      'note': 'وفر حتى 5.5 ميغاواط سنويًا',
    },
    {
      'id': 'heater_schedule',
      'category': 'سخانات',
      'title': 'جدولة سخان الماء',
      'savings': '25%',
      'note': 'استخدم مؤقت الإيقاف التلقائي',
    },
    {
      'id': 'ac_cleaning',
      'category': 'تكييف',
      'title': 'نظف المكيف بانتظام',
      'savings': '55%',
      'note': 'الفلاتر النظيفة تقلل الحمل الكهربائي',
    },
    {
      'id': 'standby_devices',
      'category': 'أجهزة أخرى',
      'title': 'افصل الأجهزة في وضع الاستعداد',
      'savings': '1.4%',
      'note': 'تأثير تراكمي على الفاتورة',
    },
    {
      'id': 'fridge_freeze',
      'category': 'ثلاجات',
      'title': 'قلل استخدام التجميد السريع',
      'savings': '8%',
      'note': 'يستهلك طاقة أعلى من الوضع الطبيعي',
    },
  ];

  List<Map<String, String>> get filteredSuggestions {
    if (selectedCategory == 'الكل') return suggestions;
    return suggestions.where((s) => s['category'] == selectedCategory).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadAppliedStatus();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadAppliedStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, bool> loadedStatus = {};
    for (var s in suggestions) {
      final id = s['id']!;
      final applied = prefs.getBool(id) ?? false;
      loadedStatus[id] = applied;
    }
    setState(() {
      appliedStatus = loadedStatus;
    });
  }

  Future<void> _toggleApplied(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = appliedStatus[id] ?? false;
    await prefs.setBool(id, !current);
    setState(() {
      appliedStatus[id] = !current;
    });
    _animationController.forward(from: 0);
  }

  String calculateSavingInSAR(String savingPercent) {
    try {
      final percent = double.parse(savingPercent.replaceAll('%', '')) / 100;
      const double monthlyConsumption = 200;
      const double pricePerKwh = 0.18;
      final saving = percent * monthlyConsumption * pricePerKwh;
      return saving.toStringAsFixed(2);
    } catch (_) {
      return "-";
    }
  }

  double getTotalSaving() {
    double total = 0.0;
    for (var s in suggestions) {
      final id = s['id']!;
      if (appliedStatus[id] == true) {
        final percent = double.parse(s['savings']!.replaceAll('%', '')) / 100;
        total += percent * 200 * 0.18;
      }
    }
    return total;
  }

  IconData getIcon(String category) {
    switch (category) {
      case 'تكييف':
        return Icons.ac_unit;
      case 'سخانات':
        return Icons.water;
      case 'ثلاجات':
        return Icons.kitchen;
      case 'أجهزة أخرى':
        return Icons.electrical_services;
      default:
        return Icons.lightbulb;
    }
  }

  Color getCardColor(String category, bool isDarkMode) {
    if (isDarkMode) return Colors.grey.shade800;
    switch (category) {
      case 'تكييف':
        return Colors.lightBlue.shade50;
      case 'سخانات':
        return Colors.amber.shade50;
      case 'ثلاجات':
        return Colors.indigo.shade50;
      case 'أجهزة أخرى':
        return Colors.green.shade50;
      default:
        return Colors.grey.shade100;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('التوصيات الذكية')),
      body: Column(
        children: [
          // ✅ شريط التصنيفات
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final bool isSelected = category == selectedCategory;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() {
                        selectedCategory = category;
                      });
                    },
                    selectedColor: Colors.teal,
                    backgroundColor: Colors.grey[200],
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                );
              },
            ),
          ),

          // ✅ ملخص التوفير
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              "💰 إجمالي التوفير المتوقع: ${getTotalSaving().toStringAsFixed(2)} ريال شهريًا",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),

          // ✅ كروت التوصيات
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredSuggestions.length,
              itemBuilder: (context, index) {
                final item = filteredSuggestions[index];
                final id = item['id']!;
                final applied = appliedStatus[id] ?? false;
                final savingsText = item['savings']!;
                final savingsSAR = calculateSavingInSAR(savingsText);
                final icon = getIcon(item['category']!);
                final bgColor = getCardColor(item['category']!, isDarkMode);

                return ScaleTransition(
                  scale: Tween<double>(begin: 1.0, end: 1.05)
                      .animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut)),
                  child: Card(
                    color: bgColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 32, color: Colors.teal),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['title']!,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "⚡ $savingsText ≈ 💰 $savingsSAR ريال شهريًا",
                                  style: const TextStyle(fontSize: 14, color: Colors.green),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item['note']!,
                                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      applied ? "✅ تم التطبيق" : "⬜ لم يُطبق بعد",
                                      style: TextStyle(
                                        color: applied ? Colors.green : Colors.red,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => _toggleApplied(id),
                                      child: Text(applied ? "إلغاء" : "تطبيق"),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
// This code defines a Flutter screen for displaying energy-saving suggestions.
// It includes a category filter, a summary of total savings, and individual suggestion cards.
// Each suggestion can be marked as applied, and the total savings are calculated based on user selections      
