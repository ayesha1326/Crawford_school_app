import 'package:flutter/material.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';

class MessagesChatScreen extends StatelessWidget {
  const MessagesChatScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Contact School Office')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.accentRedLight,
                child: Icon(Icons.phone_rounded, color: AppColors.primaryRed),
              ),
              title: const Text('Main Office Phone',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(AppConstants.schoolPhone),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.accentNavyLight,
                child: Icon(Icons.email_outlined, color: AppColors.darkNavy),
              ),
              title: const Text('Official Email',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(AppConstants.schoolEmail),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.accentNavyLight,
                child: Icon(Icons.schedule_rounded, color: AppColors.darkNavy),
              ),
              title: const Text('Office Hours',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(AppConstants.schoolOfficeHours),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.accentNavyLight,
                child:
                    Icon(Icons.location_on_outlined, color: AppColors.darkNavy),
              ),
              title: const Text('Campus Address',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text(AppConstants.schoolAddress),
            ),
          ),
        ],
      ),
    );
  }
}
