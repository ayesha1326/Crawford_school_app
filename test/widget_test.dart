import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/app/app_theme.dart';
import 'package:crawford_school_app/app/portal_nav_items.dart';
import 'package:crawford_school_app/core/constants/admin_security_config.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/admin_record_model.dart';
import 'package:crawford_school_app/data/models/app_user.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/principal_model.dart';
import 'package:crawford_school_app/data/models/school_settings_model.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/models/study_material_model.dart';
import 'package:crawford_school_app/data/models/user_task_model.dart';
import 'package:crawford_school_app/views/auth/forgot_password_screen.dart';
import 'package:crawford_school_app/views/auth/login_screen.dart';
import 'package:crawford_school_app/views/auth/register_screen.dart';
import 'package:crawford_school_app/views/public/about_school_screen.dart';
import 'package:crawford_school_app/views/public/onboarding_screen.dart';
import 'package:crawford_school_app/views/public/role_selection_screen.dart';
import 'package:crawford_school_app/views/public/welcome_screen.dart';
import 'package:crawford_school_app/widgets/admin/create_admin_dialog.dart';
import 'package:crawford_school_app/widgets/admin/credentials_dialog.dart';
import 'package:crawford_school_app/widgets/common/stat_card.dart';

void main() {
  group('FormValidators unit tests', () {
    test('textLength enforces required, min, and max lengths', () {
      expect(FormValidators.textLength('', fieldName: 'Name'), isNotNull);
      expect(
        FormValidators.textLength('A', fieldName: 'Name', minLength: 2, maxLength: 50),
        isNotNull,
      );
      expect(
        FormValidators.textLength('Valid Name', fieldName: 'Name', minLength: 2, maxLength: 50),
        isNull,
      );
    });

    test('validateEmail and validatePhone reject malformed values', () {
      expect(FormValidators.validateEmail('bad-email'), isNotNull);
      expect(FormValidators.validateEmail('admin@crawford.edu.pk'), isNull);
      expect(FormValidators.validatePhone('123'), isNotNull);
      expect(FormValidators.validatePhone('+92 300 1234567'), isNull);
    });

    test('validateObtainedMarks rejects marks above total or negative', () {
      expect(FormValidators.validateObtainedMarks('-5', 100), isNotNull);
      expect(FormValidators.validateObtainedMarks('105', 100), isNotNull);
      expect(FormValidators.validateObtainedMarks('88', 100), isNull);
    });
  });

  group('Model serialization tests', () {
    test('PortalRole parses all 5 roles cleanly', () {
      expect(PortalRole.tryParse('admin'), PortalRole.admin);
      expect(PortalRole.tryParse('principal'), PortalRole.principal);
      expect(PortalRole.tryParse('teacher'), PortalRole.teacher);
      expect(PortalRole.tryParse('parent'), PortalRole.parent);
      expect(PortalRole.tryParse('student'), PortalRole.student);
      expect(PortalRole.tryParse('unknown'), isNull);
    });

    test('AppUser round-trips fromMap/toMap and pending status', () {
      final user = AppUser.fromMap({
        'uid': 'u1',
        'name': 'Admin User',
        'email': 'admin@crawford.edu.pk',
        'phone': '+92 300 1112233',
        'role': 'admin',
        'status': 'active',
        'isActive': true,
      }, id: 'u1');
      expect(user.role, PortalRole.admin);
      expect(user.status, 'active');
      expect(user.isPendingApproval, isFalse);
      final map = user.toMap();
      expect(map['role'], 'admin');
      expect(map['status'], 'active');
      expect(map['email'], 'admin@crawford.edu.pk');

      final pendingTeacher = AppUser.fromMap({
        'uid': 'u2',
        'name': 'Pending Teacher',
        'email': 'teacher@crawford.edu.pk',
        'role': 'teacher',
        'status': 'pending',
        'isActive': false,
      }, id: 'u2');
      expect(pendingTeacher.isPendingApproval, isTrue);
      expect(pendingTeacher.isActive, isFalse);
    });

    test('Student round-trips fromMap/toMap', () {
      final st = Student.fromMap({
        'name': 'Amina Tariq',
        'admissionNumber': 'CGS-2026-001',
        'rollNumber': '01',
        'grade': 'Grade 5',
        'section': 'A',
        'parentName': 'Tariq',
        'parentPhone': '+92 300 1234567',
        'address': 'Karachi',
        'emergencyContact': '+92 300 1234567',
        'monthlyFee': 12000,
      }, id: 's1');
      expect(st.classDisplay, 'Grade 5-A');
      final m = st.toMap();
      expect(m['admissionNumber'], 'CGS-2026-001');
      expect(m['monthlyFee'], 12000.0);
      expect(m.containsKey('createdAt'), isFalse);

      final createMap = st
          .copyWith(classId: 'cls_5a', sectionId: 'A')
          .toMap(isNew: true);
      expect(createMap['classId'], 'cls_5a');
      expect(createMap['sectionId'], 'A');
      expect(createMap.containsKey('createdAt'), isTrue);
      expect(createMap.containsKey('updatedAt'), isTrue);
    });

    test('Student normalizes emails, codes, and multi-parent links', () {
      final st = Student.fromMap({
        'name': 'Ali Ahmed',
        'studentCode': 'st-102',
        'admissionNumber': 'CGS-2026-102',
        'rollNumber': '12',
        'grade': 'Grade 8',
        'section': 'A',
        'studentEmail': '  ALI@CRAWFORD.EDU.PK ',
        'parentId': 'par1',
        'parentIds': ['par1', 'par2'],
        'parentName': 'Ahmed Khan',
        'parentEmail': ' AHMED@GMAIL.COM ',
        'parentPhone': '+92 300 1234567',
        'address': 'Lahore',
        'emergencyContact': '+92 300 1234567',
        'monthlyFee': 15000,
      }, id: 's2');
      expect(st.effectiveStudentCode, 'ST-102');
      expect(st.studentEmail, 'ali@crawford.edu.pk');
      expect(st.parentEmail, 'ahmed@gmail.com');
      expect(st.parentIds, ['par1', 'par2']);
      expect(st.isRegistered, isFalse);

      final parent = ParentModel.fromMap({
        'name': 'Ahmed Khan',
        'email': '  AHMED@GMAIL.COM ',
        'phone': '+92 300 1234567',
        'address': 'Lahore',
        'linkedStudentIds': ['s2', 's3'],
      }, id: 'par1');
      expect(parent.email, 'ahmed@gmail.com');
      expect(parent.linkedStudentIds.length, 2);

      final principal = PrincipalModel.fromMap({
        'employeeId': 'pri-001',
        'name': 'Dr. Katherine Crawford',
        'email': 'PRINCIPAL@CRAWFORD.EDU.PK',
        'phone': '+92 300 1111111',
      }, id: 'p1');
      expect(principal.employeeId, 'PRI-001');
      expect(principal.assignedRole, 'principal');

      final adminRec = AdminRecordModel.fromMap({
        'adminId': 'adm-001',
        'name': 'Super Admin',
        'email': 'ADMIN@CRAWFORD.EDU.PK',
        'phone': '+92 300 0000000',
        'isSuperAdmin': true,
      }, id: 'a1');
      expect(adminRec.toMap()['role'], 'admin');
      expect(adminRec.isSuperAdmin, isTrue);
    });

    test('FeeInvoiceModel calculates effectiveStatus accurately', () {
      final unpaid = FeeInvoiceModel(
        id: 'i1',
        invoiceNumber: 'INV-1',
        studentId: 's1',
        studentName: 'Student',
        grade: 'Grade 1',
        section: 'A',
        billingPeriod: 'Dec 2026',
        issueDate: DateTime.now(),
        dueDate: DateTime.now().add(const Duration(days: 5)),
        tuitionFee: 10000,
        totalAmount: 10000,
        paidAmount: 0,
        balanceAmount: 10000,
      );
      expect(unpaid.effectiveStatus, 'unpaid');
      expect(unpaid.isPaid, isFalse);
    });

    test('UserTaskModel serializes all typed fields', () {
      const task = UserTaskModel(
        id: 't1',
        uid: 'u1',
        title: 'Prepare Exam Schedule',
        category: 'Academic',
        priorityLevel: 4,
        isCompleted: false,
      );
      final m = task.toMap(isNew: true);
      expect(m['title'], 'Prepare Exam Schedule');
      expect(m['priorityLevel'], 4);
      expect(m['isCompleted'], false);
      expect(AppFormatters.gradeLetter(92), 'A*');
    });

    test('ClassDiaryModel, HomeworkModel, StudyMaterialModel serialize accurately',
        () {
      final diary = ClassDiaryModel(
        grade: 'Grade 6',
        section: 'A',
        subject: 'Mathematics',
        dateKey: '2026-12-22',
        date: DateTime(2026, 12, 22),
        topicTaught: 'Linear Equations',
        lessonDetails: 'Solved exercise 4.2 problems 1-10',
        homework: 'Complete Q11-Q15',
        teacherUid: 't_uid_1',
        teacherName: 'Sara Khan',
      );
      expect(diary.effectiveClassKey, 'Grade 6-A');
      final diaryMap = diary.toMap(isNew: true);
      expect(diaryMap['classKey'], 'Grade 6-A');
      expect(diaryMap['isPublished'], isTrue);

      final parsedDiary = ClassDiaryModel.fromMap(diaryMap, id: 'd1');
      expect(parsedDiary.topicTaught, 'Linear Equations');
      expect(parsedDiary.homework, 'Complete Q11-Q15');

      const hw = HomeworkModel(
        title: 'Fractions Worksheet',
        description: 'Solve all 12 word problems',
        subject: 'Mathematics',
        grade: 'Grade 5',
        section: 'B',
        assignedDate: '2026-12-22',
        dueDate: '2026-12-24',
      );
      expect(hw.classKey, 'Grade 5-B');
      expect(hw.toMap()['dueDate'], '2026-12-24');

      const mat = StudyMaterialModel(
        title: 'Physics Formula Sheet',
        materialType: 'PDF',
        subject: 'Physics',
        grade: 'Grade 9',
        section: 'All',
      );
      expect(mat.toMap()['classKey'], 'Grade 9');
    });

    test('SchoolSettingsModel and AccountCredentialGenerator format institutional accounts',
        () {
      const settings = SchoolSettingsModel(
        schoolDomain: 'crawford.edu.pk',
        studentEmailFormat: '{username}@{domain}',
        teacherEmailFormat: '{username}@faculty.{domain}',
        parentEmailFormat: '{username}.parent@{domain}',
        usernameFormat: '{first}.{last}',
      );
      final studentEmail = AccountCredentialGenerator.buildOfficialEmail(
        fullName: 'Amina Tariq',
        identifier: 'CGS2026',
        domain: settings.schoolDomain,
        emailFormat: settings.studentEmailFormat,
        usernameFormat: settings.usernameFormat,
      );
      expect(studentEmail, 'amina.tariq.cgs202@crawford.edu.pk');

      final pwd = AccountCredentialGenerator.generateSecurePassword(length: 14);
      expect(pwd.length, 14);

      expect(
        AccountCredentialGenerator.buildStudentSchoolUsername(
          grade: 'Grade 5',
          rollNumber: '12',
        ),
        'CGS-5-12',
      );
      expect(
        AccountCredentialGenerator.buildStudentSchoolUsername(
          grade: 'Grade 5',
          rollNumber: '12',
          section: 'B',
        ),
        'CGS-5B-12',
      );
      expect(
        AccountCredentialGenerator.normalizeUsername(' cgs-5-12 '),
        'CGS-5-12',
      );
      expect(
        AccountCredentialGenerator.maskEmail('amina.tariq@gmail.com'),
        'am***@gmail.com',
      );
      expect(FormValidators.validateSchoolUsername('CGS-5-12'), isNull);
      expect(
        FormValidators.validateSchoolUsername('amina@gmail.com'),
        isNotNull,
      );
    });

    test('PortalNavItems enforces strict role separation (Parent never routes to StudentDashboard)',
        () {
      final parentNav = PortalNavItems.forRole(PortalRole.parent);
      expect(parentNav.first.route, AppRoutes.parentDashboard);
      expect(
        parentNav.any((item) => item.route == AppRoutes.studentDashboard),
        isFalse,
      );

      final adminNav = PortalNavItems.forRole(PortalRole.admin);
      expect(
        adminNav.any((item) => item.route == AppRoutes.adminAccounts),
        isTrue,
      );
      expect(
        adminNav.any((item) => item.route == AppRoutes.adminDiary),
        isTrue,
      );
    });
  });

  group('Crawford UI smoke tests (no dummy credentials)', () {
    testWidgets('WelcomeScreen renders branding & actions', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const WelcomeScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Select Your Portal'), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
    });

    testWidgets('RoleSelectionScreen shows 5 portals without direct bypass',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const RoleSelectionScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Student Portal'), findsOneWidget);
      expect(find.text('Parent Portal'), findsOneWidget);
      expect(find.text('Teacher Portal'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('Principal Portal'), findsOneWidget);
      expect(find.text('Admin Portal'), findsOneWidget);
      expect(find.textContaining('Direct Portal Entry'), findsNothing);
    });

    testWidgets('LoginScreen has empty credential fields and no demo pills',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Sign In to Crawford Portal'), findsOneWidget);
      expect(find.text('Quick Portal Selection:'), findsNothing);
      expect(find.text('student@crawford.edu.pk'), findsNothing);
    });

    testWidgets('RegisterScreen & ForgotPasswordScreen render cleanly',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const RegisterScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Portal Registration'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Parent'), findsOneWidget);
      expect(find.text('Teacher'), findsOneWidget);
      expect(find.text('Principal'), findsOneWidget);
      expect(find.text('Admin'), findsNothing);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ForgotPasswordScreen(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Reset Your Password'), findsOneWidget);
    });

    testWidgets(
        'LoginScreen and ForgotPasswordScreen use Registered Email mode for Students',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        onGenerateRoute: (settings) => MaterialPageRoute(
          settings: const RouteSettings(arguments: PortalRole.student),
          builder: (_) => const LoginScreen(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Registered Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('School Username'), findsNothing);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        onGenerateRoute: (settings) => MaterialPageRoute(
          settings: const RouteSettings(arguments: PortalRole.student),
          builder: (_) => const ForgotPasswordScreen(),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Registered Email'), findsOneWidget);
      expect(find.text('School Username'), findsNothing);
    });

    testWidgets(
        'Admin Login Register opens Admin Registration without Student or Teacher chips',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        onGenerateRoute: (settings) {
          if (settings.name == AppRoutes.register) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const RegisterScreen(),
            );
          }
          return MaterialPageRoute(
            settings: const RouteSettings(arguments: PortalRole.admin),
            builder: (_) => const LoginScreen(),
          );
        },
      ));
      await tester.pumpAndSettle();

      final registerFinder = find.text('Register');
      expect(registerFinder, findsOneWidget);
      expect(find.text('Register New Admin Account'), findsOneWidget);
      await tester.ensureVisible(registerFinder);
      await tester.tap(registerFinder);
      await tester.pumpAndSettle();

      expect(find.text('Admin Registration'), findsOneWidget);
      expect(find.text('Registration Portal'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Phone Number *'), findsOneWidget);
      expect(find.text('Admin Registration Access Code *'), findsNothing);
      expect(find.text('Register Admin Account'), findsOneWidget);
      expect(find.textContaining('Initial Admin Setup'), findsNothing);
      expect(find.text('Student'), findsNothing);
      expect(find.text('Parent'), findsNothing);
      expect(find.text('Teacher'), findsNothing);
      expect(find.text('Principal'), findsNothing);
    });

    test('AdminSecurityConfig allows first Admin without hidden code by default and stays configurable', () {
      final defaults = AdminRegistrationPolicy.defaults();
      expect(defaults.enabled, isTrue);
      expect(defaults.requireAccessCode, isFalse);
      expect(AdminSecurityConfig.hasBuildTimeAccessCode, isFalse);

      final customPolicy = AdminRegistrationPolicy.fromMap({
        'enabled': true,
        'requireAccessCode': true,
        'useCustomSecret': true,
      });
      expect(customPolicy.enabled, isTrue);
      expect(customPolicy.requireAccessCode, isTrue);
      expect(customPolicy.useCustomSecret, isTrue);
    });
  });

  group('Small-screen Android responsiveness & zero-overflow tests', () {
    Future<void> setMobileViewport(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    testWidgets('Public and Auth screens render cleanly at 320x568 without RenderFlex overflow',
        (tester) async {
      await setMobileViewport(tester, const Size(320, 568));

      final screens = <Widget>[
        const WelcomeScreen(),
        const OnboardingScreen(),
        const RoleSelectionScreen(),
        const AboutSchoolScreen(),
        const LoginScreen(),
        const RegisterScreen(),
        const ForgotPasswordScreen(),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          home: screen,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Student & Admin Login/Register/ForgotPassword render cleanly at 320x568',
        (tester) async {
      await setMobileViewport(tester, const Size(320, 568));

      for (final role in [PortalRole.student, PortalRole.admin]) {
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          onGenerateRoute: (_) => MaterialPageRoute(
            settings: RouteSettings(arguments: role),
            builder: (_) => const LoginScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          onGenerateRoute: (_) => MaterialPageRoute(
            settings: RouteSettings(arguments: role),
            builder: (_) => const RegisterScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          onGenerateRoute: (_) => MaterialPageRoute(
            settings: RouteSettings(arguments: role),
            builder: (_) => const ForgotPasswordScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('StatCard 2-column grid and Admin dialogs do not overflow at 320x568',
        (tester) async {
      await setMobileViewport(tester, const Size(320, 568));

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 148,
            ),
            itemCount: 2,
            itemBuilder: (_, i) => StatCard(
              title: 'Fee Collected This Month',
              value: i == 0 ? 'PKR 1,250,000' : '98.5%',
              subtitle: 'Verified active academic ledger',
              icon: Icons.account_balance_wallet_rounded,
              iconColor: AppColors.primaryRed,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                ElevatedButton(
                  onPressed: () => showCreateAdminAccountDialog(context),
                  child: const Text('Open Create Admin'),
                ),
                ElevatedButton(
                  onPressed: () => showGeneratedCredentialsDialog(
                    context,
                    roleLabel: 'Student',
                    fullName: 'Muhammad Abdullah Khan',
                    email: 'abdullah.student@crawford.edu.pk',
                    username: 'CGS-5-12',
                    password: 'TempPass!2026',
                  ),
                  child: const Text('Open Credentials'),
                ),
              ],
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Create Admin'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Credentials'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Login Email: abdullah.student@crawford.edu.pk'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
