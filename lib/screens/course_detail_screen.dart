import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/assignment.dart';
import '../models/course.dart';
import 'assignment_form_screen.dart';
import 'grade_calculator_screen.dart';
import 'attendance_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _db = DatabaseHelper();
  List<Assignment> _assignments = [];
  double? _courseGrade;
  double? _attendancePercent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final courseId = widget.course.id!;
    final assignments = await _db.getAssignmentsByCourse(courseId);
    final grade = await _db.getCourseWeightedGrade(courseId);
    final attendance = await _db.getAttendancePercentage(courseId);
    setState(() {
      _assignments = assignments;
      _courseGrade = grade;
      _attendancePercent = attendance;
    });
  }

  Future<void> _deleteAssignment(Assignment a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити завдання?'),
        content: Text('${a.name} буде видалено.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Скасувати')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Видалити')),
        ],
      ),
    );
    if (ok == true && a.id != null) {
      await _db.deleteAssignment(a.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.course;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate),
            tooltip: 'Калькулятор оцінок',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GradeCalculatorScreen(course: c),
              ),
            ).then((_) => _load()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Color(c.color).withValues(alpha: 0.3),
                            child: Text(
                              c.code.isNotEmpty
                                  ? c.code[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                  color: Color(c.color),
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.code,
                                    style: Theme.of(context).textTheme.titleSmall),
                                Text('${c.credits} кр. • ${c.instructor}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatChip(
                            label: 'Поточна оцінка',
                            value: _courseGrade != null
                                ? '${_courseGrade!.toStringAsFixed(1)}%'
                                : '—',
                          ),
                          _StatChip(
                            label: 'Відвідуваність',
                            value: _attendancePercent != null
                                ? '${_attendancePercent!.toStringAsFixed(0)}%'
                                : '—',
                          ),
                          if (c.targetGrade != null)
                            _StatChip(
                              label: 'Ціль',
                              value: '${c.targetGrade!.toStringAsFixed(0)}%',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Завдання',
                      style: Theme.of(context).textTheme.titleLarge),
                  TextButton.icon(
                    onPressed: () => _openAttendance(),
                    icon: const Icon(Icons.person_pin_circle, size: 20),
                    label: const Text('Відвідуваність'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_assignments.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.assignment,
                              size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 8),
                          const Text('Немає завдань'),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _openAddAssignment,
                            icon: const Icon(Icons.add),
                            label: const Text('Додати завдання'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...List.generate(_assignments.length, (i) {
                  final a = _assignments[i];
                  final pct = a.maxScore > 0 && a.earnedScore != null
                      ? (a.earnedScore! / a.maxScore * 100)
                      : null;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(a.name),
                      subtitle: Text(
                        '${a.type.value} • вага ${a.weight.toStringAsFixed(0)}%${a.dueDate != null ? ' • ${DateFormat.yMMMd().format(a.dueDate!)}' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (pct != null)
                            Chip(
                              label: Text('${pct.toStringAsFixed(0)}%'),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'edit') _editAssignment(a);
                              if (v == 'delete') _deleteAssignment(a);
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                  value: 'edit', child: Text('Редагувати')),
                              const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Видалити', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => _editAssignment(a),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddAssignment,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openAddAssignment() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentFormScreen(courseId: widget.course.id!),
      ),
    );
    _load();
  }

  void _editAssignment(Assignment a) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssignmentFormScreen(
            courseId: widget.course.id!, assignment: a),
      ),
    );
    _load();
  }

  void _openAttendance() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendanceScreen(course: widget.course),
      ),
    );
    _load();
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
