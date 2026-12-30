import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/settings_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/viewmodels/attendance/attendance_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({Key? key}) : super(key: key);

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedClassKey;
  String? _selectedSubject;
  int _selectedPeriod = 0;
  String _searchQuery = '';
  final Map<String, AttendanceStatus> _draft = {};
  bool _initializedArgs = false;

  String get _dateKey => AppFormatters.toDateKey(_selectedDate);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is String && arg.isNotEmpty) {
        _selectedClassKey = arg;
      }
      _initializedArgs = true;
    }
  }

  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (p != null) {
      setState(() {
        _selectedDate = p;
        _draft.clear();
      });
    }
  }

  void _markAllPresent(List<Student> students) {
    setState(() {
      for (final s in students) {
        final k = '${s.id}_${_dateKey}_$_selectedPeriod';
        _draft[k] = AttendanceStatus.present;
      }
    });
  }

  Future<void> _save(
    List<Student> students,
    SchoolSettingsModel settings,
  ) async {
    if (students.isEmpty) return;
    final user = SessionController.instance.user;
    final vm = context.read<AttendanceViewModel>();
    final records = students.map((s) {
      final key = '${s.id}_${_dateKey}_$_selectedPeriod';
      return AttendanceRecordModel(
        id: '',
        targetId: s.id,
        studentUid: s.uid,
        targetType: 'student',
        targetName: s.name,
        rollOrEmpId: s.rollNumber,
        grade: s.grade,
        section: s.section,
        academicSession: s.academicSession.isNotEmpty
            ? s.academicSession
            : settings.currentSession,
        subject: _selectedSubject ?? '',
        periodNumber:
            settings.attendanceMode == 'subject_period' ? _selectedPeriod : 0,
        dateKey: _dateKey,
        date: _selectedDate,
        status: _draft[key] ?? AttendanceStatus.present,
        markedByUid: user?.uid ?? '',
        markedByName: user?.name ?? 'Teacher',
      );
    }).toList();

    final ok = await vm.saveBatchAttendance(records);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Attendance saved for ${students.length} students on $_dateKey.'
            : (vm.errorMessage ?? 'Unable to save attendance.')),
        backgroundColor: ok ? AppColors.successGreen : AppColors.primaryRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teacher = SessionController.instance.teacherProfile;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];
    final assignedSubjects = teacher?.assignedSubjects ?? const <String>[];
    if (_selectedClassKey == null && assignedClasses.isNotEmpty) {
      _selectedClassKey = assignedClasses.first;
    }
    if (_selectedSubject == null && assignedSubjects.isNotEmpty) {
      _selectedSubject = assignedSubjects.first;
    }
    final vm = context.watch<AttendanceViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Mark Class Attendance',
        subtitle: 'Date: ${AppFormatters.formatDate(_selectedDate)}',
        activeRoute: AppRoutes.markAttendance,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu_rounded),
            tooltip: 'Attendance History',
            onPressed: () => Navigator.pushNamed(
                context, AppRoutes.teacherAttendanceHistory),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Pick Date',
            onPressed: _pickDate,
          ),
        ],
        body: assignedClasses.isEmpty
            ? const EmptyStateView(
                icon: Icons.meeting_room_outlined,
                title: 'No Assigned Classes',
                message:
                    'You can mark attendance only for classes assigned to your teacher profile.',
              )
            : StreamBuilder<SchoolSettingsModel>(
                stream: SettingsRepository.watchSettings(),
                builder: (context, setSnap) {
                  final settings = setSnap.data ?? const SchoolSettingsModel();
                  final isPeriodMode =
                      settings.attendanceMode == 'subject_period';
                  if (isPeriodMode && _selectedPeriod == 0) {
                    _selectedPeriod = 1;
                  } else if (!isPeriodMode) {
                    _selectedPeriod = 0;
                  }

                  return Column(
                    children: [
                      Container(
                        color: AppColors.cardWhite,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    value: assignedClasses
                                            .contains(_selectedClassKey)
                                        ? _selectedClassKey
                                        : assignedClasses.first,
                                    decoration: const InputDecoration(
                                        labelText: 'Assigned Class'),
                                    items: assignedClasses
                                        .map((ck) => DropdownMenuItem(
                                            value: ck,
                                            child: Text(ck,
                                                overflow:
                                                    TextOverflow.ellipsis)))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() {
                                          _selectedClassKey = v;
                                          _draft.clear();
                                        });
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: OutlinedButton.icon(
                                    onPressed: _pickDate,
                                    icon: const Icon(
                                        Icons.calendar_today_rounded,
                                        size: 16),
                                    label: Text(
                                      AppFormatters.formatDate(_selectedDate),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (isPeriodMode) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (assignedSubjects.isNotEmpty)
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        value: assignedSubjects
                                                .contains(_selectedSubject)
                                            ? _selectedSubject
                                            : assignedSubjects.first,
                                        decoration: const InputDecoration(
                                            labelText: 'Subject'),
                                        items: assignedSubjects
                                            .map((s) => DropdownMenuItem(
                                                value: s,
                                                child: Text(s,
                                                    overflow:
                                                        TextOverflow.ellipsis)))
                                            .toList(),
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _selectedSubject = v);
                                          }
                                        },
                                      ),
                                    ),
                                  if (assignedSubjects.isNotEmpty)
                                    const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<int>(
                                      isExpanded: true,
                                      value: _selectedPeriod == 0
                                          ? 1
                                          : _selectedPeriod,
                                      decoration: const InputDecoration(
                                          labelText: 'Period'),
                                      items: List.generate(8, (i) => i + 1)
                                          .map((p) => DropdownMenuItem(
                                              value: p,
                                              child: Text('Period $p')))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() {
                                            _selectedPeriod = v;
                                            _draft.clear();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            TextField(
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                              decoration: const InputDecoration(
                                hintText: 'Search student by name or roll no...',
                                prefixIcon: Icon(Icons.search_rounded),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: StreamBuilder<List<Student>>(
                          stream: StudentRepository.watchStudentsForClassKeys(
                            [_selectedClassKey ?? assignedClasses.first],
                          ),
                          builder: (context, stuSnap) {
                            if (stuSnap.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            if (stuSnap.hasError) {
                              return ErrorStateView(error: stuSnap.error!);
                            }
                            final allStudents = (stuSnap.data ?? const [])
                                .where((s) => s.status == 'Active')
                                .toList()
                              ..sort((a, b) =>
                                  a.rollNumber.compareTo(b.rollNumber));
                            if (allStudents.isEmpty) {
                              return const EmptyStateView(
                                icon: Icons.school_outlined,
                                title: 'No Students in Class',
                                message:
                                    'No active students are enrolled in this assigned class.',
                              );
                            }

                            final q = _searchQuery.toLowerCase();
                            final visibleStudents = q.isEmpty
                                ? allStudents
                                : allStudents
                                    .where((s) =>
                                        s.name.toLowerCase().contains(q) ||
                                        s.rollNumber.toLowerCase().contains(q))
                                    .toList();

                            return StreamBuilder<List<AttendanceRecordModel>>(
                              stream:
                                  AttendanceRepository.watchAttendanceByDate(
                                dateKey: _dateKey,
                                targetType: 'student',
                              ),
                              builder: (context, attSnap) {
                                final existing = {
                                  for (final r in (attSnap.data ?? const []))
                                    if (r.periodNumber == _selectedPeriod)
                                      r.targetId: r.status
                                };
                                for (final s in allStudents) {
                                  final k =
                                      '${s.id}_${_dateKey}_$_selectedPeriod';
                                  _draft.putIfAbsent(
                                      k,
                                      () =>
                                          existing[s.id] ??
                                          AttendanceStatus.present);
                                }

                                return Column(
                                  children: [
                                    Container(
                                      color: AppColors.lightGrey,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${allStudents.length} Student(s)',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12.5),
                                            ),
                                          ),
                                          TextButton.icon(
                                            onPressed: () =>
                                                _markAllPresent(allStudents),
                                            icon: const Icon(
                                                Icons.done_all_rounded,
                                                size: 17,
                                                color: AppColors.successGreen),
                                            label: const Text(
                                              'Mark All Present',
                                              style: TextStyle(
                                                  color: AppColors.successGreen,
                                                  fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: ListView.separated(
                                        padding: const EdgeInsets.all(14),
                                        itemCount: visibleStudents.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 8),
                                        itemBuilder: (context, index) {
                                          final st = visibleStudents[index];
                                          final k =
                                              '${st.id}_${_dateKey}_$_selectedPeriod';
                                          final cur = _draft[k] ??
                                              AttendanceStatus.present;
                                          return Card(
                                            child: Padding(
                                              padding: const EdgeInsets.all(12),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      UserAvatarWidget(
                                                        name: st.name,
                                                        photoUrl: st.photoUrl,
                                                        radius: 18,
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Expanded(
                                                        child: Text(
                                                          'Roll ${st.rollNumber} • ${st.name}',
                                                          style: const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontSize: 14),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Wrap(
                                                    spacing: 8,
                                                    children: AttendanceStatus
                                                        .values
                                                        .map((status) {
                                                      final sel = cur == status;
                                                      return ChoiceChip(
                                                        label:
                                                            Text(status.label),
                                                        selected: sel,
                                                        selectedColor: AppColors
                                                            .primaryRed,
                                                        labelStyle: TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: sel
                                                              ? Colors.white
                                                              : AppColors
                                                                  .primaryText,
                                                        ),
                                                        onSelected: (_) =>
                                                            setState(() =>
                                                                _draft[k] =
                                                                    status),
                                                      );
                                                    }).toList(),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      color: AppColors.cardWhite,
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: vm.isSaving
                                              ? null
                                              : () =>
                                                  _save(allStudents, settings),
                                          icon: vm.isSaving
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white),
                                                )
                                              : const Icon(Icons.save_rounded),
                                          label: Text(vm.isSaving
                                              ? 'Saving...'
                                              : 'Save Class Attendance'),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
