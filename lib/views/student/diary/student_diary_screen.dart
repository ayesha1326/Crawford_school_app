import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/widgets/common/attachment_preview_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentDiaryScreen extends StatefulWidget {
  const StudentDiaryScreen({Key? key}) : super(key: key);

  @override
  State<StudentDiaryScreen> createState() => _StudentDiaryScreenState();
}

class _StudentDiaryScreenState extends State<StudentDiaryScreen> {
  String _subjectFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final session = SessionController.instance;
    final child = session.selectedChild;
    final isParent = session.role == PortalRole.parent;

    return RoleGuard(
      allowedRoles: const [PortalRole.student, PortalRole.parent],
      child: ResponsivePortalScaffold(
        title: child == null ? 'Class Diary' : '${child.name} • Class Diary',
        subtitle: child?.classDisplay ?? 'Daily lessons & homework',
        activeRoute:
            isParent ? AppRoutes.parentDiary : AppRoutes.studentDiary,
        body: child == null
            ? const EmptyStateView(
                icon: Icons.auto_stories_outlined,
                title: 'No Student Profile Linked',
                message: 'Class diary entries will appear here once linked.',
              )
            : StreamBuilder<List<ClassDiaryModel>>(
                stream: DiaryRepository.watchDiary(
                  classKey: '${child.grade}-${child.section}',
                  publishedOnly: true,
                ),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ErrorStateView(error: snap.error!);
                  }
                  final all = snap.data ?? const [];
                  if (all.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.auto_stories_outlined,
                      title: 'No Class Diary Entries Yet',
                      message:
                          'Daily class diaries published by your teachers will appear here.',
                    );
                  }

                  final subjects = {
                    'All',
                    ...all.map((d) => d.subject).where((s) => s.isNotEmpty),
                  }.toList();
                  if (!subjects.contains(_subjectFilter)) {
                    _subjectFilter = 'All';
                  }
                  final filtered = _subjectFilter == 'All'
                      ? all
                      : all
                          .where((d) => d.subject == _subjectFilter)
                          .toList();

                  return Column(
                    children: [
                      Container(
                        color: AppColors.cardWhite,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: subjects.map((s) {
                              final sel = _subjectFilter == s;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(s),
                                  selected: sel,
                                  selectedColor: AppColors.primaryRed,
                                  labelStyle: TextStyle(
                                    color: sel
                                        ? Colors.white
                                        : AppColors.primaryText,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _subjectFilter = s),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final d = filtered[index];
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
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            d.subject,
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
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          d.teacherName,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      d.topicTaught,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      d.lessonDetails,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    if (d.homework.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.accentRedLight,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Homework: ${d.homework}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryDarkRed,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (d.teacherRemarks.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Remarks: ${d.teacherRemarks}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                    if (d.attachmentUrls.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: List.generate(
                                          d.attachmentUrls.length,
                                          (attIdx) {
                                            final url =
                                                d.attachmentUrls[attIdx];
                                            final name = attIdx <
                                                    d.attachmentNames.length
                                                ? d.attachmentNames[attIdx]
                                                : 'Attachment ${attIdx + 1}';
                                            return ActionChip(
                                              avatar: const Icon(
                                                Icons.attach_file_rounded,
                                                size: 16,
                                                color: AppColors.primaryRed,
                                              ),
                                              label: Text(name,
                                                  style: const TextStyle(
                                                      fontSize: 11.5)),
                                              onPressed: () =>
                                                  showAttachmentPreviewDialog(
                                                context,
                                                title:
                                                    '${d.subject} Diary Attachment',
                                                url: url,
                                                fileName: name,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ] else if (d.attachmentNames.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        'Attachments: ${d.attachmentNames.join(", ")}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.infoBlue,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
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
