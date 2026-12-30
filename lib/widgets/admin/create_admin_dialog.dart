import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/repositories/admin_record_repository.dart';

/// Opens a modal form for an authenticated Administrator to create another
/// active Admin account in both Firebase Authentication and Cloud Firestore
/// without logging out the current Admin session.
Future<void> showCreateAdminAccountDialog(BuildContext context) async {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final designationCtrl = TextEditingController(text: 'School Administrator');
  final passwordCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirm = true;
  bool isSaving = false;
  String? errorMessage;

  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accentRedLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: AppColors.primaryRed,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Create Additional Admin',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkNavy,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentNavyLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Creates an active Firebase Authentication & Firestore Admin account while keeping your current Admin session signed in.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.darkNavy,
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.accentRedLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primaryRed.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryDarkRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    enabled: !isSaving,
                    decoration: const InputDecoration(
                      labelText: 'Admin Full Name *',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Admin Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    enabled: !isSaving,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Real Email Address *',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: FormValidators.validateEmail,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: phoneCtrl,
                    enabled: !isSaving,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number *',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: FormValidators.validatePhone,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: designationCtrl,
                    enabled: !isSaving,
                    decoration: const InputDecoration(
                      labelText: 'Designation',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    enabled: !isSaving,
                    obscureText: obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password *',
                      hintText: 'Minimum 6 characters',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setModalState(
                          () => obscurePassword = !obscurePassword,
                        ),
                      ),
                    ),
                    validator: FormValidators.validatePassword,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: confirmCtrl,
                    enabled: !isSaving,
                    obscureText: obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirm Password *',
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setModalState(
                          () => obscureConfirm = !obscureConfirm,
                        ),
                      ),
                    ),
                    validator: (v) {
                      if ((v ?? '').isEmpty) {
                        return 'Please confirm password';
                      }
                      if (v != passwordCtrl.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: isSaving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setModalState(() {
                      isSaving = true;
                      errorMessage = null;
                    });
                    try {
                      final created =
                          await AdminRecordRepository.createAdminAccount(
                        name: nameCtrl.text.trim(),
                        email: emailCtrl.text.trim(),
                        password: passwordCtrl.text,
                        phone: phoneCtrl.text.trim(),
                        designation: designationCtrl.text.trim(),
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Admin account created: ${nameCtrl.text.trim()} (${emailCtrl.text.trim().toLowerCase()}) • ID: ${created.adminId} • UID: ${created.uid}',
                          ),
                          backgroundColor: AppColors.successGreen,
                          duration: const Duration(seconds: 6),
                        ),
                      );
                    } catch (e) {
                      setModalState(() {
                        errorMessage =
                            FirestoreErrorHandler.messageFromException(e);
                        isSaving = false;
                      });
                    }
                  },
            icon: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: Text(isSaving ? 'Creating...' : 'Create Admin Account'),
          ),
        ],
      ),
    ),
  );
}
