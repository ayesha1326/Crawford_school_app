import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/gallery_item_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/viewmodels/gallery/gallery_view_model.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminGalleryScreen extends StatefulWidget {
  const AdminGalleryScreen({Key? key}) : super(key: key);

  @override
  State<AdminGalleryScreen> createState() => _AdminGalleryScreenState();
}

class _AdminGalleryScreenState extends State<AdminGalleryScreen> {
  static const List<String> _categories = [
    'Campus',
    'Academics & STEM',
    'Sports & Athletics',
    'Events & Ceremonies',
    'Classrooms & Labs',
    'Achievements',
  ];

  Future<void> _openUploadDialog([GalleryItemModel? existing]) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String category = existing?.category ?? _categories.first;
    bool isPublished = existing?.isPublished ?? true;
    List<XFile> pickedFiles = [];
    String existingImageUrl = existing?.imageUrl ?? '';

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
                        ? 'Upload School Gallery Images'
                        : 'Edit Gallery Item',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (existing == null)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final files = await StorageService.pickMultipleImages();
                        if (files.isNotEmpty) {
                          setModalState(() => pickedFiles = files);
                        }
                      },
                      icon: const Icon(Icons.add_photo_alternate_rounded),
                      label: Text(pickedFiles.isEmpty
                          ? 'Select One or Multiple Images *'
                          : '${pickedFiles.length} image(s) selected'),
                    ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                    validator: (v) =>
                        FormValidators.requiredField(v, fieldName: 'Title'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _categories.contains(category)
                        ? category
                        : _categories.first,
                    decoration: const InputDecoration(labelText: 'Category *'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Publish Immediately'),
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
                                final user = SessionController.instance.user;
                                if (existing != null) {
                                  await vm.saveGalleryItem(
                                    existing.copyWith(
                                      title: titleCtrl.text.trim(),
                                      category: category,
                                      description: descCtrl.text.trim(),
                                      imageUrl: existingImageUrl,
                                      isPublished: isPublished,
                                    ),
                                  );
                                } else {
                                  if (pickedFiles.isEmpty) {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Please select at least one image.'),
                                        backgroundColor: AppColors.primaryRed,
                                      ),
                                    );
                                    return;
                                  }
                                  final urls =
                                      await vm.uploadMultipleGalleryImages(
                                    pickedFiles,
                                    titleCtrl.text.trim(),
                                  );
                                  for (int i = 0; i < urls.length; i++) {
                                    final itemTitle = urls.length == 1
                                        ? titleCtrl.text.trim()
                                        : '${titleCtrl.text.trim()} (${i + 1})';
                                    await vm.saveGalleryItem(
                                      GalleryItemModel(
                                        title: itemTitle,
                                        category: category,
                                        description: descCtrl.text.trim(),
                                        imageUrl: urls[i],
                                        isPublished: isPublished,
                                        uploadedByUid: user?.uid ?? '',
                                        uploadedByName: user?.name ?? 'Admin',
                                      ),
                                    );
                                  }
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Gallery updated.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              },
                        child: Text(vm.isSaving
                            ? 'Uploading...'
                            : (existing == null
                                ? 'Upload to Gallery'
                                : 'Save Changes')),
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
        title: 'School Gallery Management',
        subtitle: 'Upload, categorize, publish, and manage campus photos',
        activeRoute: AppRoutes.adminGallery,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryRed,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_photo_alternate_rounded),
          label: const Text('Upload Photos'),
          onPressed: () => _openUploadDialog(),
        ),
        body: StreamBuilder<List<GalleryItemModel>>(
          stream: vm.watchGallery(publishedOnly: false),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ErrorStateView(error: snap.error!);
            }
            final items = snap.data ?? const [];
            if (items.isEmpty) {
              return EmptyStateView(
                icon: Icons.photo_library_outlined,
                title: 'No Gallery Photos Uploaded Yet',
                message:
                    'Upload school campus, sports, science fair, and convocation photos to Firebase Storage.',
                actionLabel: 'Upload First Photo',
                onAction: () => _openUploadDialog(),
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: AppResponsive.gridColumns(
                  context,
                  mobile: 2,
                  tablet: 3,
                  desktop: 4,
                ),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 230,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              item.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image_outlined)),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: item.isPublished
                                      ? AppColors.successGreen
                                      : AppColors.darkNavy,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.isPublished ? 'PUBLISHED' : 'HIDDEN',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            Text(
                              item.category,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.secondaryText),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(4),
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    item.isPublished
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () => vm.togglePublish(
                                      item.id, !item.isPublished),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(4),
                                  visualDensity: VisualDensity.compact,
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () => _openUploadDialog(item),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(4),
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.primaryRed, size: 18),
                                  onPressed: () => vm.deleteGalleryItem(item.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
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
