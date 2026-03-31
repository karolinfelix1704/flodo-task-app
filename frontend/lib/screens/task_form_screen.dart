import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  final Task? existingTask; // null = create mode

  const TaskFormScreen({super.key, this.existingTask});

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;

  DateTime? _dueDate;
  TaskStatus _status = TaskStatus.todo;
  int? _blockedById;
  bool _saving = false;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTask;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _dueDate = t?.dueDate;
    _status = t?.status ?? TaskStatus.todo;
    _blockedById = t?.blockedById;

    // Load draft only when creating a new task
    if (!_isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadDraft());
    }

    // Auto-save draft as user types
    _titleCtrl.addListener(_saveDraft);
    _descCtrl.addListener(_saveDraft);
  }

  void _loadDraft() {
    final draft = ref.read(draftProvider).value;
    if (draft != null) {
      if (draft['title']!.isNotEmpty) _titleCtrl.text = draft['title']!;
      if (draft['desc']!.isNotEmpty) _descCtrl.text = draft['desc']!;
    }
  }

  void _saveDraft() {
    if (!_isEditing) {
      ref.read(draftProvider.notifier).save(_titleCtrl.text, _descCtrl.text);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final notifier = ref.read(tasksProvider.notifier);

      if (_isEditing) {
        final updated = widget.existingTask!.copyWith(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          dueDate: _dueDate,
          status: _status,
          blockedById: _blockedById,
          clearDueDate: _dueDate == null,
          clearBlockedBy: _blockedById == null,
        );
        await notifier.updateTask(updated);
      } else {
        final task = Task(
          id: 0,
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          dueDate: _dueDate,
          status: _status,
          blockedById: _blockedById,
          orderIndex: 0,
        );
        await notifier.createTask(task);
        await ref.read(draftProvider.notifier).clear();
      }

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = ref.watch(tasksProvider).value ?? [];
    // Exclude the current task from "blocked by" options
    final otherTasks = allTasks
        .where((t) => t.id != (widget.existingTask?.id ?? -1))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'New Task'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Title
            TextFormField(
              controller: _titleCtrl,
              decoration: _inputDecoration('Title', Icons.title),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descCtrl,
              decoration: _inputDecoration('Description', Icons.notes),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // Due Date
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(
                _dueDate == null
                    ? 'Set due date'
                    : DateFormat('MMM d, yyyy').format(_dueDate!),
                style: TextStyle(
                  color: _dueDate == null ? Colors.grey[600] : null,
                ),
              ),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : null,
              onTap: _pickDate,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            const SizedBox(height: 16),

            // Status dropdown
            DropdownButtonFormField<TaskStatus>(
              value: _status,
              decoration: _inputDecoration('Status', Icons.flag_outlined),
              items: TaskStatus.values
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.label),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _status = v!),
            ),
            const SizedBox(height: 16),

            // Blocked by dropdown
            DropdownButtonFormField<int?>(
              value: _blockedById,
              decoration:
                  _inputDecoration('Blocked by (optional)', Icons.lock_outline),
              items: [
                const DropdownMenuItem(value: null, child: Text('None')),
                ...otherTasks.map((t) => DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        t.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )),
              ],
              onChanged: (v) => setState(() => _blockedById = v),
            ),
            const SizedBox(height: 32),

            // Save button
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Saving...'),
                        ],
                      )
                    : Text(_isEditing ? 'Update Task' : 'Create Task',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.grey.withOpacity(0.05),
    );
  }
}
