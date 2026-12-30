import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/viewmodels/gallery/gallery_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({Key? key}) : super(key: key);

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  Future<void> _openEventForm([SchoolEvent? existing]) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final catCtrl =
        TextEditingController(text: existing?.category ?? 'Academic Event');
    final dateCtrl = TextEditingController(
        text: existing?.date ?? AppFormatters.toDateKey(DateTime.now()));
    final timeCtrl =
        TextEditingController(text: existing?.time ?? '09:00 AM');
    final venueCtrl =
        TextEditingController(text: existing?.location ?? 'Main Auditorium');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String audience = existing?.targetAudience ?? 'all';
    String imageUrl = existing?.imageUrl ?? '';
    bool isPublished = existing?.isPublished ?? true;
    bool isUploading = false;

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
                    existing == null ? 'Create School Event' : 'Edit Event',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Event Title *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: catCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Category'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: audience,
                          decoration: const InputDecoration(
                              labelText: 'Target Audience'),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('All')),
                            DropdownMenuItem(
                                value: 'students', child: Text('Students')),
                            DropdownMenuItem(
                                value: 'parents', child: Text('Parents')),
                            DropdownMenuItem(
                                value: 'teachers', child: Text('Teachers')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => audience = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: dateCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Date *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Date'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: timeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Time *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Time'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: venueCtrl,
                    decoration: const InputDecoration(labelText: 'Venue *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Venue'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Description *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Description'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: isUploading
                        ? null
                        : () async {
                            final picked = await StorageService.pickImage();
                            if (picked == null) return;
                            setModalState(() => isUploading = true);
                            try {
                              final res = await StorageService.uploadImageFile(
                                file: picked,
                                storageFolder: 'events',
                                fileNamePrefix: 'event',
                              );
                              setModalState(() => imageUrl = res.url);
                            } finally {
                              if (context.mounted) {
                                setModalState(() => isUploading = false);
                              }
                            }
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(isUploading
                        ? 'Uploading...'
                        : (imageUrl.isEmpty
                            ? 'Upload Event Banner (Optional)'
                            : 'Banner Attached ✓')),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Published'),
                    value: isPublished,
                    activeColor: AppColors.successGreen,
                    onChanged: (v) => setModalState(() => isPublished = v),
                  ),
                  const SizedBox(height: 14),
                  Consumer<GalleryViewModel>(
                    builder: (_, vm, __) => SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: vm.isSaving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                final ok = await vm.saveEvent(
                                  SchoolEvent(
                                    id: existing?.id ?? '',
                                    title: titleCtrl.text.trim(),
                                    category: catCtrl.text.trim(),
                                    date: dateCtrl.text.trim(),
                                    time: timeCtrl.text.trim(),
                                    location: venueCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    targetAudience: audience,
                                    imageUrl: imageUrl,
                                    isPublished: isPublished,
                                  ),
                                );
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Event saved.'
                                        : (vm.errorMessage ?? 'Save failed.')),
                                    backgroundColor: ok
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                );
                              },
                        child: const Text('Save Event'),
                      ),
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
    final vm = context.watch<GalleryViewModel>();

    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'School Events Management',
        subtitle: 'Create, publish, and schedule school events',
        activeRoute: AppRoutes.adminEvents,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Event'),
          onPressed: () => _openEventForm(),
        ),
        body: StreamBuilder<List<SchoolEvent>>(
          stream: vm.watchEvents(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final events = snap.data ?? const [];
            if (events.isEmpty) {
              return EmptyStateView(
                icon: Icons.event_outlined,
                title: 'No School Events Scheduled',
                message: 'Create campus events to notify students, parents, and faculty.',
                actionLabel: 'Create Event',
                onAction: () => _openEventForm(),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final e = events[index];
                return Card(
                  child: ListTile(
                    leading: e.imageUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(e.imageUrl,
                                width: 54, height: 54, fit: BoxFit.cover),
                          )
                        : const CircleAvatar(
                            backgroundColor: AppColors.accentRedLight,
                            child: Icon(Icons.event_rounded,
                                color: AppColors.primaryRed),
                          ),
                    title: Text(e.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${e.date} • ${e.time} • ${e.location} (${e.targetAudience})\n${e.description}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openEventForm(e),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.primaryRed),
                          onPressed: () => vm.deleteEvent(e.id),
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
    );
  }
}
