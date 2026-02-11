import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/course.dart';

const _presetColors = [
  0xFFE53935, 0xFFD81B60, 0xFF8E24AA, 0xFF5E35B1, 0xFF3949AB,
  0xFF1E88E5, 0xFF039BE5, 0xFF00ACC1, 0xFF00897B, 0xFF43A047,
  0xFF7CB342, 0xFFC0CA33, 0xFFFDD835, 0xFFFFB300, 0xFFFB8C00,
  0xFFF4511E,
];

class CourseFormScreen extends StatefulWidget {
  final int semesterId;
  final Course? course;

  const CourseFormScreen({super.key, required this.semesterId, this.course});

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _creditsController = TextEditingController();
  final _instructorController = TextEditingController();
  final _targetGradeController = TextEditingController();
  int _color = 0xFF5E35B1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    if (c != null) {
      _nameController.text = c.name;
      _codeController.text = c.code;
      _creditsController.text = c.credits.toString();
      _instructorController.text = c.instructor;
      _targetGradeController.text = c.targetGrade?.toString() ?? '';
      _color = c.color;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _creditsController.dispose();
    _instructorController.dispose();
    _targetGradeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final credits = int.tryParse(_creditsController.text) ?? 0;
    if (credits <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Кредити мають бути > 0')));
      setState(() => _saving = false);
      return;
    }
    final target = _targetGradeController.text.trim().isEmpty
        ? null
        : double.tryParse(_targetGradeController.text.replaceAll(',', '.'));
    final db = DatabaseHelper();
    final course = Course(
      id: widget.course?.id,
      semesterId: widget.semesterId,
      name: _nameController.text.trim(),
      code: _codeController.text.trim(),
      credits: credits,
      instructor: _instructorController.text.trim(),
      color: _color,
      targetGrade: target,
    );
    if (course.id != null) {
      await db.updateCourse(course);
    } else {
      await db.insertCourse(course);
    }
    setState(() => _saving = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'Новий курс' : 'Редагувати курс'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Назва курсу',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v?.trim().isEmpty ?? true ? 'Введіть назву' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: 'Код курсу',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _creditsController,
              decoration: const InputDecoration(
                labelText: 'Кредити',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Введіть число > 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _instructorController,
              decoration: const InputDecoration(
                labelText: 'Викладач',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v?.trim().isEmpty ?? true ? 'Введіть викладача' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _targetGradeController,
              decoration: const InputDecoration(
                labelText: 'Цільова оцінка (%)',
                border: OutlineInputBorder(),
                hintText: 'наприклад 85',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            const Text('Колір курсу'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presetColors.map((c) {
                final selected = _color == c;
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: selected ? Colors.white : Colors.transparent,
                          width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Зберегти'),
            ),
          ],
        ),
      ),
    );
  }
}
