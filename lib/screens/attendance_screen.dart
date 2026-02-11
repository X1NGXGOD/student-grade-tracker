import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/attendance.dart';
import '../models/course.dart';

class AttendanceScreen extends StatefulWidget {
  final Course course;

  const AttendanceScreen({super.key, required this.course});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _db = DatabaseHelper();
  List<Attendance> _list = [];
  double? _percent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final courseId = widget.course.id!;
    final list = await _db.getAttendanceByCourse(courseId);
    final percent = await _db.getAttendancePercentage(courseId);
    setState(() {
      _list = list;
      _percent = percent;
    });
  }

  Future<void> _addAttendance() async {
    // ignore: use_build_context_synchronously
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;
    final chosen = await showDialog<AttendanceStatus>(
      context: context, // ignore: use_build_context_synchronously
      builder: (ctx) => AlertDialog(
        title: const Text('Статус'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Присутній'),
              leading: const Icon(Icons.check_circle, color: Colors.green),
              onTap: () => Navigator.pop(ctx, AttendanceStatus.present),
            ),
            ListTile(
              title: const Text('Запізнення'),
              leading: const Icon(Icons.schedule, color: Colors.orange),
              onTap: () => Navigator.pop(ctx, AttendanceStatus.late),
            ),
            ListTile(
              title: const Text('Відсутній'),
              leading: const Icon(Icons.cancel, color: Colors.red),
              onTap: () => Navigator.pop(ctx, AttendanceStatus.absent),
            ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    if (!context.mounted) return;
    await _db.insertAttendance(Attendance(
      courseId: widget.course.id!,
      date: date,
      status: chosen,
    ));
    _load();
  }

  Future<void> _delete(Attendance a) async {
    if (a.id == null) return;
    await _db.deleteAttendance(a.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Відвідуваність • ${widget.course.name}')),
      body: Column(
        children: [
          if (_percent != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                children: [
                  Text(
                    '${_percent!.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                  Text(
                    'відвідуваність',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_pin_circle,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        const Text('Немає записів'),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _addAttendance,
                          icon: const Icon(Icons.add),
                          label: const Text('Додати'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _list.length,
                    itemBuilder: (context, i) {
                      final a = _list[i];
                      IconData icon;
                      Color color;
                      String statusText;
                      switch (a.status) {
                        case AttendanceStatus.present:
                          icon = Icons.check_circle;
                          color = Colors.green;
                          statusText = 'Присутній';
                          break;
                        case AttendanceStatus.late:
                          icon = Icons.schedule;
                          color = Colors.orange;
                          statusText = 'Запізнення';
                          break;
                        case AttendanceStatus.absent:
                          icon = Icons.cancel;
                          color = Colors.red;
                          statusText = 'Відсутній';
                          break;
                      }
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(icon, color: color),
                          title: Text(DateFormat.yMMMd().format(a.date)),
                          subtitle: Text(statusText),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(a),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addAttendance,
        child: const Icon(Icons.add),
      ),
    );
  }
}
