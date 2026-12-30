import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/parent_meeting_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/viewmodels/parent/parent_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class ParentMeetingsScreen extends StatefulWidget {
  const ParentMeetingsScreen({Key? key}) : super(key: key);

  @override
  State<ParentMeetingsScreen> createState() => _ParentMeetingsScreenState();
}

class _ParentMeetingsScreenState extends State<ParentMeetingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _agendaCtrl = TextEditingController();
  Teacher? _selectedTeacher;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedSlot = '10:30 AM - 11:00 AM';

  final List<String> _slots = const [
    '09:00 AM - 09:30 AM',
    '10:30 AM - 11:00 AM',
    '12:00 PM - 12:30 PM',
    '01:30 PM - 02:00 PM',
  ];

  @override
  void dispose() {
    _agendaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitMeeting(ParentViewModel vm) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedTeacher == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a teacher.')),
      );
      return;
    }

    final user = SessionController.instance.user;
    final child = vm.selectedChild;
    final teacher = _selectedTeacher!;

    final meeting = ParentMeetingModel(
      parentUid: user?.uid ?? '',
      parentId: user?.linkedRecordId ?? '',
      parentName: user?.name ?? 'Parent',
      studentId: child?.id ?? '',
      studentName: child?.name ?? '',
      teacherId: teacher.id,
      teacherUid: teacher.authUid ?? teacher.uid,
      teacherName: teacher.name,
      meetingDate: AppFormatters.toDateKey(_selectedDate),
      slot: _selectedSlot,
      agenda: _agendaCtrl.text.trim(),
    );

    final ok = await vm.requestMeeting(meeting);
    if (!mounted) return;
    if (ok) {
      _agendaCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meeting request submitted to faculty.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } else if (vm.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.errorMessage!),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = SessionController.instance.user?.uid ?? '';

    return RoleGuard(
      allowedRoles: const [
        PortalRole.parent,
        PortalRole.admin,
        PortalRole.principal,
      ],
      child: Consumer<ParentViewModel>(
        builder: (context, vm, _) {
          final child = vm.selectedChild;

          return ResponsivePortalScaffold(
            activeRoute: AppRoutes.parentMeetings,
            title: 'Parent-Teacher Meetings',
            subtitle: child != null
                ? 'Scheduling for ${child.name} (${child.classDisplay})'
                : 'Request an academic consultation',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderGrey),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Book a Meeting',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.darkNavy),
                          ),
                          const SizedBox(height: 14),
                          StreamBuilder<List<Teacher>>(
                            stream: TeacherRepository.watchTeachers(),
                            builder: (context, snap) {
                              final teachers = snap.data ?? const [];
                              if (_selectedTeacher == null &&
                                  teachers.isNotEmpty) {
                                _selectedTeacher = teachers.first;
                              }
                              return DropdownButtonFormField<Teacher>(
                                value: teachers.contains(_selectedTeacher)
                                    ? _selectedTeacher
                                    : (teachers.isNotEmpty
                                        ? teachers.first
                                        : null),
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Select Faculty Member',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                ),
                                items: teachers
                                    .map((t) => DropdownMenuItem(
                                          value: t,
                                          child: Text(
                                              '${t.name} (${t.subject})',
                                              overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _selectedTeacher = val),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 60)),
                                    );
                                    if (picked != null) {
                                      setState(() => _selectedDate = picked);
                                    }
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      labelText: 'Meeting Date',
                                      prefixIcon:
                                          Icon(Icons.calendar_today_rounded),
                                    ),
                                    child: Text(AppFormatters.toDateKey(
                                        _selectedDate)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _selectedSlot,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Time Slot',
                                    prefixIcon: Icon(Icons.schedule_rounded),
                                  ),
                                  items: _slots
                                      .map((s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s,
                                              overflow: TextOverflow.ellipsis)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _selectedSlot = v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _agendaCtrl,
                            maxLines: 3,
                            validator: (v) => FormValidators.requiredField(
                                v,
                                fieldName: 'Meeting agenda'),
                            decoration: const InputDecoration(
                              labelText: 'Discussion Agenda',
                              hintText:
                                  'Enter academic or attendance topics you would like to discuss...',
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: vm.isLoading
                                  ? null
                                  : () => _submitMeeting(vm),
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: Text(vm.isLoading
                                  ? 'Submitting...'
                                  : 'Submit Meeting Request'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Submitted Meeting Requests',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 10),
                  StreamBuilder<List<ParentMeetingModel>>(
                    stream: vm.watchMeetings(parentUid: uid),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snap.hasError) {
                        return ErrorStateView(error: snap.error!);
                      }
                      final list = snap.data ?? const [];
                      if (list.isEmpty) {
                        return const EmptyStateView(
                          icon: Icons.event_available_outlined,
                          title: 'No Meetings Requested',
                          message:
                              'Submitted parent-teacher consultation requests will appear here.',
                        );
                      }
                      return Column(
                        children: list.map((m) {
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.accentRedLight,
                                child: const Icon(Icons.people_outline_rounded,
                                    color: AppColors.primaryRed),
                              ),
                              title: Text(
                                '${m.teacherName}${m.studentName.isNotEmpty ? ' • ${m.studentName}' : ''}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${m.meetingDate} (${m.slot})\n${m.agenda}${m.teacherRemarks.isNotEmpty ? '\nTeacher Remarks: ${m.teacherRemarks}' : ''}',
                              ),
                              isThreeLine: true,
                              trailing: Chip(
                                label: Text(m.status.toUpperCase(),
                                    style: const TextStyle(fontSize: 10)),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
