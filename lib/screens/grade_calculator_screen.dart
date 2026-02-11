import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/assignment.dart';
import '../models/course.dart';

class GradeCalculatorScreen extends StatefulWidget {
  final Course course;

  const GradeCalculatorScreen({super.key, required this.course});

  @override
  State<GradeCalculatorScreen> createState() => _GradeCalculatorScreenState();
}

class _GradeCalculatorScreenState extends State<GradeCalculatorScreen> {
  final _db = DatabaseHelper();
  List<Assignment> _assignments = [];
  final Map<int, double> _hypotheticalScores = {}; // assignmentId -> score
  double? _currentGrade;
  double? _projectedGrade;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getAssignmentsByCourse(widget.course.id!);
    final grade = await _db.getCourseWeightedGrade(widget.course.id!);
    setState(() {
      _assignments = list;
      _currentGrade = grade;
      _hypotheticalScores.clear();
      for (final a in list) {
        if (a.earnedScore != null && a.id != null) {
          _hypotheticalScores[a.id!] = a.earnedScore!;
        }
      }
      _projectedGrade = _computeProjected();
    });
  }

  double? _computeProjected() {
    if (_assignments.isEmpty) return null;
    double sum = 0;
    double totalWeight = 0;
    for (final a in _assignments) {
      if (a.maxScore <= 0) continue;
      final score = _hypotheticalScores[a.id!] ?? a.earnedScore;
      if (score != null) {
        sum += (score / a.maxScore) * a.weight;
        totalWeight += a.weight;
      }
    }
    if (totalWeight == 0) return null;
    return sum / totalWeight * 100;
  }

  void _onHypotheticalChanged(int assignmentId, String value) {
    final v = double.tryParse(value.replaceAll(',', '.'));
    setState(() {
      if (v != null) {
        _hypotheticalScores[assignmentId] = v;
      } else {
        _hypotheticalScores.remove(assignmentId);
      }
      _projectedGrade = _computeProjected();
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.course.targetGrade;
    return Scaffold(
      appBar: AppBar(title: const Text('Калькулятор оцінок')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Поточна оцінка',
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text(
                      _currentGrade != null
                          ? '${_currentGrade!.toStringAsFixed(1)}%'
                          : '—',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold),
                    ),
                    if (_projectedGrade != null) ...[
                      const SizedBox(height: 16),
                      Text('Проєкована (з введеними балами)',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        '${_projectedGrade!.toStringAsFixed(1)}%',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary),
                      ),
                    ],
                    if (target != null) ...[
                      const SizedBox(height: 16),
                      Text('Цільова оцінка: ${target.toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Введіть гіпотетичні бали для розрахунку',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_assignments.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Немає завдань у курсі')),
                ),
              )
            else
              ...List.generate(_assignments.length, (i) {
                final a = _assignments[i];
                final currentVal = _hypotheticalScores[a.id!] ?? a.earnedScore;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500)),
                              Text(
                                  'макс ${a.maxScore.toStringAsFixed(0)} • вага ${a.weight.toStringAsFixed(0)}%',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextFormField(
                            key: ValueKey('hypo_${a.id}'),
                            initialValue: currentVal?.toStringAsFixed(1) ?? '',
                            keyboardType: const TextInputType
                                .numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Бал',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (v) {
                              if (a.id != null) {
                                _onHypotheticalChanged(a.id!, v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            if (target != null && _assignments.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              Text(
                'Потрібний бал для цільової оцінки (${target.toStringAsFixed(0)}%)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ..._assignments.map((a) {
                if (a.id == null) return const SizedBox.shrink();
                return FutureBuilder<double?>(
                  future: _db.neededScoreForTargetGrade(
                      widget.course.id!, a.id!, target),
                  builder: (context, snap) {
                    if (!snap.hasData || snap.data == null) {
                      return const SizedBox.shrink();
                    }
                    final needed = snap.data!;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: ListTile(
                        title: Text(a.name),
                        subtitle: Text(
                            'Потрібно набрати: ${needed.toStringAsFixed(1)} з ${a.maxScore.toStringAsFixed(0)}'),
                        trailing: Text(
                          needed.toStringAsFixed(0),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
