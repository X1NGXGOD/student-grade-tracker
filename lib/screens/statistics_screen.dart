import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/database_helper.dart';
import '../models/semester.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final _db = DatabaseHelper();
  List<Map<String, dynamic>> _gpaTrend = [];
  List<Semester> _semesters = [];
  int? _selectedSemesterId;
  Map<String, int> _gradeDist = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final trend = await _db.getGpaTrend();
    final semesters = await _db.getSemesters();
    setState(() {
      _gpaTrend = trend;
      _semesters = semesters;
      _selectedSemesterId = _selectedSemesterId ?? (semesters.isNotEmpty ? semesters.first.id : null);
      _loading = false;
    });
    if (_selectedSemesterId != null) _loadGradeDist();
  }

  Future<void> _loadGradeDist() async {
    if (_selectedSemesterId == null) return;
    final dist = await _db.getGradeDistribution(_selectedSemesterId!);
    setState(() => _gradeDist = dist);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'GPA по семестрах',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    if (_gpaTrend.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                              child: Text('Немає даних для відображення')),
                        ),
                      )
                    else ...[
                      SizedBox(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: 4.25,
                            barTouchData: BarTouchData(enabled: true),
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final i = value.toInt();
                                    if (i >= 0 &&
                                        i < _gpaTrend.length &&
                                        _gpaTrend[i]['name'] != null) {
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          _gpaTrend[i]['name'] as String,
                                          style: const TextStyle(fontSize: 10),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    }
                                    return const SizedBox();
                                  },
                                  reservedSize: 32,
                                  interval: 1,
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 28,
                                  getTitlesWidget: (value, meta) => Text(
                                    value.toStringAsFixed(1),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  interval: 1,
                                ),
                              ),
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (value) => FlLine(
                                color: Colors.grey[300]!,
                                strokeWidth: 1,
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: List.generate(
                              _gpaTrend.length,
                              (i) {
                                final gpa = _gpaTrend[i]['gpa'] as double?;
                                final v = gpa ?? 0.0;
                                return BarChartGroupData(
                                  x: i,
                                  barRods: [
                                    BarChartRodData(
                                      toY: v,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                              .withValues(alpha: 0.7),
                                      width: 24,
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(4)),
                                    ),
                                  ],
                                  showingTooltipIndicators: [0],
                                );
                              },
                            ),
                          ),
                          swapAnimationDuration:
                              const Duration(milliseconds: 300),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Історія GPA',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(_gpaTrend.length, (i) {
                        final name = _gpaTrend[i]['name'] as String?;
                        final gpa = _gpaTrend[i]['gpa'] as double?;
                        return ListTile(
                          title: Text(name ?? '—'),
                          trailing: gpa != null
                              ? Text(
                                  'GPA ${gpa.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                )
                              : const Text('—'),
                        );
                      }),
                    ],
                    if (_semesters.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Розподіл оцінок по семестру',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      DropdownButton<int>(
                        value: _selectedSemesterId,
                        isExpanded: true,
                        items: _semesters
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ))
                            .toList(),
                        onChanged: (id) {
                          setState(() => _selectedSemesterId = id);
                          if (id != null) {
                            _db.getGradeDistribution(id).then((dist) {
                              setState(() => _gradeDist = dist);
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: ['A', 'B', 'C', 'D', 'F'].map((letter) {
                              final count = _gradeDist[letter] ?? 0;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    SizedBox(
                                        width: 24,
                                        child: Text(letter,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold))),
                                    Expanded(
                                      child: LinearProgressIndicator(
                                        value: _gradeDist.values.fold<int>(
                                                    0, (a, b) => a + b) >
                                                0
                                            ? count /
                                                _gradeDist.values
                                                    .fold<int>(
                                                        0, (a, b) => a + b)
                                            : 0,
                                        backgroundColor: Colors.grey[200],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('$count'),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}
