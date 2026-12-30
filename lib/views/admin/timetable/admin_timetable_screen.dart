import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/viewmodels/timetable/timetable_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminTimetableScreen extends StatefulWidget {
  const AdminTimetableScreen({Key? key}) : super(key: key);

  @override
  State<AdminTimetableScreen> createState() => _AdminTimetableScreenState();
}

class _AdminTimetableScreenState extends State<AdminTimetableScreen> {
  String _gradeFilter = 'All';
  String _sectionFilter = 'All';
  String _dayFilter = 'All';

  static const List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  Future<void> _openPeriodForm([TimetablePeriod? existing]) async {
    final formKey = GlobalKey<FormState>();
    String grade = existing?.grade.isNotEmpty == true
        ? existing!.grade
        : (_gradeFilter != 'All' ? _gradeFilter : 'Grade 1');
    String section = existing?.section.isNotEmpty == true
        ? existing!.section
        : (_sectionFilter != 'All' ? _sectionFilter : 'A');
    String day = existing?.day ?? 'Monday';
    int periodNumber = existing?.periodNumber ?? 1;
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final startCtrl =
        TextEditingController(text: existing?.startTime ?? '08:00 AM');
    final endCtrl =
        TextEditingController(text: existing?.endTime ?? '08:45 AM');
    final roomCtrl = TextEditingController(text: existing?.room ?? 'Room 101');
    String teacherUid = existing?.teacherUid ?? '';
    String teacherName = existing?.teacherName ?? '';
    bool isBreak = existing?.isBreak ?? false;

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
                  Text(
                    existing == null
                        ? 'Schedule Timetable Period'
                        : 'Edit Timetable Period',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: grade,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => grade = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: section,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Section *'),
                          items: AppConstants.sections
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => section = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: day,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Day *'),
                          items: _days
                              .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text(d,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => day = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: periodNumber,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Period *'),
                          items: List.generate(8, (i) => i + 1)
                              .map((p) => DropdownMenuItem(
                                  value: p, child: Text('Period $p')))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() => periodNumber = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Break / Recess Period'),
                    value: isBreak,
                    onChanged: (v) {
                      setModalState(() {
                        isBreak = v;
                        if (v && subjectCtrl.text.isEmpty) {
                          subjectCtrl.text = 'Break';
                        }
                      });
                    },
                  ),
                  TextFormField(
                    controller: subjectCtrl,
                    decoration: InputDecoration(
                      labelText: isBreak ? 'Label *' : 'Subject *',
                    ),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Subject'),
                  ),
                  if (!isBreak) ...[
                    const SizedBox(height: 10),
                    StreamBuilder<List<Teacher>>(
                      stream: TeacherRepository.watchTeachers(),
                      builder: (context, tSnap) {
                        final teachers = (tSnap.data ?? const [])
                            .where((t) => t.employmentStatus == 'Active')
                            .toList();
                        final valid =
                            teachers.any((t) => t.uid.isNotEmpty && t.uid == teacherUid);
                        return DropdownButtonFormField<String>(
                          value: valid ? teacherUid : '',
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Assigned Teacher *'),
                          items: [
                            const DropdownMenuItem(
                                value: '', child: Text('Select Teacher')),
                            ...teachers.map((t) {
                              final key = t.uid.isNotEmpty ? t.uid : t.id;
                              return DropdownMenuItem(
                                value: key,
                                child: Text('${t.name} (${t.subject})',
                                    overflow: TextOverflow.ellipsis),
                              );
                            }),
                          ],
                          onChanged: (v) {
                            if (v == null || v.isEmpty) return;
                            final matched = teachers.firstWhere(
                                (t) => (t.uid.isNotEmpty ? t.uid : t.id) == v);
                            setModalState(() {
                              teacherUid = matched.uid.isNotEmpty
                                  ? matched.uid
                                  : matched.id;
                              teacherName = matched.name;
                            });
                          },
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final startField = TextFormField(
                        controller: startCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Start Time *'),
                        validator: (v) => FormValidators.requiredField(v,
                            fieldName: 'Start time'),
                      );
                      final endField = TextFormField(
                        controller: endCtrl,
                        decoration:
                            const InputDecoration(labelText: 'End Time *'),
                        validator: (v) => FormValidators.requiredField(v,
                            fieldName: 'End time'),
                      );
                      final roomField = TextFormField(
                        controller: roomCtrl,
                        decoration: const InputDecoration(labelText: 'Room *'),
                        validator: (v) => FormValidators.requiredField(v,
                            fieldName: 'Room'),
                      );
                      if (constraints.maxWidth < 360) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: startField),
                                const SizedBox(width: 10),
                                Expanded(child: endField),
                              ],
                            ),
                            const SizedBox(height: 10),
                            roomField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: startField),
                          const SizedBox(width: 10),
                          Expanded(child: endField),
                          const SizedBox(width: 10),
                          Expanded(child: roomField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        if (!isBreak && teacherName.isEmpty) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Please select a teacher for this period.'),
                              backgroundColor: AppColors.primaryRed,
                            ),
                          );
                          return;
                        }
                        final vm = this.context.read<TimetableViewModel>();
                        final ok = await vm.savePeriod(
                          TimetablePeriod(
                            id: existing?.id ?? '',
                            periodNumber: periodNumber,
                            day: day,
                            grade: grade,
                            section: section,
                            startTime: startCtrl.text.trim(),
                            endTime: endCtrl.text.trim(),
                            subject: subjectCtrl.text.trim(),
                            teacherName: isBreak ? 'All' : teacherName,
                            teacherUid: isBreak ? '' : teacherUid,
                            room: roomCtrl.text.trim(),
                            isBreak: isBreak,
                          ),
                        );
                        if (!mounted) return;
                        if (ok) {
                          Navigator.pop(ctx);
                        }
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? 'Timetable period saved.'
                                : (vm.errorMessage ?? 'Conflict detected.')),
                            backgroundColor:
                                ok ? AppColors.successGreen : AppColors.primaryRed,
                          ),
                        );
                      },
                      child: const Text('Save Period'),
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
    final vm = context.watch<TimetableViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Timetable Management',
        subtitle: 'Conflict-free scheduling across classes, rooms & teachers',
        activeRoute: AppRoutes.adminTimetable,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add Period'),
          onPressed: () => _openPeriodForm(),
        ),
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gradeField = DropdownButtonFormField<String>(
                    value: _gradeFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Class',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: ['All', ...AppConstants.grades]
                        .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(g,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _gradeFilter = v);
                    },
                  );
                  final sectionField = DropdownButtonFormField<String>(
                    value: _sectionFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: ['All', ...AppConstants.sections]
                        .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _sectionFilter = v);
                    },
                  );
                  final dayField = DropdownButtonFormField<String>(
                    value: _dayFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Day',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    items: ['All', ..._days]
                        .map((d) => DropdownMenuItem(
                            value: d,
                            child: Text(d,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12))))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _dayFilter = v);
                    },
                  );

                  if (constraints.maxWidth < 400) {
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: gradeField),
                            const SizedBox(width: 8),
                            Expanded(child: sectionField),
                          ],
                        ),
                        const SizedBox(height: 8),
                        dayField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: gradeField),
                      const SizedBox(width: 8),
                      Expanded(child: sectionField),
                      const SizedBox(width: 8),
                      Expanded(child: dayField),
                    ],
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<TimetablePeriod>>(
                stream: vm.watchTimetables(
                  grade: _gradeFilter,
                  section: _sectionFilter,
                  day: _dayFilter,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final periods = snap.data ?? const [];
                  if (periods.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.calendar_month_rounded,
                      title: 'No Timetable Periods Scheduled',
                      message:
                          'Add periods for classes and teachers. Teacher & class double-booking is prevented automatically.',
                      actionLabel: 'Schedule First Period',
                      onAction: () => _openPeriodForm(),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                    itemCount: periods.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = periods[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: p.isBreak
                                ? AppColors.warningLight
                                : AppColors.darkNavy,
                            child: Text(
                              'P${p.periodNumber}',
                              style: TextStyle(
                                color: p.isBreak
                                    ? AppColors.warningAmber
                                    : Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Text(
                            '${p.grade}-${p.section} • ${p.subject} (${p.day})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${p.startTime} – ${p.endTime} • ${p.room} • ${p.teacherName}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openPeriodForm(p),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.primaryRed),
                                onPressed: () => vm.deletePeriod(p.id),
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
