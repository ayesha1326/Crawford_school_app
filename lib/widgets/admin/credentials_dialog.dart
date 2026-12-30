import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';

/// Displays newly created login credentials once to Admin without storing
/// plain-text passwords in Firestore.
Future<void> showGeneratedCredentialsDialog(
  BuildContext context, {
  required String roleLabel,
  required String fullName,
  required String email,
  String username = '',
  required String password,
}) async {
  final referenceCode = username.trim().toUpperCase();

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.verified_user_rounded, color: AppColors.successGreen),
          const SizedBox(width: 8),
          Expanded(
            child: Text('$roleLabel Account Created',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share these initial credentials securely with $fullName. For security, this password is NOT saved in Firestore and cannot be viewed again.',
              style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightGrey,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderGrey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Login Email: $email',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppColors.darkNavy)),
                  if (referenceCode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Student Reference Code: $referenceCode',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.secondaryText)),
                  ],
                  const SizedBox(height: 6),
                  Text('Temporary Password: $password',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.primaryRed)),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy'),
          onPressed: () {
            Clipboard.setData(ClipboardData(
                text:
                    'Crawford Grammar School ($roleLabel)\nLogin Email: $email\nTemporary Password: $password${referenceCode.isNotEmpty ? "\nReference Code: $referenceCode" : ""}'));
            ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(
                content: Text('Credentials copied to clipboard.'),
                backgroundColor: AppColors.darkNavy,
              ),
            );
          },
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
