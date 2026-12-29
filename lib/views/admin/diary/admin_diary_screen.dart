import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/diary/diary_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminDiaryScreen extends StatefulWidget {
  const AdminDiaryScreen({Key? key}) : super(key: key);

  @override
  State<AdminDiaryScreen> createState() => _AdminDiaryScreenState();
}

class _AdminDiaryScreenState extends State<AdminDiaryScreen> {
  String _classFilter = 'All';
  String _searchQuery = '';

  List<String> get _classKeys => [
        'All',
        for (final g in AppConstants.grades)
          for (final s in AppConstants.sections) '$g-$s',
      ];

  Future<void> _openEditDialog(ClassDiaryModel entry) async {
    final formKey = GlobalKey<FormState>();
    final topicCtrl = TextEditingController(text: entry.topicTaught);
    final detailsCtrl = TextEditingController(text: entry.lessonDetails);
    final hwCtrl = TextEditingController(text: entry.homework);
    final remarksCtrl = TextEditingController(text: entry.teacherRemarks);
    bool isPublished = entry.isPublished;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text('Edit Diary • ${entry.effectiveClassKey}'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: topicCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Topic Taught *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Topic'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: detailsCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Lesson Details *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Lesson details'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: hwCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Homework'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: remarksCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Teacher Remarks'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Published to Student & Parent Portals'),
                    value: isPublished,
                    onChanged: (v) => setDlgState(() => isPublished = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final vm = this.context.read<DiaryViewModel>();
                final ok = await vm.saveDiary(
                  entry.copyWith(
                    topicTaught: topicCtrl.text.trim(),
                    lessonDetails: detailsCtrl.text.trim(),
                    homework: hwCtrl.text.trim(),
                    teacherRemarks: remarksCtrl.text.trim(),
                    isPublished: isPublished,
                  ),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Class diary updated.'
                        : (vm.errorMessage ?? 'Update failed.')),
                    backgroundColor:
                        ok ? AppColors.successGreen : AppColors.primaryRed,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DiaryViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Class Diary Management',
        subtitle: 'Inspect, moderate, publish, and manage daily class diaries',
        activeRoute: AppRoutes.adminDiary,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Builder(
                builder: (context) {
                  final searchField = TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Search by subject, topic, or teacher...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  );
                  final classDropdown = DropdownButtonFormField<String>(
                    value: _classFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Class'),
                    items: _classKeys
                        .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              c,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            )))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _classFilter = v);
                    },
                  );
                  if (AppResponsive.isMobile(context)) {
                    return Column(
                      children: [
                        searchField,
                        const SizedBox(height: 10),
                        classDropdown,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 2, child: searchField),
                      const SizedBox(width: 10),
                      Expanded(child: classDropdown),
                    ],
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<ClassDiaryModel>>(
                stream: vm.watchDiary(
                  classKey: _classFilter == 'All' ? null : _classFilter,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final q = _searchQuery.toLowerCase();
                  final entries = (snap.data ?? const []).where((d) {
                    if (q.isEmpty) return true;
                    return d.subject.toLowerCase().contains(q) ||
                        d.topicTaught.toLowerCase().contains(q) ||
                        d.teacherName.toLowerCase().contains(q);
                  }).toList();

                  if (entries.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.auto_stories_outlined,
                      title: 'No Class Diary Entries Yet',
                      message:
                          'Daily class diaries created by teachers will appear here for review.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final d = entries[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.darkNavy,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${d.effectiveClassKey} • ${d.subject}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    AppFormatters.formatDate(d.date),
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.secondaryText),
                                  ),
                                  const Spacer(),
                                  Switch(
                                    value: d.isPublished,
                                    activeColor: AppColors.successGreen,
                                    onChanged: (v) =>
                                        vm.togglePublish(d.id, v),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20),
                                    onPressed: () => _openEditDialog(d),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: AppColors.primaryRed, size: 20),
                                    onPressed: () async {
                                      final ok = await showConfirmDeleteDialog(
                                        context,
                                        title: 'Delete Diary Entry',
                                        message:
                                            'Delete ${d.subject} diary for ${d.effectiveClassKey}?',
                                      );
                                      if (ok) await vm.deleteDiary(d.id);
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                d.topicTaught,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                d.lessonDetails,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              if (d.homework.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Homework: ${d.homework}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryRed,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                'Teacher: ${d.teacherName}${d.teacherRemarks.isNotEmpty ? " • Remarks: ${d.teacherRemarks}" : ""}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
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
