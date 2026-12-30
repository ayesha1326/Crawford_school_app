import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/data/models/library_book.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class StudentLibraryScreen extends StatefulWidget {
  const StudentLibraryScreen({Key? key}) : super(key: key);

  @override
  State<StudentLibraryScreen> createState() => _StudentLibraryScreenState();
}

class _StudentLibraryScreenState extends State<StudentLibraryScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Science & Physics',
    'Mathematics',
    'English Literature',
    'Computer Science',
    'Chemistry',
    'Pakistan Studies',
  ];

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: PortalRole.values,
      child: ResponsivePortalScaffold(
        activeRoute: AppRoutes.studentLibrary,
        title: 'Crawford Digital Library',
        body: Column(
          children: [
            Container(
              color: AppColors.darkNavy,
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Column(
                children: [
                  TextField(
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim()),
                    style: const TextStyle(
                        color: AppColors.pureWhite, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search title, author or ISBN...',
                      hintStyle:
                          const TextStyle(color: Colors.white54, fontSize: 13),
                      prefixIcon:
                          const Icon(Icons.search_rounded, color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white12,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 32,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final cat = _categories[index];
                        final isSel = _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSel
                                    ? AppColors.pureWhite
                                    : Colors.white70,
                              ),
                            ),
                            selected: isSel,
                            selectedColor: AppColors.primaryRed,
                            backgroundColor: Colors.white10,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<LibraryBook>>(
                stream: AcademicExtrasRepository.watchLibraryBooks(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(error: snapshot.error!);
                  }
                  final allBooks = snapshot.data ?? const [];
                  final q = _searchQuery.toLowerCase();
                  final filtered = allBooks.where((b) {
                    final mSearch = q.isEmpty ||
                        b.title.toLowerCase().contains(q) ||
                        b.author.toLowerCase().contains(q) ||
                        b.isbn.toLowerCase().contains(q);
                    final mCat = _selectedCategory == 'All' ||
                        b.category == _selectedCategory;
                    return mSearch && mCat;
                  }).toList();

                  if (allBooks.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.local_library_outlined,
                      title: 'Library Catalog Empty',
                      message:
                          'Books cataloged by the school librarian will appear here.',
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Books',
                      message: 'Try a different search keyword or category.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildBookCard(filtered[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookCard(LibraryBook book) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 70,
            decoration: BoxDecoration(
              color: AppColors.accentRedLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.menu_book_rounded,
                color: AppColors.primaryRed, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        book.category,
                        style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      book.isAvailable ? 'Available' : 'Issued',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: book.isAvailable
                            ? AppColors.successGreen
                            : AppColors.primaryRed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  book.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${book.author} • ISBN: ${book.isbn}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.secondaryText),
                ),
                if (book.shelfLocation.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Shelf: ${book.shelfLocation}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.darkNavy),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
