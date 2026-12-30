import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/constants/asset_paths.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/responsive.dart';
import 'package:crawford_school_app/data/models/gallery_item_model.dart';
import 'package:crawford_school_app/data/repositories/gallery_repository.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/safe_image.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({Key? key}) : super(key: key);

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  String _selectedCategory = 'All';

  static const List<Map<String, dynamic>> _campusShowcase = [
    {
      'title': 'Campus Architecture',
      'category': 'Infrastructure',
      'description': 'Crawford Grammar School main academic wing',
      'asset': AssetPaths.schoolBuilding,
      'icon': Icons.apartment_rounded,
    },
    {
      'title': 'Science Olympiad',
      'category': 'Academics & STEM',
      'description': 'Hands-on laboratory experimentation and STEM fairs',
      'asset': AssetPaths.scienceLab,
      'icon': Icons.biotech_rounded,
    },
    {
      'title': 'Annual Sports Day',
      'category': 'Athletics',
      'description': 'Inter-house sports championship on the school grounds',
      'asset': AssetPaths.sports,
      'icon': Icons.sports_tennis_rounded,
    },
    {
      'title': 'Computer & Robotics Lab',
      'category': 'Innovation',
      'description': 'Computing and digital engineering laboratory',
      'asset': AssetPaths.computerLab,
      'icon': Icons.precision_manufacturing_rounded,
    },
    {
      'title': 'Classrooms & Learning',
      'category': 'Academics',
      'description': 'Interactive classroom instruction',
      'asset': AssetPaths.classroom,
      'icon': Icons.school_rounded,
    },
    {
      'title': 'Graduation & Auditorium',
      'category': 'Ceremony',
      'description': 'Annual convocation and academic prize distribution',
      'asset': AssetPaths.auditorium,
      'icon': Icons.celebration_rounded,
    },
  ];

  void _openViewer({
    required String title,
    required String category,
    required String description,
    String? networkUrl,
    String? assetPath,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: networkUrl != null && networkUrl.isNotEmpty
                    ? Image.network(
                        networkUrl,
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 240,
                          color: AppColors.darkNavy,
                          child: const Center(
                            child: Icon(Icons.broken_image_outlined,
                                color: Colors.white54, size: 48),
                          ),
                        ),
                      )
                    : SafeImage(
                        assetPath: assetPath ?? AssetPaths.schoolBuilding,
                        width: double.infinity,
                        height: 320,
                        fit: BoxFit.cover,
                        fallbackIcon: Icons.photo_library_outlined,
                        label: title,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800),
              ),
              Text(
                category,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              if (description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    description,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = StreamBuilder<List<GalleryItemModel>>(
      stream: GalleryRepository.watchGallery(publishedOnly: true),
      builder: (context, snap) {
        final uploaded = snap.data ?? const [];
        final allEntries = <_GalleryDisplayItem>[
          ...uploaded.map((g) => _GalleryDisplayItem(
                title: g.title,
                category: g.category,
                description: g.description,
                networkUrl: g.imageUrl,
              )),
          ..._campusShowcase.map((m) => _GalleryDisplayItem(
                title: m['title'] as String,
                category: m['category'] as String,
                description: m['description'] as String,
                assetPath: m['asset'] as String,
                icon: m['icon'] as IconData,
              )),
        ];

        final categories = <String>{
          'All',
          ...allEntries.map((e) => e.category),
        }.toList();

        final filtered = _selectedCategory == 'All'
            ? allEntries
            : allEntries
                .where((e) => e.category == _selectedCategory)
                .toList();

        return Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.cardWhite,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((c) {
                    final sel = _selectedCategory == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: sel,
                        selectedColor: AppColors.primaryRed,
                        labelStyle: TextStyle(
                          color: sel ? Colors.white : AppColors.primaryText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedCategory = c),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: AppResponsive.isDesktop(context)
                      ? 4
                      : (AppResponsive.isTablet(context) ? 3 : 2),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 196,
                ),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  return InkWell(
                    onTap: () => _openViewer(
                      title: item.title,
                      category: item.category,
                      description: item.description,
                      networkUrl: item.networkUrl,
                      assetPath: item.assetPath,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardWhite,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderGrey),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(15)),
                              child: item.networkUrl != null &&
                                      item.networkUrl!.isNotEmpty
                                  ? Image.network(
                                      item.networkUrl!,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Center(
                                        child: Icon(
                                            Icons.broken_image_outlined,
                                            color: AppColors.secondaryText),
                                      ),
                                    )
                                  : SafeImage(
                                      assetPath: item.assetPath ??
                                          AssetPaths.schoolBuilding,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      fallbackIcon: item.icon ??
                                          Icons.photo_library_outlined,
                                      label: item.title,
                                    ),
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
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  item.category,
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.secondaryText),
                                ),
                              ],
                            ),
                          ),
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
    );

    if (SessionController.instance.isAuthenticated) {
      return ResponsivePortalScaffold(
        activeRoute: AppRoutes.gallery,
        title: 'Campus Photo Gallery',
        subtitle: 'Published school gallery & campus life',
        body: content,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Campus Photo Gallery')),
      body: content,
    );
  }
}

class _GalleryDisplayItem {
  final String title;
  final String category;
  final String description;
  final String? networkUrl;
  final String? assetPath;
  final IconData? icon;

  const _GalleryDisplayItem({
    required this.title,
    required this.category,
    required this.description,
    this.networkUrl,
    this.assetPath,
    this.icon,
  });
}
