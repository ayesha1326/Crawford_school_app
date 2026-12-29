import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/textbook_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminTextbooksScreen extends StatefulWidget {
  const AdminTextbooksScreen({Key? key}) : super(key: key);

  @override
  State<AdminTextbooksScreen> createState() => _AdminTextbooksScreenState();
}

class _AdminTextbooksScreenState extends State<AdminTextbooksScreen> {
  String _search = '';
  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _openForm([TextbookStock? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
    final pubCtrl = TextEditingController(text: existing?.publisher ?? '');
    final totalCtrl = TextEditingController(
        text: existing != null ? existing.totalCopies.toString() : '50');
    final availCtrl = TextEditingController(
        text: existing != null ? existing.availableCopies.toString() : '50');
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.pricePerCopy.toStringAsFixed(0) : '');
    String grade = existing?.grade ?? 'Grade 10';
    bool isSaving = false;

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
                children: [
                  Text(
                    isEditing ? 'Edit Textbook Stock' : 'Add Textbook Stock',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkNavy),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Book Title *'),
                    validator: (v) => FormValidators.textLength(v,
                        fieldName: 'Title', minLength: 2, maxLength: 100),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: AppConstants.grades.contains(grade)
                              ? grade
                              : AppConstants.grades.first,
                          decoration: const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => grade = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: subjectCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Subject *'),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Subject'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pubCtrl,
                    decoration: const InputDecoration(labelText: 'Publisher *'),
                    validator: (v) => FormValidators.requiredField(v,
                        fieldName: 'Publisher'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: totalCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Total Copies *'),
                          validator: (v) => FormValidators.validateNumericRange(
                              v,
                              fieldName: 'Total copies',
                              min: 0,
                              allowDecimal: false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: availCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Available Copies *'),
                          validator: (v) => FormValidators.validateNumericRange(
                              v,
                              fieldName: 'Available copies',
                              min: 0,
                              allowDecimal: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Price Per Copy (PKR) *'),
                    validator: (v) => FormValidators.validateNumericRange(v,
                        fieldName: 'Price', min: 0),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              final tot = int.parse(totalCtrl.text.trim());
                              final avail = int.parse(availCtrl.text.trim());
                              if (avail > tot) {
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Available copies cannot exceed total copies.'),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                                return;
                              }
                              setModalState(() => isSaving = true);
                              try {
                                final model = TextbookStock(
                                  id: existing?.id ?? '',
                                  title: titleCtrl.text.trim(),
                                  grade: grade,
                                  subject: subjectCtrl.text.trim(),
                                  publisher: pubCtrl.text.trim(),
                                  totalCopies: tot,
                                  availableCopies: avail,
                                  issuedCopies: tot - avail,
                                  pricePerCopy:
                                      double.parse(priceCtrl.text.trim()),
                                );
                                if (isEditing) {
                                  await AcademicExtrasRepository.updateTextbook(
                                      model);
                                } else {
                                  await AcademicExtrasRepository.createTextbook(
                                      model);
                                }
                                if (!mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Textbook stock saved.'),
                                    backgroundColor: AppColors.successGreen,
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: Text(FirestoreErrorHandler
                                        .messageFromException(e)),
                                    backgroundColor: AppColors.primaryRed,
                                  ),
                                );
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSaving = false);
                                }
                              }
                            },
                      child: const Text('Save Textbook'),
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
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'School Textbook Stock',
        subtitle: 'Curriculum book inventory & availability',
        activeRoute: AppRoutes.adminTextbooks,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Textbook'),
                onPressed: () => _openForm(),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: (v) => setState(() => _search = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search textbooks by title, subject or publisher...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<TextbookStock>>(
                stream: AcademicExtrasRepository.watchTextbooks(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(error: snapshot.error!);
                  }
                  final all = snapshot.data ?? const [];
                  final q = _search.toLowerCase();
                  final filtered = all.where((b) {
                    if (q.isEmpty) return true;
                    return b.title.toLowerCase().contains(q) ||
                        b.subject.toLowerCase().contains(q) ||
                        b.publisher.toLowerCase().contains(q);
                  }).toList();

                  if (all.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.menu_book_outlined,
                      title: 'No Textbooks Added Yet',
                      message: 'Add curriculum textbooks to track stock copies.',
                      actionLabel: _isAdmin ? 'Add First Textbook' : null,
                      onAction: _isAdmin ? () => _openForm() : null,
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Textbooks',
                      message: 'Try a different search keyword.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final b = filtered[index];
                      return Card(
                        child: ListTile(
                          onTap: _isAdmin ? () => _openForm(b) : null,
                          title: Text('${b.title} (${b.grade})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${b.subject} • ${b.publisher}\nAvail: ${b.availableCopies} / ${b.totalCopies} • ${AppFormatters.pkr(b.pricePerCopy)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: _isAdmin
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.primaryRed),
                                  onPressed: () async {
                                    final ok = await showConfirmDeleteDialog(
                                      context,
                                      title: 'Delete Textbook',
                                      message: 'Delete "${b.title}"?',
                                    );
                                    if (ok) {
                                      await AcademicExtrasRepository
                                          .deleteTextbook(b.id);
                                    }
                                  },
                                )
                              : null,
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
