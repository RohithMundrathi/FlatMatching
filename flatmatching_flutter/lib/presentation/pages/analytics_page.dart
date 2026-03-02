import 'package:flutter/material.dart';
import '../widgets/app_icons.dart';
import 'package:fl_chart/fl_chart.dart';
// import 'package:intl/intl.dart'; // Removed as per requested fix for unused field if desired, but I'll just remove the usage of _currencyFormat instead
// import 'package:intl/intl.dart' hide TextDirection;

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  // final _currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0, locale: 'en_IN');
  String _selectedTab = 'current'; // 'current' or 'last'

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analytics Dashboard',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4F46E5),
                    ),
                  ),
                  Text('Track your deals and performance metrics', style: TextStyle(color: Colors.grey, fontSize: 14)),
                ],
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {},
                icon: const Icon(AppIcons.refreshCw, size: 18),
                label: const Text('Refresh', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Tabs
          Row(
            children: [
              _buildTabButton('FEBRUARY 2026', 'current'),
              const SizedBox(width: 12),
              _buildTabButton('JANUARY 2026', 'last'),
            ],
          ),
          const SizedBox(height: 32),

          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildGradientSummaryCard(
                  'Total Deals Closed',
                  '12',
                  '8 this month + 4 last month',
                  const [Color(0xFF6366F1), Color(0xFF2563EB)],
                  AppIcons.checkCircle,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _buildGradientSummaryCard(
                  'Deals Closed Last Month',
                  '4',
                  '2 not closed last month',
                  const [Color(0xFF10B981), Color(0xFF0D9488)],
                  AppIcons.trendingUp,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Metric Mini Cards
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 16,
            mainAxisExtent: 130,
            children: [
              _buildMetricCard('Deals Closed', '8', AppIcons.checkCircle, Colors.green, '2 not closed'),
              _buildMetricCard('Total Revenue', '₹1.2L', AppIcons.dollarSign, Colors.indigo, 'Avg: ₹15K'),
              _buildMetricCard('Avg Rent', '24,500', AppIcons.trendingUp, Colors.blue, 'Per property'),
              _buildMetricCard('Success Rate', '80%', AppIcons.barChart3, Colors.amber, 'Closed vs Total'),
            ],
          ),
          const SizedBox(height: 32),

          // Charts Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildBhkChart()),
              const SizedBox(width: 24),
              Expanded(child: _buildFurnishingChart()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, String id) {
    bool isSelected = _selectedTab == id;
    return InkWell(
      onTap: () => setState(() => _selectedTab = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.indigo[600] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? Colors.indigo[600]! : Colors.grey.shade200),
          boxShadow: isSelected ? [BoxShadow(color: Colors.indigo.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))] : [],
        ),
        child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.blueGrey[700], fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildGradientSummaryCard(String title, String value, String sub, List<Color> colors, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: colors[0].withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
              Icon(icon, color: Colors.white, size: 28),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, MaterialColor color, String sub) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.shade50, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: color.shade600, size: 16),
              )
            ],
          ),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildBhkChart() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(AppIcons.barChart3, color: Colors.indigo),
              SizedBox(width: 12),
              Text('BHK Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 10,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, _) {
                    final titles = ['1 BHK', '2 BHK', '3 BHK', '4+ BHK'];
                    return Text(titles[val.toInt()], style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold));
                  })),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  _makeGroupData(0, 4, Colors.green),
                  _makeGroupData(1, 8, Colors.indigo),
                  _makeGroupData(2, 5, Colors.amber),
                  _makeGroupData(3, 2, Colors.red),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  BarChartGroupData _makeGroupData(int x, double y, Color color) {
    return BarChartGroupData(x: x, barRods: [BarChartRodData(toY: y, color: color, width: 22, borderRadius: BorderRadius.circular(4))]);
  }

  Widget _buildFurnishingChart() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(AppIcons.pieChart, color: Colors.purple),
              SizedBox(width: 12),
              Text('Furnishing Distribution', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 50,
                sections: [
                  PieChartSectionData(value: 45, title: '45%', color: Colors.green, radius: 60, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  PieChartSectionData(value: 35, title: '35%', color: Colors.indigo, radius: 60, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  PieChartSectionData(value: 20, title: '20%', color: Colors.amber, radius: 60, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
