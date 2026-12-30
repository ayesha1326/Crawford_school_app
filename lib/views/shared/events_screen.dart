import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final body = StreamBuilder<List<SchoolEvent>>(
      stream: AcademicExtrasRepository.watchEvents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorStateView(error: snapshot.error!);
        }
        final role = SessionController.instance.role?.firestoreValue;
        final events = (snapshot.data ?? const []).where((e) {
          if (!e.isPublished) return false;
          if (role == null || e.targetAudience == 'all') return true;
          return e.targetAudience == role;
        }).toList();

        if (events.isEmpty) {
          return const EmptyStateView(
            icon: Icons.event_outlined,
            title: 'No Upcoming Events Scheduled',
            message:
                'Official Crawford Grammar School events and campus activities will appear here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final e = events[index];
            return Card(
              child: ListTile(
                leading: e.imageUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          e.imageUrl,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const CircleAvatar(
                            backgroundColor: AppColors.accentRedLight,
                            child: Icon(Icons.event_rounded,
                                color: AppColors.primaryRed),
                          ),
                        ),
                      )
                    : const CircleAvatar(
                        backgroundColor: AppColors.accentRedLight,
                        child: Icon(Icons.event_rounded,
                            color: AppColors.primaryRed),
                      ),
                title: Text(e.title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${e.date} • ${e.time} • ${e.location}\n${e.description}',
                  style: const TextStyle(fontSize: 12.5),
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );

    if (SessionController.instance.isAuthenticated) {
      return ResponsivePortalScaffold(
        activeRoute: AppRoutes.events,
        title: 'School Events',
        subtitle: 'Academic calendar & campus celebrations',
        body: body,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('School Events')),
      body: body,
    );
  }
}
