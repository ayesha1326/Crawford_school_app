import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseInitializer.initialize();
  runApp(const CrawfordSchoolApp());
}
