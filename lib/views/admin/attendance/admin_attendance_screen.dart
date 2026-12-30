import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/staff_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/teacher_model.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/staff_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/data/repositories/teacher_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({Key? key}) : super(key: key);

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _gradeFilter = 'All';
  String _sectionFilter = 'All';
  final Map<String, AttendanceStatus> _draftStatuses = {};
  bool _isSaving = false;

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;
  String get _dateKey => AppFormatters.toDateKey(_selectedDate);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _draftStatuses.clear();
      });
    }
  }

  Future<void> _saveBatch(List<AttendanceRecordModel> records) async {
    if (records.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      await AttendanceRepository.saveBatchAttendance(records);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Saved ${records.length} attendance records for $_dateKey.'),
          backgroundColor: AppColors.successGreen,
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
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Attendance Management',
        subtitle: 'Date: ${AppFormatters.formatDate(_selectedDate)}',
        activeRoute: AppRoutes.adminAttendance,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Select Date',
            onPressed: _pickDate,
          ),
        ],
        bottomTabBar: TabBar(
          controller: _tabController,
          isScrollable: AppResponsive.isMobile(context),
          labelColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          unselectedLabelColor: AppResponsive.isDesktop(context)
              ? AppColors.secondaryText
              : Colors.white70,
          indicatorColor: AppResponsive.isDesktop(context)
              ? AppColors.primaryRed
              : Colors.white,
          tabs: const [
            Tab(text: 'Students'),
            Tab(text: 'Teachers'),
            Tab(text: 'Staff'),
          ],
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildStudentAttendanceTab(),
            _buildTeacherAttendanceTab(),
            _buildStaffAttendanceTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentAttendanceTab() {
    return Column(
      children: [
        Container(
          color: AppColors.cardWhite,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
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
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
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
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Student>>(
            stream: StudentRepository.watchStudents(
              grade: _gradeFilter,
              section: _sectionFilter,
              status: 'Active',
            ),
            builder: (context, stuSnap) {
              if (stuSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (stuSnap.hasError) {
                return ErrorStateView(error: stuSnap.error!);
              }
              final students = stuSnap.data ?? const [];
              if (students.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.school_outlined,
                  title: 'No Students Found',
                  message:
                      'No active students match the selected class and section.',
                );
              }
              return StreamBuilder<List<AttendanceRecordModel>>(
                stream: AttendanceRepository.watchAttendanceByDate(
                  dateKey: _dateKey,
                  targetType: 'student',
                  grade: _gradeFilter,
                  section: _sectionFilter,
                ),
                builder: (context, attSnap) {
                  final existingMap = <String, AttendanceRecordModel>{
                    for (final r in (attSnap.data ?? const [])) r.targetId: r,
                  };
                  return _buildRosterSection(
                    items: students
                        .map((s) => _AttendanceRowTarget(
                              id: s.id,
                              type: 'student',
                              name: s.name,
                              code: 'Roll ${s.rollNumber} • ${s.classDisplay}',
                              rollOrEmpId: s.rollNumber,
                              grade: s.grade,
                              section: s.section,
                            ))
                        .toList(),
                    existingMap: existingMap,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTeacherAttendanceTab() {
    return StreamBuilder<List<Teacher>>(
      stream: TeacherRepository.watchTeachers(),
      builder: (context, tSnap) {
        if (tSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (tSnap.hasError) {
          return ErrorStateView(error: tSnap.error!);
        }
        final teachers = (tSnap.data ?? const [])
            .where((t) => t.employmentStatus != 'Inactive')
            .toList();
        if (teachers.isEmpty) {
          return const EmptyStateView(
            icon: Icons.badge_outlined,
            title: 'No Teachers Found',
            message: 'Add teachers first to manage teacher attendance.',
          );
        }
        return StreamBuilder<List<AttendanceRecordModel>>(
          stream: AttendanceRepository.watchAttendanceByDate(
            dateKey: _dateKey,
            targetType: 'teacher',
          ),
          builder: (context, attSnap) {
            final existingMap = <String, AttendanceRecordModel>{
              for (final r in (attSnap.data ?? const [])) r.targetId: r,
            };
            return _buildRosterSection(
              items: teachers
                  .map((t) => _AttendanceRowTarget(
                        id: t.id,
                        type: 'teacher',
                        name: t.name,
                        code: '${t.employeeId} • ${t.subject}',
                        rollOrEmpId: t.employeeId,
                      ))
                  .toList(),
              existingMap: existingMap,
            );
          },
        );
      },
    );
  }

  Widget _buildStaffAttendanceTab() {
    return StreamBuilder<List<StaffModel>>(
      stream: StaffRepository.watchStaff(),
      builder: (context, sSnap) {
        if (sSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (sSnap.hasError) {
          return ErrorStateView(error: sSnap.error!);
        }
        final staffList = (sSnap.data ?? const [])
            .where((s) => s.employmentStatus != 'Inactive')
            .toList();
        if (staffList.isEmpty) {
          return const EmptyStateView(
            icon: Icons.support_agent_rounded,
            title: 'No Staff Found',
            message: 'Add non-teaching staff records to track staff attendance.',
          );
        }
        return StreamBuilder<List<AttendanceRecordModel>>(
          stream: AttendanceRepository.watchAttendanceByDate(
            dateKey: _dateKey,
            targetType: 'staff',
          ),
          builder: (context, attSnap) {
            final existingMap = <String, AttendanceRecordModel>{
              for (final r in (attSnap.data ?? const [])) r.targetId: r,
            };
            return _buildRosterSection(
              items: staffList
                  .map((st) => _AttendanceRowTarget(
                        id: st.id,
                        type: 'staff',
                        name: st.name,
                        code: '${st.employeeId} • ${st.department}',
                        rollOrEmpId: st.employeeId,
                      ))
                  .toList(),
              existingMap: existingMap,
            );
          },
        );
      },
    );
  }

  Widget _buildRosterSection({
    required List<_AttendanceRowTarget> items,
    required Map<String, AttendanceRecordModel> existingMap,
  }) {
    final actor = SessionController.instance.user;

    AttendanceStatus statusFor(_AttendanceRowTarget t) {
      final key = '${t.type}_${t.id}_$_dateKey';
      return _draftStatuses[key] ??
          existingMap[t.id]?.status ??
          AttendanceStatus.present;
    }

    final presentCount =
        items.where((i) => statusFor(i) == AttendanceStatus.present).length;
    final absentCount =
        items.where((i) => statusFor(i) == AttendanceStatus.absent).length;
    final lateCount =
        items.where((i) => statusFor(i) == AttendanceStatus.late).length;
    final leaveCount =
        items.where((i) => statusFor(i) == AttendanceStatus.leave).length;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.darkNavy,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 12,
            runSpacing: 6,
            children: [
              _summaryChip('Present', presentCount, AppColors.successGreen),
              _summaryChip('Absent', absentCount, AppColors.primaryRed),
              _summaryChip('Late', lateCount, AppColors.warningAmber),
              _summaryChip('Leave', leaveCount, AppColors.infoBlue),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              final key = '${item.type}_${item.id}_$_dateKey';
              final currentStatus = statusFor(item);
              final isSaved = existingMap.containsKey(item.id);

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14),
                                ),
                                Text(
                                  item.code,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSaved)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'SAVED',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.successGreen,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: AttendanceStatus.values.map((st) {
                          final sel = currentStatus == st;
                          return ChoiceChip(
                            label: Text(st.label),
                            selected: sel,
                            selectedColor: AppColors.primaryRed,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: sel ? Colors.white : AppColors.primaryText,
                            ),
                            onSelected: _isAdmin
                                ? (_) => setState(() => _draftStatuses[key] = st)
                                : null,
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
        if (_isAdmin)
          Container(
            padding: const EdgeInsets.all(14),
            color: AppColors.cardWhite,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving
                    ? null
                    : () {
                        final records = items.map((item) {
                          return AttendanceRecordModel(
                            id: '',
                            targetId: item.id,
                            targetType: item.type,
                            targetName: item.name,
                            rollOrEmpId: item.rollOrEmpId,
                            grade: item.grade,
                            section: item.section,
                            dateKey: _dateKey,
                            date: _selectedDate,
                            status: statusFor(item),
                            markedByUid: actor?.uid ?? '',
                            markedByName: actor?.name ?? 'Admin',
                          );
                        }).toList();
                        _saveBatch(records);
                      },
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(_isSaving
                    ? 'Saving...'
                    : 'Save Attendance (${items.length})'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _summaryChip(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
              color: color, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}

class _AttendanceRowTarget {
  final String id;
  final String type;
  final String name;
  final String code;
  final String rollOrEmpId;
  final String grade;
  final String section;

  const _AttendanceRowTarget({
    required this.id,
    required this.type,
    required this.name,
    required this.code,
    required this.rollOrEmpId,
    this.grade = '',
    this.section = '',
  });
}
