import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class TeacherAttendanceHistoryScreen extends StatefulWidget {
  const TeacherAttendanceHistoryScreen({Key? key}) : super(key: key);

  @override
  State<TeacherAttendanceHistoryScreen> createState() =>
      _TeacherAttendanceHistoryScreenState();
}

class _TeacherAttendanceHistoryScreenState
    extends State<TeacherAttendanceHistoryScreen> {
  String? _selectedClassKey;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final teacher = SessionController.instance.teacherProfile;
    final assignedClasses = teacher?.assignedClasses ?? const <String>[];
    if (_selectedClassKey == null && assignedClasses.isNotEmpty) {
      _selectedClassKey = assignedClasses.first;
    }

    final parts = (_selectedClassKey ?? '').split('-');
    final grade = parts.isNotEmpty ? parts.first : '';
    final section = parts.length > 1 ? parts.last : 'A';

    return RoleGuard(
      allowedRoles: const [PortalRole.teacher],
      child: ResponsivePortalScaffold(
        title: 'Attendance History & Reports',
        subtitle: 'Daily & monthly attendance summary for your classes',
        activeRoute: AppRoutes.teacherAttendanceHistory,
        body: assignedClasses.isEmpty
            ? const EmptyStateView(
                icon: Icons.meeting_room_outlined,
                title: 'No Assigned Classes',
                message: 'No classes are assigned to your profile yet.',
              )
            : Column(
                children: [
                  Container(
                    color: AppColors.cardWhite,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: assignedClasses.contains(_selectedClassKey)
                                ? _selectedClassKey
                                : assignedClasses.first,
                            isExpanded: true,
                            decoration:
                                const InputDecoration(labelText: 'Class'),
                            items: assignedClasses
                                .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c,
                                        overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _selectedClassKey = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _selectedMonth,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setState(() => _selectedMonth =
                                    DateTime(picked.year, picked.month));
                              }
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 17),
                            label: Text(
                              '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: StreamBuilder<List<AttendanceRecordModel>>(
                      stream: AttendanceRepository.watchClassAttendanceHistory(
                        grade: grade,
                        section: section,
                      ),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (snap.hasError) {
                          return ErrorStateView(error: snap.error!);
                        }
                        final records = (snap.data ?? const [])
                            .where((r) =>
                                r.date.year == _selectedMonth.year &&
                                r.date.month == _selectedMonth.month)
                            .toList();

                        if (records.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.event_busy_outlined,
                            title: 'No Attendance Records for Month',
                            message:
                                'Attendance marked for this class and month will appear here.',
                          );
                        }

                        final present = records
                            .where((r) => r.status == AttendanceStatus.present)
                            .length;
                        final absent = records
                            .where((r) => r.status == AttendanceStatus.absent)
                            .length;
                        final leave = records
                            .where((r) =>
                                r.status == AttendanceStatus.leave ||
                                r.status == AttendanceStatus.late)
                            .length;
                        final pct = (present / records.length) * 100;

                        return ListView(
                          padding: const EdgeInsets.all(14),
                          children: [
                            Card(
                              color: AppColors.darkNavy,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _metric('Rate',
                                        '${pct.toStringAsFixed(1)}%', Colors.white),
                                    _metric('Present', '$present',
                                        AppColors.successGreen),
                                    _metric('Absent', '$absent',
                                        AppColors.primaryRed),
                                    _metric('Leave/Late', '$leave',
                                        AppColors.warningAmber),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...records.map((r) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    title: Text(
                                      '${r.targetName} (Roll ${r.rollOrEmpId})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    subtitle: Text(
                                      '${AppFormatters.formatDate(r.date)}${r.subject.isNotEmpty ? " • ${r.subject}" : ""}',
                                    ),
                                    trailing: Chip(
                                      label: Text(r.status.label),
                                    ),
                                  ),
                                )),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _metric(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 16)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}
