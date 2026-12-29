import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/timetable_period.dart';
import 'package:crawford_school_app/data/repositories/timetable_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentTimetableScreen extends StatefulWidget {
  const StudentTimetableScreen({Key? key}) : super(key: key);

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
  static const List<String> _days = [
    'All',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  String _selectedDay = 'All';

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final role = session.role;
    final child = session.selectedChild;

    final Stream<List<TimetablePeriod>> stream;
    if (role == PortalRole.teacher) {
      stream = TimetableRepository.watchAllTimetables(
        teacherUid: session.user?.uid ?? '',
      );
    } else if (child != null) {
      stream = TimetableRepository.watchAllTimetables(
        grade: child.grade,
        section: child.section,
      );
    } else {
      stream = Stream.value(const []);
    }

    final activeRoute = role == PortalRole.teacher
        ? AppRoutes.teacherTimetable
        : (role == PortalRole.parent
            ? AppRoutes.parentTimetable
            : AppRoutes.studentTimetable);

    return RoleGuard(
      allowedRoles: PortalRole.values,
      child: ResponsivePortalScaffold(
        title: role == PortalRole.teacher
            ? 'My Teaching Timetable'
            : (child != null ? '${child.name} • Timetable' : 'Class Timetable'),
        subtitle: role == PortalRole.teacher
            ? 'Assigned teaching periods'
            : (child?.classDisplay ?? 'Weekly class schedule'),
        activeRoute: activeRoute,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _days.map((d) {
                    final sel = _selectedDay == d;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(d),
                        selected: sel,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          color: sel ? Colors.white : AppColors.primaryText,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _selectedDay = d),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<TimetablePeriod>>(
                stream: stream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(error: snapshot.error!);
                  }
                  final all = snapshot.data ?? const [];
                  final list = _selectedDay == 'All'
                      ? all
                      : all
                          .where((p) =>
                              p.day.toLowerCase() == _selectedDay.toLowerCase())
                          .toList();

                  if (list.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.calendar_month_outlined,
                      title: 'No Timetable Entries',
                      message:
                          'Timetable periods will appear here once scheduled by Administration.',
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = list[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: p.isBreak
                                ? AppColors.warningLight
                                : AppColors.accentNavyLight,
                            child: Text(
                              'P${p.periodNumber}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: p.isBreak
                                      ? AppColors.warningAmber
                                      : AppColors.darkNavy,
                                  fontSize: 12),
                            ),
                          ),
                          title: Text('${p.subject} • ${p.day}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${p.startTime} – ${p.endTime} • ${p.room} • ${role == PortalRole.teacher ? "${p.grade}-${p.section}" : p.teacherName}',
                            style: const TextStyle(fontSize: 12),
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
