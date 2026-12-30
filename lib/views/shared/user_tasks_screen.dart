import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/user_task_model.dart';
import 'package:crawford_school_app/data/repositories/user_task_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class UserTasksScreen extends StatefulWidget {
  const UserTasksScreen({Key? key}) : super(key: key);

  @override
  State<UserTasksScreen> createState() => _UserTasksScreenState();
}

class _UserTasksScreenState extends State<UserTasksScreen> {
  String _searchQuery = '';
  String _categoryFilter = 'All';

  Future<void> _openTaskForm({
    required String uid,
    UserTaskModel? existing,
  }) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final emailCtrl = TextEditingController(text: existing?.contactEmail ?? '');
    final phoneCtrl = TextEditingController(text: existing?.contactPhone ?? '');
    final priorityCtrl = TextEditingController(
      text: (existing?.priorityLevel ?? 3).toString(),
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String category = existing?.category ?? UserTaskModel.categories.first;
    bool isCompleted = existing?.isCompleted ?? false;
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Task / Reminder' : 'New Task / Reminder',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Task Title *',
                      hintText: 'e.g. Submit Grade 10 Math Syllabus',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Title',
                      minLength: 2,
                      maxLength: 80,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: category,
                          decoration: const InputDecoration(labelText: 'Category *'),
                          items: UserTaskModel.categories
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c, style: const TextStyle(fontSize: 13)),
                                  ))
                              .toList(),
                          onChanged: isSaving
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setModalState(() => category = v);
                                  }
                                },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: priorityCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Priority (1-5) *',
                            prefixIcon: Icon(Icons.flag_outlined),
                          ),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Priority',
                            min: 1,
                            max: 5,
                            allowDecimal: false,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Related Email (optional)',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) =>
                        FormValidators.validateEmail(v, required: false),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact Phone (optional)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) =>
                        FormValidators.validatePhone(v, required: false),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: notesCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notes / Details',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Notes',
                      minLength: 0,
                      maxLength: 300,
                      required: false,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Mark as Completed',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    value: isCompleted,
                    activeColor: AppColors.successGreen,
                    onChanged: isSaving
                        ? null
                        : (val) => setModalState(() => isCompleted = val),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final priority =
                                    int.parse(priorityCtrl.text.trim());
                                final model = UserTaskModel(
                                  id: existing?.id ?? '',
                                  uid: uid,
                                  title: titleCtrl.text.trim(),
                                  category: category,
                                  contactEmail: emailCtrl.text.trim(),
                                  contactPhone: phoneCtrl.text.trim(),
                                  notes: notesCtrl.text.trim(),
                                  priorityLevel: priority,
                                  isCompleted: isCompleted,
                                );
                                if (isEditing) {
                                  await UserTaskRepository.updateTask(
                                      uid, model);
                                } else {
                                  await UserTaskRepository.createTask(
                                      uid, model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? 'Task updated successfully.'
                                        : 'Task saved to your personal list.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      FirestoreErrorHandler.messageFromException(
                                          e),
                                    ),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEditing ? 'Update Task' : 'Save Task'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteTask(String uid, UserTaskModel task) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete "${task.title}"?',
    );
    if (!confirmed) return;
    try {
      await UserTaskRepository.deleteTask(uid, task.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task deleted.'),
          backgroundColor: AppColors.darkNavy,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirestoreErrorHandler.messageFromException(e)),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = SessionController.instance.user?.uid ?? '';
    return RoleGuard(
      allowedRoles: PortalRole.values,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('My Tasks & Reminders')),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Task'),
          onPressed: () => _openTaskForm(uid: uid),
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search your tasks by title or notes...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', ...UserTaskModel.categories].map((cat) {
                        final selected = _categoryFilter == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: selected,
                            selectedColor: AppColors.primaryRed,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.primaryText,
                            ),
                            onSelected: (_) =>
                                setState(() => _categoryFilter = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<UserTaskModel>>(
                stream: UserTaskRepository.watchTasks(uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(
                      error: snapshot.error!,
                      onRetry: () => setState(() {}),
                    );
                  }
                  final all = snapshot.data ?? const [];
                  final filtered = all.where((t) {
                    final matchesCat = _categoryFilter == 'All' ||
                        t.category == _categoryFilter;
                    final q = _searchQuery.toLowerCase();
                    final matchesSearch = q.isEmpty ||
                        t.title.toLowerCase().contains(q) ||
                        t.notes.toLowerCase().contains(q);
                    return matchesCat && matchesSearch;
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.checklist_rtl_rounded,
                      title: 'No Personal Tasks Yet',
                      message:
                          'Add tasks or reminders to track your daily school responsibilities.',
                      actionLabel: 'Add First Task',
                      onAction: () => _openTaskForm(uid: uid),
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Tasks',
                      message: 'Try a different search keyword or category filter.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = filtered[index];
                      return Card(
                        child: ListTile(
                          onTap: () =>
                              _openTaskForm(uid: uid, existing: task),
                          leading: Icon(
                            task.isCompleted
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: task.isCompleted
                                ? AppColors.successGreen
                                : AppColors.primaryRed,
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${task.category} • Priority ${task.priorityLevel}/5',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkNavy,
                                ),
                              ),
                              if (task.notes.isNotEmpty)
                                Text(
                                  task.notes,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              Text(
                                'Updated: ${AppFormatters.formatDateTime(task.updatedAt ?? task.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AppColors.primaryRed),
                            onPressed: () => _deleteTask(uid, task),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
