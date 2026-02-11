import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/assignment.dart';

class AssignmentFormScreen extends StatefulWidget {
  final int courseId;
  final Assignment? assignment;

  const AssignmentFormScreen({super.key, required this.courseId, this.assignment});

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController();
  final _maxScoreController = TextEditingController();
  final _earnedScoreController = TextEditingController();
  AssignmentType _type = AssignmentType.homework;
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.assignment;
    if (a != null) {
      _nameController.text = a.name;
      _weightController.text = a.weight.toString();
      _maxScoreController.text = a.maxScore.toString();
      _earnedScoreController.text = a.earnedScore?.toString() ?? '';
      _type = a.type;
      _dueDate = a.dueDate;
    } else {
      _maxScoreController.text = '100';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _maxScoreController.dispose();
    _earnedScoreController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (d != null) setState(() => _dueDate = d);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final maxScore = double.tryParse(_maxScoreController.text.replaceAll(',', '.'));
    final weight = double.tryParse(_weightController.text.replaceAll(',', '.'));
    if (maxScore == null || maxScore <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Макс. бал має бути > 0')));
      return;
    }
    if (weight == null || weight < 0 || weight > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Вага має бути 0–100%')));
      return;
    }
    setState(() => _saving = true);
    final earnedRaw = _earnedScoreController.text.trim().replaceAll(',', '.');
    final earned = earnedRaw.isEmpty ? null : double.tryParse(earnedRaw);
    final db = DatabaseHelper();
    final a = Assignment(
      id: widget.assignment?.id,
      courseId: widget.courseId,
      name: _nameController.text.trim(),
      type: _type,
      weight: weight,
      maxScore: maxScore,
      earnedScore: earned,
      dueDate: _dueDate,
    );
    if (a.id != null) {
      await db.updateAssignment(a);
    } else {
      await db.insertAssignment(a);
    }
    setState(() => _saving = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.assignment == null ? 'Нове завдання' : 'Редагувати завдання'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Назва',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v?.trim().isEmpty ?? true ? 'Введіть назву' : null,
            ),
            const SizedBox(height: 16),
            const Text('Тип'),
            const SizedBox(height: 8),
            SegmentedButton<AssignmentType>(
              segments: const [
                ButtonSegment(
                    value: AssignmentType.exam,
                    label: Text('Іспит'),
                    icon: Icon(Icons.quiz)),
                ButtonSegment(
                    value: AssignmentType.quiz,
                    label: Text('Квіз'),
                    icon: Icon(Icons.assignment)),
                ButtonSegment(
                    value: AssignmentType.homework,
                    label: Text('ДЗ'),
                    icon: Icon(Icons.home)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _weightController,
              decoration: const InputDecoration(
                labelText: 'Вага (% від підсумкової)',
                border: OutlineInputBorder(),
                hintText: '30',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse(v?.replaceAll(',', '.') ?? '');
                if (n == null || n < 0 || n > 100) return '0–100';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _maxScoreController,
              decoration: const InputDecoration(
                labelText: 'Макс. бал',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse(v?.replaceAll(',', '.') ?? '');
                if (n == null || n <= 0) return 'Має бути > 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _earnedScoreController,
              decoration: const InputDecoration(
                labelText: 'Отримано балів (необов\'язково)',
                border: OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Термін здачі'),
              subtitle: Text(_dueDate != null
                  ? DateFormat.yMMMd().format(_dueDate!)
                  : 'Не обрано'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDueDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey[400]!),
              ),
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
