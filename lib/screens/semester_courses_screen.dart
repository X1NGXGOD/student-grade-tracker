import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/course.dart';
import 'course_detail_screen.dart';
import 'course_form_screen.dart';

class SemesterCoursesScreen extends StatefulWidget {
  final int semesterId;
  final String semesterName;

  const SemesterCoursesScreen({
    super.key,
    required this.semesterId,
    required this.semesterName,
  });

  @override
  State<SemesterCoursesScreen> createState() => _SemesterCoursesScreenState();
}

class _SemesterCoursesScreenState extends State<SemesterCoursesScreen> {
  final _db = DatabaseHelper();
  List<Course> _courses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await _db.getCoursesBySemester(widget.semesterId);
    setState(() => _courses = list);
  }

  Future<void> _delete(Course c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити курс?'),
        content: Text(
            'Курс "${c.name}" та всі завдання та відвідуваність будуть видалені.'),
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
    if (ok == true && c.id != null) {
      await _db.deleteCourse(c.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.semesterName)),
      body: _courses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.school, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Немає курсів',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _openAddCourse,
                    icon: const Icon(Icons.add),
                    label: const Text('Додати курс'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _courses.length,
                itemBuilder: (context, i) {
                  final c = _courses[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(c.color).withValues(alpha: 0.3),
                        child: Text(
                          c.code.isNotEmpty ? c.code[0].toUpperCase() : '?',
                          style: TextStyle(
                              color: Color(c.color),
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(c.name),
                      subtitle: Text('${c.code} • ${c.credits} кр. • ${c.instructor}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openCourse(c),
                      onLongPress: () => _showOptions(c),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddCourse,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openAddCourse() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseFormScreen(semesterId: widget.semesterId),
      ),
    );
    _load();
  }

  void _openCourse(Course c) {
    if (c.id == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseDetailScreen(course: c),
      ),
    ).then((_) => _load());
  }

  void _showOptions(Course c) {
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
                _editCourse(c);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Видалити', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _delete(c);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editCourse(Course c) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CourseFormScreen(semesterId: widget.semesterId, course: c),
      ),
    );
    _load();
  }
}
