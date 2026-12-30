import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({Key? key}) : super(key: key);

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  String _categoryFilter = 'All';

  bool get _canManage {
    final role = SessionController.instance.role;
    return role == PortalRole.admin ||
        role == PortalRole.principal ||
        role == PortalRole.teacher;
  }

  Future<void> _openCreateNotice() async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final teacherClasses =
        SessionController.instance.teacherProfile?.assignedClasses ??
            const <String>[];
    String category = 'General';
    String targetRole = 'all';
    String classKey = '';
    bool isHighPriority = false;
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
            top: 18,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Publish School Announcement',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Title',
                      minLength: 2,
                      maxLength: 80,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: category,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Category'),
                          items: ['General', 'Academics', 'Exams', 'Finance', 'Event']
                              .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: targetRole,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Audience'),
                          items: const [
                            DropdownMenuItem(
                                value: 'all',
                                child: Text('All',
                                    overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(
                                value: 'student',
                                child: Text('Students Only',
                                    overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(
                                value: 'teacher',
                                child: Text('Teachers Only',
                                    overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(
                                value: 'parent',
                                child: Text('Parents Only',
                                    overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => targetRole = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (teacherClasses.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      value: classKey,
                      decoration: const InputDecoration(
                          labelText: 'Target Class (Optional)'),
                      items: [
                        const DropdownMenuItem(
                            value: '', child: Text('All Classes')),
                        ...teacherClasses.map((c) =>
                            DropdownMenuItem(value: c, child: Text(c))),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => classKey = v);
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextFormField(
                    controller: contentCtrl,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(labelText: 'Announcement Body *'),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Announcement body',
                      minLength: 5,
                      maxLength: 800,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('High Priority Circular'),
                    value: isHighPriority,
                    activeColor: AppColors.primaryRed,
                    onChanged: (v) => setModalState(() => isHighPriority = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final user = SessionController.instance.user;
                                await AcademicExtrasRepository.createNotice(
                                  SchoolNotice(
                                    id: '',
                                    title: titleCtrl.text.trim(),
                                    date:
                                        AppFormatters.toDateKey(DateTime.now()),
                                    category: category,
                                    content: contentCtrl.text.trim(),
                                    issuedBy: user?.name ?? 'School Office',
                                    issuedByUid: user?.uid ?? '',
                                    targetRole: targetRole,
                                    classKey: classKey,
                                    isHighPriority: isHighPriority,
                                  ),
                                );
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Announcement published.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirestoreErrorHandler
                                        .messageFromException(e)),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child: const Text('Publish'),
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

  @override
  Widget build(BuildContext context) {
    final role = SessionController.instance.role;
    final roleFilter = (role == PortalRole.admin || role == PortalRole.principal)
        ? null
        : role?.firestoreValue;

    return RoleGuard(
      allowedRoles: PortalRole.values,
      child: ResponsivePortalScaffold(
        activeRoute: AppRoutes.notices,
        title: 'Announcements & Circulars',
        floatingActionButton: _canManage
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.campaign_rounded),
                label: const Text('New Notice'),
                onPressed: _openCreateNotice,
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      ['All', 'General', 'Academics', 'Exams', 'Finance', 'Event']
                          .map((cat) {
                    final sel = _categoryFilter == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: sel,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sel ? Colors.white : AppColors.primaryText,
                        ),
                        onSelected: (_) =>
                            setState(() => _categoryFilter = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<SchoolNotice>>(
                stream: AcademicExtrasRepository.watchNotices(
                    roleFilter: roleFilter),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(error: snapshot.error!);
                  }
                  final all = snapshot.data ?? const [];
                  final activeClass =
                      SessionController.instance.selectedChild?.classDisplay ??
                          '';
                  final list = all.where((n) {
                    final catMatch = _categoryFilter == 'All' ||
                        n.category == _categoryFilter;
                    if (!catMatch) return false;
                    if (n.classKey.isNotEmpty &&
                        (role == PortalRole.student ||
                            role == PortalRole.parent) &&
                        activeClass.isNotEmpty &&
                        n.classKey != activeClass) {
                      return false;
                    }
                    return true;
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.campaign_outlined,
                      title: 'No Announcements Yet',
                      message:
                          'Official Crawford Grammar School circulars and announcements will appear here.',
                      actionLabel: _canManage ? 'Publish Announcement' : null,
                      onAction: _canManage ? _openCreateNotice : null,
                    );
                  }
                  if (list.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.filter_list_off_rounded,
                      title: 'No Matching Notices',
                      message: 'Try selecting a different category.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final n = list[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Chip(
                                    label: Text(
                                      n.category,
                                      style: const TextStyle(fontSize: 10.5),
                                    ),
                                  ),
                                  Text(
                                    n.date,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                n.title,
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(n.content,
                                  style: const TextStyle(
                                      fontSize: 13, height: 1.4)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Issued by ${n.issuedBy}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.secondaryText),
                                  ),
                                  if (_canManage)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: AppColors.primaryRed,
                                          size: 20),
                                      onPressed: () async {
                                        final ok =
                                            await showConfirmDeleteDialog(
                                          context,
                                          title: 'Delete Announcement',
                                          message: 'Delete "${n.title}"?',
                                        );
                                        if (ok) {
                                          await AcademicExtrasRepository
                                              .deleteNotice(n.id);
                                        }
                                      },
                                    ),
                                ],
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
