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

class StudentAttendanceScreen extends StatefulWidget {
  final bool embedded;
  const StudentAttendanceScreen({Key? key, this.embedded = false})
      : super(key: key);

  @override
  State<StudentAttendanceScreen> createState() =>
      _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen> {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _showCalendar = false;

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final isParent = session.role == PortalRole.parent;

    final content = child == null
        ? const EmptyStateView(
            icon: Icons.event_available_outlined,
            title: 'No Student Profile Selected',
            message: 'Your attendance records will appear here.',
          )
        : StreamBuilder<List<AttendanceRecordModel>>(
            stream: AttendanceRepository.watchTargetAttendance(child.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return ErrorStateView(error: snapshot.error!);
              }
              final allRecords = snapshot.data ?? const [];
              if (allRecords.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.event_available_outlined,
                  title: 'No Attendance Records Yet',
                  message: 'Your attendance records will appear here.',
                );
              }

              final monthRecords = allRecords
                  .where((r) =>
                      r.date.year == _selectedMonth.year &&
                      r.date.month == _selectedMonth.month)
                  .toList();

              final present = allRecords
                  .where((r) => r.status == AttendanceStatus.present)
                  .length;
              final absent = allRecords
                  .where((r) => r.status == AttendanceStatus.absent)
                  .length;
              final late = allRecords
                  .where((r) => r.status == AttendanceStatus.late)
                  .length;
              final leave = allRecords
                  .where((r) => r.status == AttendanceStatus.leave)
                  .length;
              final pct = allRecords.isEmpty
                  ? 0.0
                  : ((present + (late * 0.5)) / allRecords.length) * 100;

              return Column(
                children: [
                  Container(
                    color: AppColors.darkNavy,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _stat('Rate', '${pct.toStringAsFixed(1)}%',
                            Colors.white),
                        _stat('Present', '$present', AppColors.successGreen),
                        _stat('Absent', '$absent', AppColors.primaryRed),
                        _stat('Late', '$late', AppColors.warningAmber),
                        _stat('Leave', '$leave', AppColors.infoBlue),
                      ],
                    ),
                  ),
                  Container(
                    color: AppColors.cardWhite,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded),
                              onPressed: () => setState(() => _selectedMonth =
                                  DateTime(_selectedMonth.year,
                                      _selectedMonth.month - 1)),
                            ),
                            Text(
                              '${_monthName(_selectedMonth.month)} ${_selectedMonth.year}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded),
                              onPressed: () => setState(() => _selectedMonth =
                                  DateTime(_selectedMonth.year,
                                      _selectedMonth.month + 1)),
                            ),
                          ],
                        ),
                        ChoiceChip(
                          label: Text(_showCalendar ? 'List View' : 'Calendar'),
                          selected: _showCalendar,
                          onSelected: (v) => setState(() => _showCalendar = v),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _showCalendar
                        ? _buildCalendarGrid(monthRecords)
                        : (monthRecords.isEmpty
                            ? const EmptyStateView(
                                icon: Icons.event_busy_outlined,
                                title: 'No Records in Selected Month',
                                message:
                                    'Try another month to inspect attendance history.',
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(14),
                                itemCount: monthRecords.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final r = monthRecords[index];
                                  return Card(
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: _statusColor(r.status)
                                            .withValues(alpha: 0.12),
                                        child: Icon(
                                          r.status == AttendanceStatus.present
                                              ? Icons.check_rounded
                                              : r.status ==
                                                      AttendanceStatus.absent
                                                  ? Icons.close_rounded
                                                  : Icons.schedule_rounded,
                                          color: _statusColor(r.status),
                                        ),
                                      ),
                                      title: Text(
                                          AppFormatters.formatDate(r.date),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      subtitle: Text(r.remarks.isEmpty
                                          ? 'Class ${child.classDisplay}${r.subject.isNotEmpty ? " • ${r.subject}" : ""}'
                                          : r.remarks),
                                      trailing: Chip(
                                        label: Text(r.status.label),
                                        backgroundColor: _statusColor(r.status)
                                            .withValues(alpha: 0.12),
                                      ),
                                    ),
                                  );
                                },
                              )),
                  ),
                ],
              );
            },
          );

    if (widget.embedded) {
      return RoleGuard(
        allowedRoles: const [PortalRole.student, PortalRole.parent],
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(child == null
                ? 'Attendance History'
                : '${child.name} • Attendance'),
          ),
          body: content,
        ),
      );
    }

    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: ResponsivePortalScaffold(
        title: child == null
            ? 'Attendance History'
            : '${child.name} • Attendance',
        subtitle: child?.classDisplay ?? 'Daily & Monthly Attendance',
        activeRoute: isParent
            ? AppRoutes.parentAttendance
            : AppRoutes.studentAttendance,
        body: content,
      ),
    );
  }

  Widget _buildCalendarGrid(List<AttendanceRecordModel> monthRecords) {
    final daysInMonth =
        DateUtils.getDaysInMonth(_selectedMonth.year, _selectedMonth.month);
    final byDay = <int, AttendanceRecordModel>{};
    for (final r in monthRecords) {
      byDay[r.date.day] = r;
    }

    return GridView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: daysInMonth,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, idx) {
        final day = idx + 1;
        final rec = byDay[day];
        final color = rec != null ? _statusColor(rec.status) : AppColors.lightGrey;
        return Container(
          decoration: BoxDecoration(
            color: rec != null ? color.withValues(alpha: 0.15) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: rec != null ? color : AppColors.borderGrey),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$day',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 12)),
              if (rec != null)
                Text(
                  rec.status.label[0],
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w800, color: color),
                ),
            ],
          ),
        );
      },
    );
  }

  Color _statusColor(AttendanceStatus status) {
    switch (status) {
      case AttendanceStatus.present:
        return AppColors.successGreen;
      case AttendanceStatus.absent:
        return AppColors.primaryRed;
      case AttendanceStatus.late:
        return AppColors.warningAmber;
      case AttendanceStatus.leave:
        return AppColors.infoBlue;
    }
  }

  String _monthName(int m) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[(m - 1).clamp(0, 11)];
  }

  Widget _stat(String label, String val, Color color) {
    return Column(
      children: [
        Text(val,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w800, fontSize: 16)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}
