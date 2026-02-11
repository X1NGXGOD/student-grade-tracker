import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/semester.dart';
import 'semester_courses_screen.dart';
import 'semester_form_screen.dart';
import 'statistics_screen.dart';

class SemestersScreen extends StatefulWidget {
  const SemestersScreen({super.key});

  @override
  State<SemestersScreen> createState() => _SemestersScreenState();
}

class _SemestersScreenState extends State<SemestersScreen> {
  final _db = DatabaseHelper();
  List<Semester> _semesters = [];
  final Map<int, double?> _gpaCache = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getSemesters();
    final cache = <int, double?>{};
    for (final s in list) {
      if (s.id != null) cache[s.id!] = await _db.getSemesterGpa(s.id!);
    }
    setState(() {
      _semesters = list;
      _gpaCache.clear();
      _gpaCache.addAll(cache);
    });
  }

  Future<void> _delete(Semester s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити семестр?'),
        content: Text(
            'Семестр "${s.name}" та всі курси та оцінки будуть видалені.'),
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
    if (ok == true && s.id != null) {
      await _db.deleteSemester(s.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Семестри'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const StatisticsScreen(),
              ),
            ).then((_) => _load()),
          ),
        ],
      ),
      body: _semesters.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_month, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Немає семестрів',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _openAddSemester,
                    icon: const Icon(Icons.add),
                    label: const Text('Додати семестр'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _semesters.length,
                itemBuilder: (context, i) {
                  final s = _semesters[i];
                  final gpa = s.id != null ? _gpaCache[s.id] : null;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: s.isCurrent
                            ? Theme.of(context).colorScheme.primaryContainer
                            : Colors.grey[300],
                        child: Icon(
                          s.isCurrent ? Icons.today : Icons.calendar_month,
                          color: s.isCurrent
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Colors.grey[700],
                        ),
                      ),
                      title: Text(
                        s.name,
                        style: TextStyle(
                            fontWeight:
                                s.isCurrent ? FontWeight.bold : FontWeight.w500),
                      ),
                      subtitle: Text(
                        '${DateFormat.yMMM().format(s.startDate)} — ${DateFormat.yMMM().format(s.endDate)}${s.isCurrent ? ' • Поточний' : ''}',
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (gpa != null)
                            Chip(
                              label: Text(
                                'GPA ${gpa.toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12),
                              ),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            )
                          else
                            const Text('—', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      onTap: () => _openSemester(s),
                      onLongPress: () => _showSemesterOptions(s),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddSemester,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openAddSemester() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SemesterFormScreen(),
      ),
    );
    _load();
  }

  void _openSemester(Semester s) {
    if (s.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SemesterCoursesScreen(semesterId: s.id!, semesterName: s.name),
      ),
    ).then((_) => _load());
  }

  void _showSemesterOptions(Semester s) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Редагувати'),
              onTap: () {
                Navigator.pop(ctx);
                _editSemester(s);
              },
            ),
            if (!s.isCurrent && s.id != null)
              ListTile(
                leading: const Icon(Icons.today),
                title: const Text('Зробити поточним'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _db.setCurrentSemester(s.id!);
                  _load();
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Видалити', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _delete(s);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editSemester(Semester s) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SemesterFormScreen(semester: s),
      ),
    );
    _load();
  }
}
