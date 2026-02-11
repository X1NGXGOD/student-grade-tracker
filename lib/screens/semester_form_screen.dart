import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/semester.dart';

class SemesterFormScreen extends StatefulWidget {
  final Semester? semester;

  const SemesterFormScreen({super.key, this.semester});

  @override
  State<SemesterFormScreen> createState() => _SemesterFormScreenState();
}

class _SemesterFormScreenState extends State<SemesterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isCurrent = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.semester;
    if (s != null) {
      _nameController.text = s.name;
      _startDate = s.startDate;
      _endDate = s.endDate;
      _isCurrent = s.isCurrent;
    } else {
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month - 2, 1);
      _endDate = DateTime(now.year, now.month + 1, 28);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (d != null) setState(() => _startDate = d);
  }

  Future<void> _pickEndDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (d != null) setState(() => _endDate = d);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() ||
        _startDate == null ||
        _endDate == null) {
      return;
    }
    setState(() => _saving = true);
    final db = DatabaseHelper();
    final s = Semester(
      id: widget.semester?.id,
      name: _nameController.text.trim(),
      startDate: _startDate!,
      endDate: _endDate!,
      isCurrent: _isCurrent,
    );
    if (s.id != null) {
      await db.updateSemester(s);
      if (_isCurrent) await db.setCurrentSemester(s.id!);
    } else {
      final id = await db.insertSemester(s);
      if (_isCurrent && id > 0) await db.setCurrentSemester(id);
    }
    setState(() => _saving = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.semester == null ? 'Новий семестр' : 'Редагувати'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Назва семестру',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v?.trim().isEmpty ?? true ? 'Введіть назву' : null,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Дата початку'),
              subtitle: Text(_startDate != null
                  ? DateFormat.yMMMd().format(_startDate!)
                  : 'Обрати'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickStartDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey[400]!),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Дата кінця'),
              subtitle: Text(_endDate != null
                  ? DateFormat.yMMMd().format(_endDate!)
                  : 'Обрати'),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickEndDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey[400]!),
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Поточний семестр'),
              value: _isCurrent,
              onChanged: (v) => setState(() => _isCurrent = v),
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
