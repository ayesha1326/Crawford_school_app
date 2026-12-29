import 'package:flutter/material.dart';
import 'package:crawford_school_app/app/app_routes.dart';
import 'package:crawford_school_app/core/services/auth_service.dart';
import 'package:crawford_school_app/core/theme/app_colors.dart';
import 'package:crawford_school_app/core/constants/app_constants.dart';
import 'package:crawford_school_app/core/errors/firestore_error_handler.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';
import 'package:crawford_school_app/core/utils/password_generator.dart';
import 'package:crawford_school_app/core/validators/form_validators.dart';
import 'package:crawford_school_app/data/models/attendance_record.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/fee_challan.dart';
import 'package:crawford_school_app/data/models/parent_model.dart';
import 'package:crawford_school_app/data/models/portal_role.dart';
import 'package:crawford_school_app/data/models/student_model.dart';
import 'package:crawford_school_app/data/repositories/attendance_repository.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/data/repositories/finance_repository.dart';
import 'package:crawford_school_app/data/repositories/parent_repository.dart';
import 'package:crawford_school_app/data/repositories/student_repository.dart';
import 'package:crawford_school_app/core/services/session_controller.dart';
import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/widgets/admin/credentials_dialog.dart';
import 'package:crawford_school_app/widgets/common/responsive_portal_scaffold.dart';
import 'package:crawford_school_app/app/route_guards.dart';
import 'package:crawford_school_app/widgets/common/state_views.dart';

class AdminStudentsScreen extends StatefulWidget {
  const AdminStudentsScreen({Key? key}) : super(key: key);

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  String _searchQuery = '';
  String _selectedGrade = 'All';
  String _selectedSection = 'All';
  String _selectedStatus = 'All';

  bool get _isAdmin => SessionController.instance.role == PortalRole.admin;

  Future<void> _editStudentById(Student fallbackStudent) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final fresh = await StudentRepository.getStudentById(fallbackStudent.id);
      if (!mounted) return;
      Navigator.pop(context);
      await _openStudentForm(fresh);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirestoreErrorHandler.messageFromException(e)),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  Future<void> _openStudentForm([Student? existing]) async {
    final isEditing = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.studentCode ?? '');
    final admCtrl =
        TextEditingController(text: existing?.admissionNumber ?? '');
    final rollCtrl = TextEditingController(text: existing?.rollNumber ?? '');
    final dobCtrl = TextEditingController(text: existing?.dateOfBirth ?? '');
    final admDateCtrl = TextEditingController(
      text: existing?.admissionDate ?? AppFormatters.toDateKey(DateTime.now()),
    );
    final sessionCtrl = TextEditingController(
      text: existing?.academicSession ?? AppConstants.currentSession,
    );
    final studentEmailCtrl =
        TextEditingController(text: existing?.studentEmail ?? '');
    final usernameCtrl = TextEditingController(
      text: existing?.username ?? '',
    );
    final parentNameCtrl =
        TextEditingController(text: existing?.parentName ?? '');
    final parentEmailCtrl =
        TextEditingController(text: existing?.parentEmail ?? '');
    final parentPhoneCtrl =
        TextEditingController(text: existing?.parentPhone ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final emergencyCtrl =
        TextEditingController(text: existing?.emergencyContact ?? '');
    final medicalCtrl =
        TextEditingController(text: existing?.medicalNotes ?? '');
    final feeCtrl = TextEditingController(
      text: (existing?.monthlyFee ?? 12000).toStringAsFixed(0),
    );
    final passwordCtrl = TextEditingController();

    String grade = existing?.grade ??
        (_selectedGrade != 'All' ? _selectedGrade : 'Grade 1');
    String section = existing?.section ??
        (_selectedSection != 'All' ? _selectedSection : 'A');
    if (usernameCtrl.text.isEmpty && rollCtrl.text.isNotEmpty) {
      usernameCtrl.text = AccountCredentialGenerator.buildStudentSchoolUsername(
        grade: grade,
        rollNumber: rollCtrl.text,
      );
    }
    String gender = existing?.gender ?? 'Female';
    String bloodGroup = existing?.bloodGroup ?? 'O+';
    String status = existing?.status ?? 'Active';
    String parentId = existing?.parentId ?? '';
    String photoUrl = existing?.photoUrl ?? '';
    bool createLoginAccount = false;
    bool isSaving = false;
    bool isUploadingPhoto = false;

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEditing ? 'Edit Student Record' : 'Add New Student',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkNavy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Photo upload row
                  Row(
                    children: [
                      UserAvatarWidget(
                        name: nameCtrl.text.isEmpty ? 'S' : nameCtrl.text,
                        photoUrl: photoUrl,
                        radius: 28,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (isSaving || isUploadingPhoto)
                              ? null
                              : () async {
                                  final picked =
                                      await StorageService.pickImage();
                                  if (picked == null) return;
                                  setModalState(() => isUploadingPhoto = true);
                                  try {
                                    final res =
                                        await StorageService.uploadImageFile(
                                      file: picked,
                                      storageFolder: 'students',
                                      fileNamePrefix:
                                          admCtrl.text.trim().isNotEmpty
                                              ? admCtrl.text.trim()
                                              : 'student',
                                    );
                                    setModalState(() => photoUrl = res.url);
                                  } catch (e) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(FirestoreErrorHandler
                                            .messageFromException(e)),
                                        backgroundColor: AppColors.primaryRed,
                                      ),
                                    );
                                  } finally {
                                    if (context.mounted) {
                                      setModalState(
                                          () => isUploadingPhoto = false);
                                    }
                                  }
                                },
                          icon: isUploadingPhoto
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.photo_camera_outlined,
                                  size: 18),
                          label: Text(isUploadingPhoto
                              ? 'Uploading...'
                              : (photoUrl.isEmpty
                                  ? 'Upload Student Photo'
                                  : 'Change Student Photo')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Student Full Name *',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Student Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Student ID (e.g. ST-102, or Admission No.)',
                      hintText: 'ST-102',
                      prefixIcon: Icon(Icons.qr_code_2_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: admCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Admission No. *',
                            hintText: 'CGS-2026-001',
                          ),
                          validator: (v) => FormValidators.textLength(
                            v,
                            fieldName: 'Admission Number',
                            minLength: 2,
                            maxLength: 30,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: rollCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Roll No. *',
                            hintText: '01',
                          ),
                          onChanged: (_) {
                            if (!isEditing) {
                              setModalState(() {
                                usernameCtrl.text = AccountCredentialGenerator
                                    .buildStudentSchoolUsername(
                                  grade: grade,
                                  rollNumber: rollCtrl.text,
                                );
                              });
                            }
                          },
                          validator: (v) => FormValidators.textLength(
                            v,
                            fieldName: 'Roll Number',
                            minLength: 1,
                            maxLength: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: grade,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Class *'),
                          items: AppConstants.grades
                              .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13))))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setModalState(() {
                                grade = v;
                                if (!isEditing && rollCtrl.text.isNotEmpty) {
                                  usernameCtrl.text = AccountCredentialGenerator
                                      .buildStudentSchoolUsername(
                                    grade: grade,
                                    rollNumber: rollCtrl.text,
                                  );
                                }
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: section,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Section *'),
                          items: AppConstants.sections
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => section = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: gender,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Gender *'),
                          items: AppConstants.genders
                              .map((g) => DropdownMenuItem(
                                  value: g,
                                  child: Text(g,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => gender = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: bloodGroup,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Blood Group'),
                          items: AppConstants.bloodGroups
                              .map((b) => DropdownMenuItem(
                                  value: b,
                                  child: Text(b,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => bloodGroup = v);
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
                          controller: dobCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Date of Birth *',
                            hintText: 'YYYY-MM-DD',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Date of birth'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: admDateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Admission Date *',
                            hintText: 'YYYY-MM-DD',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Admission date'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sessionCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Academic Session *',
                          ),
                          validator: (v) => FormValidators.requiredField(v,
                              fieldName: 'Academic session'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: feeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Monthly Fee (PKR) *',
                          ),
                          validator: (v) => FormValidators.validateNumericRange(
                            v,
                            fieldName: 'Monthly fee',
                            min: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Link existing parent account if registered
                  StreamBuilder<List<ParentModel>>(
                    stream: ParentRepository.watchParents(),
                    builder: (context, pSnap) {
                      final parents = pSnap.data ?? const [];
                      final validIds = parents.map((p) => p.id).toSet();
                      final dropdownVal =
                          validIds.contains(parentId) ? parentId : '';
                      return DropdownButtonFormField<String>(
                        value: dropdownVal,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Link Registered Parent Account (optional)',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('None / Manual Guardian Info'),
                          ),
                          ...parents.map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text('${p.name} (${p.email})',
                                    overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (val) {
                          if (val == null) return;
                          setModalState(() {
                            parentId = val;
                            if (val.isNotEmpty) {
                              final matched = parents.firstWhere(
                                (p) => p.id == val,
                              );
                              parentNameCtrl.text = matched.name;
                              parentEmailCtrl.text = matched.email;
                              parentPhoneCtrl.text = matched.phone;
                              if (addressCtrl.text.isEmpty &&
                                  matched.address.isNotEmpty) {
                                addressCtrl.text = matched.address;
                              }
                            }
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: parentNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Parent / Guardian Name *',
                      prefixIcon: Icon(Icons.family_restroom_rounded),
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Parent Name',
                      minLength: 2,
                      maxLength: 70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: parentPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Parent Phone *',
                          ),
                          validator: FormValidators.validatePhone,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: emergencyCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Emergency Contact *',
                          ),
                          validator: FormValidators.validatePhone,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: parentEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Parent Email (optional)',
                    ),
                    validator: (v) =>
                        FormValidators.validateEmail(v, required: false),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: usernameCtrl,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Auto-Generated Student Reference Code',
                      hintText: 'CGS-5-12',
                      helperText:
                          'Class-Roll reference ID; students sign in using their registered email & password',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: studentEmailCtrl,
                    enabled: !isEditing || (existing.uid.isEmpty),
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: "Student's Real Email Address *",
                      hintText: 'student.real@gmail.com',
                      helperText:
                          'Used by the student to sign in and reset password via Firebase Authentication',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) => FormValidators.validateEmail(
                      v,
                      required: true,
                    ),
                  ),
                  if (!isEditing) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Create Student Login Account Now',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Securely creates Firebase login without signing you out',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: createLoginAccount,
                      activeColor: AppColors.primaryRed,
                      onChanged: (v) {
                        setModalState(() {
                          createLoginAccount = v;
                          if (v && passwordCtrl.text.isEmpty) {
                            passwordCtrl.text = AccountCredentialGenerator
                                .generateSecurePassword();
                          }
                        });
                      },
                    ),
                    if (createLoginAccount) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: passwordCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Initial Student Password *',
                                prefixIcon: Icon(Icons.lock_outline_rounded),
                              ),
                              validator: (v) => createLoginAccount
                                  ? FormValidators.validatePassword(v)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => setModalState(() {
                              passwordCtrl.text = AccountCredentialGenerator
                                  .generateSecurePassword();
                            }),
                            child: const Text('Generate'),
                          ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Home Address *',
                    ),
                    validator: (v) => FormValidators.textLength(
                      v,
                      fieldName: 'Address',
                      minLength: 4,
                      maxLength: 180,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: medicalCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Medical / Emergency Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration:
                        const InputDecoration(labelText: 'Student Status *'),
                    items: ['Active', 'Inactive', 'Graduated', 'Transferred']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => status = v);
                    },
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (isSaving || isUploadingPhoto)
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => isSaving = true);
                              try {
                                final model = Student(
                                  id: existing?.id ?? '',
                                  uid: existing?.uid ?? '',
                                  authUid: existing?.authUid,
                                  name: nameCtrl.text.trim(),
                                  studentCode: codeCtrl.text.trim().isNotEmpty
                                      ? codeCtrl.text.trim().toUpperCase()
                                      : admCtrl.text.trim().toUpperCase(),
                                  admissionNumber: admCtrl.text.trim(),
                                  rollNumber: rollCtrl.text.trim(),
                                  photoUrl: photoUrl,
                                  dateOfBirth: dobCtrl.text.trim(),
                                  gender: gender,
                                  grade: grade,
                                  section: section,
                                  classId: existing?.classId ?? '',
                                  sectionId: section,
                                  academicSession: sessionCtrl.text.trim(),
                                  admissionDate: admDateCtrl.text.trim(),
                                  username: usernameCtrl.text.trim(),
                                  studentEmail: studentEmailCtrl.text.trim(),
                                  parentId: parentId,
                                  parentIds: <String>{
                                    ...?existing?.parentIds,
                                    if (parentId.isNotEmpty) parentId,
                                  }.toList(),
                                  parentName: parentNameCtrl.text.trim(),
                                  parentEmail: parentEmailCtrl.text.trim(),
                                  parentPhone: parentPhoneCtrl.text.trim(),
                                  address: addressCtrl.text.trim(),
                                  emergencyContact: emergencyCtrl.text.trim(),
                                  medicalNotes: medicalCtrl.text.trim(),
                                  bloodGroup: bloodGroup,
                                  status: status,
                                  registrationStatus:
                                      existing?.registrationStatus ?? 'pending',
                                  monthlyFee:
                                      double.parse(feeCtrl.text.trim()),
                                  createdBy: existing?.createdBy ?? '',
                                );
                                if (isEditing) {
                                  await StudentRepository.updateStudent(
                                    model,
                                    previousParentId: existing.parentId,
                                    previousParentIds: existing.parentIds,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Student record updated in Firestore.'),
                                      backgroundColor: AppColors.successGreen,
                                    ),
                                  );
                                } else {
                                  final created = await StudentRepository
                                      .createStudentWithAccount(
                                    student: model,
                                    accountPassword: createLoginAccount
                                        ? passwordCtrl.text
                                        : null,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(ctx);
                                  if (createLoginAccount) {
                                    await showGeneratedCredentialsDialog(
                                      this.context,
                                      roleLabel: 'Student',
                                      fullName: model.name,
                                      email: model.studentEmail,
                                      username: created.username,
                                      password: passwordCtrl.text,
                                    );
                                  } else {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            'Student saved (${created.username}).'),
                                        backgroundColor: AppColors.successGreen,
                                      ),
                                    );
                                  }
                                }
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
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEditing ? 'Update Student' : 'Save Student'),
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

  Future<void> _confirmDelete(Student student) async {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Delete / Archive Student Record',
      message:
          'Remove ${student.name} (${student.effectiveStudentCode})?\n\nIf this student already has attendance, exam marks, or fee invoices, they will be safely archived (set to Inactive) to preserve history; otherwise the document will be permanently deleted.',
      confirmLabel: 'Confirm',
    );
    if (!ok) return;
    try {
      final result = await StudentRepository.deleteStudent(student);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result == 'archived'
              ? '${student.name} was archived (Inactive) to preserve academic & fee history.'
              : '${student.name} deleted from Firestore.'),
          backgroundColor: AppColors.darkNavy,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirestoreErrorHandler.messageFromException(e)),
          backgroundColor: AppColors.primaryRed,
        ),
      );
    }
  }

  void _openStudentProfile(Student student) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => DefaultTabController(
          length: 6,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    UserAvatarWidget(
                      name: student.name,
                      photoUrl: student.photoUrl,
                      radius: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${student.classDisplay} • Roll ${student.rollNumber} • ${student.admissionNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isAdmin)
                      IconButton(
                        icon: const Icon(Icons.edit_rounded,
                            color: AppColors.primaryRed),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _editStudentById(student);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const TabBar(
                isScrollable: true,
                labelColor: AppColors.primaryRed,
                unselectedLabelColor: AppColors.secondaryText,
                indicatorColor: AppColors.primaryRed,
                tabs: [
                  Tab(text: 'Profile'),
                  Tab(text: 'Attendance'),
                  Tab(text: 'Marks'),
                  Tab(text: 'Fees'),
                  Tab(text: 'Diary'),
                  Tab(text: 'History'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(20),
                      children: [
                        _detailRow('Status', student.status),
                        _detailRow('Session', student.academicSession),
                        _detailRow('Date of Birth', student.dateOfBirth),
                        _detailRow('Admission Date', student.admissionDate),
                        _detailRow('Gender', student.gender),
                        _detailRow('Blood Group', student.bloodGroup),
                        _detailRow('Monthly Fee',
                            AppFormatters.pkr(student.monthlyFee)),
                        const Divider(height: 24),
                        _detailRow('Parent / Guardian', student.parentName),
                        _detailRow('Parent Phone', student.parentPhone),
                        _detailRow('Parent Email',
                            student.parentEmail.isEmpty ? '—' : student.parentEmail),
                        _detailRow('Emergency Contact', student.emergencyContact),
                        _detailRow('Home Address', student.address),
                        if (student.medicalNotes.isNotEmpty)
                          _detailRow('Medical Notes', student.medicalNotes),
                      ],
                    ),
                    // Attendance history
                    StreamBuilder<List<AttendanceRecordModel>>(
                      stream: AttendanceRepository.watchTargetAttendance(
                          student.id),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final records = snap.data ?? const [];
                        if (records.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.event_available_outlined,
                            title: 'No Attendance Records',
                            message: 'Attendance records for this student will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: records.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final r = records[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(AppFormatters.formatDate(r.date)),
                                subtitle: Text(r.remarks.isEmpty
                                    ? 'Marked by ${r.markedByName}'
                                    : r.remarks),
                                trailing: Chip(
                                  label: Text(r.status.label),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    // Marks
                    StreamBuilder<List<StudentExamMark>>(
                      stream: ExamRepository.watchMarks(studentId: student.id),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final marks = snap.data ?? const [];
                        if (marks.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.grading_rounded,
                            title: 'No Examination Marks',
                            message: 'Marks uploaded for this student will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: marks.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final m = marks[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text('${m.subject} (${m.examName})'),
                                subtitle: Text(
                                    'Obtained: ${m.obtainedMarks}/${m.totalMarks} (${m.percentage.toStringAsFixed(1)}%)'),
                                trailing: Text(
                                  m.gradeLetter,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryRed,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    // Fees
                    StreamBuilder<List<FeeInvoiceModel>>(
                      stream:
                          FinanceRepository.watchInvoices(studentId: student.id),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final invoices = snap.data ?? const [];
                        if (invoices.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.receipt_long_outlined,
                            title: 'No Fee Invoices',
                            message: 'Fee invoices for this student will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: invoices.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final inv = invoices[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text(
                                    '${inv.billingPeriod} • ${inv.invoiceNumber}'),
                                subtitle: Text(
                                  'Total: ${AppFormatters.pkr(inv.totalAmount)} • Paid: ${AppFormatters.pkr(inv.paidAmount)} • Balance: ${AppFormatters.pkr(inv.balanceAmount)}',
                                ),
                                trailing: Text(
                                  inv.effectiveStatus.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: inv.isPaid
                                        ? AppColors.successGreen
                                        : AppColors.primaryRed,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    // Diary
                    StreamBuilder<List<ClassDiaryModel>>(
                      stream: DiaryRepository.watchDiary(
                        classKey: '${student.grade}-${student.section}',
                      ),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final diaries = snap.data ?? const [];
                        if (diaries.isEmpty) {
                          return const EmptyStateView(
                            icon: Icons.auto_stories_outlined,
                            title: 'No Class Diary Entries',
                            message:
                                'Daily diary entries for this student\'s class will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: diaries.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final d = diaries[i];
                            return Card(
                              child: ListTile(
                                dense: true,
                                title: Text('${d.subject} • ${d.topicTaught}'),
                                subtitle: Text(
                                    '${AppFormatters.formatDate(d.date)} • ${d.lessonDetails}'),
                              ),
                            );
                          },
                        );
                      },
                    ),
                    // Academic History
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.darkNavy,
                              child: Icon(Icons.school_rounded,
                                  color: Colors.white),
                            ),
                            title: Text(
                                'Session ${student.academicSession} • ${student.classDisplay}'),
                            subtitle: Text(
                              'Admission Date: ${student.admissionDate.isEmpty ? "N/A" : student.admissionDate} • Roll No: ${student.rollNumber}\nStatus: ${student.status}',
                            ),
                            isThreeLine: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        StreamBuilder<List<AttendanceRecordModel>>(
                          stream: AttendanceRepository.watchTargetAttendance(
                              student.id),
                          builder: (context, attSnap) {
                            final list = attSnap.data ?? const [];
                            final present = list
                                .where((r) =>
                                    r.status == AttendanceStatus.present ||
                                    r.status == AttendanceStatus.late)
                                .length;
                            final pct = list.isEmpty
                                ? 0.0
                                : (present / list.length) * 100;
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.successLight,
                                  child: Icon(Icons.how_to_reg_rounded,
                                      color: AppColors.successGreen),
                                ),
                                title: const Text('Cumulative Attendance'),
                                subtitle: Text(
                                    '$present present out of ${list.length} marked days'),
                                trailing: Text(
                                  '${pct.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.successGreen),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        StreamBuilder<List<StudentExamMark>>(
                          stream:
                              ExamRepository.watchMarks(studentId: student.id),
                          builder: (context, mkSnap) {
                            final marks = mkSnap.data ?? const [];
                            if (marks.isEmpty) {
                              return const Card(
                                child: ListTile(
                                  title: Text('Examination Progression'),
                                  subtitle: Text(
                                      'No examination records stored yet.'),
                                ),
                              );
                            }
                            final byExam = <String, List<StudentExamMark>>{};
                            for (final m in marks) {
                              byExam.putIfAbsent(m.examName, () => []).add(m);
                            }
                            return Column(
                              children: byExam.entries.map((e) {
                                final obt = e.value.fold<double>(
                                    0, (s, x) => s + x.obtainedMarks);
                                final tot = e.value.fold<double>(
                                    0, (s, x) => s + x.totalMarks);
                                final pct = tot > 0 ? (obt / tot) * 100 : 0.0;
                                return Card(
                                  child: ListTile(
                                    title: Text(
                                        '${e.key} (${e.value.first.academicSession})'),
                                    subtitle: Text(
                                        '${e.value.length} subject(s) • ${obt.toStringAsFixed(0)}/${tot.toStringAsFixed(0)}'),
                                    trailing: Chip(
                                      label: Text(
                                          '${pct.toStringAsFixed(1)}% (${AppFormatters.gradeLetter(pct)})'),
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _provisionLoginForStudent(Student s) async {
    final generatedUsername = s.username.isNotEmpty
        ? s.username
        : await StudentRepository.generateUniqueStudentUsername(
            grade: s.grade,
            rollNumber: s.rollNumber,
            section: s.section,
            excludeDocId: s.id,
          );
    if (!mounted) return;
    final emailCtrl = TextEditingController(text: s.studentEmail);
    final passCtrl = TextEditingController(
      text: AccountCredentialGenerator.generateSecurePassword(),
    );
    final formKey = GlobalKey<FormState>();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Create Login: ${s.name}'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.classDisplay} • Roll ${s.rollNumber} ($generatedUsername)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkNavy,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: "Student's Real Email Address *"),
                  validator: FormValidators.validateEmail,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: passCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Temporary Password *'),
                  validator: FormValidators.validatePassword,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final updated = s.copyWith(
                  username: generatedUsername,
                  studentEmail: emailCtrl.text.trim().toLowerCase(),
                );
                if (updated.studentEmail != s.studentEmail) {
                  await StudentRepository.updateStudent(updated);
                }
                final res = await StudentRepository.provisionStudentLogin(
                  student: updated,
                  password: passCtrl.text,
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                await showGeneratedCredentialsDialog(
                  context,
                  roleLabel: 'Student',
                  fullName: s.name,
                  email: updated.studentEmail,
                  username: res.username,
                  password: passCtrl.text,
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(FirestoreErrorHandler.messageFromException(e)),
                    backgroundColor: AppColors.primaryRed,
                  ),
                );
              }
            },
            child: const Text('Create Account'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [PortalRole.admin, PortalRole.principal],
      child: ResponsivePortalScaffold(
        title: 'Student Management',
        subtitle: _isAdmin
            ? 'Manage student records, enrollments & login accounts'
            : 'Read-only student directory',
        activeRoute: AppRoutes.adminStudents,
        floatingActionButton: _isAdmin
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.primaryRed,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.person_add_rounded),
                label: const Text('Add Student'),
                onPressed: () => _openStudentForm(),
              )
            : null,
        body: Column(
          children: [
            Container(
              color: AppColors.cardWhite,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    decoration: const InputDecoration(
                      hintText:
                          'Search by name, admission no., roll no. or parent...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final gradeDropdown = DropdownButtonFormField<String>(
                        value: _selectedGrade,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Class',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                        ),
                        items: ['All', ...AppConstants.grades]
                            .map((g) => DropdownMenuItem(
                                value: g,
                                child: Text(
                                  g,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                )))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedGrade = v);
                        },
                      );
                      final sectionDropdown = DropdownButtonFormField<String>(
                        value: _selectedSection,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Section',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                        ),
                        items: ['All', ...AppConstants.sections]
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                )))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedSection = v);
                        },
                      );
                      final statusDropdown = DropdownButtonFormField<String>(
                        value: _selectedStatus,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                        ),
                        items: [
                          'All',
                          'Active',
                          'Inactive',
                          'Graduated',
                          'Transferred'
                        ]
                            .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                )))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedStatus = v);
                        },
                      );

                      if (constraints.maxWidth < 400) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: gradeDropdown),
                                const SizedBox(width: 8),
                                Expanded(child: sectionDropdown),
                              ],
                            ),
                            const SizedBox(height: 8),
                            statusDropdown,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: gradeDropdown),
                          const SizedBox(width: 8),
                          Expanded(child: sectionDropdown),
                          const SizedBox(width: 8),
                          Expanded(child: statusDropdown),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<Student>>(
                stream: StudentRepository.watchStudents(
                  grade: _selectedGrade,
                  section: _selectedSection,
                  status: _selectedStatus,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return ErrorStateView(
                      error: snapshot.error!,
                      onRetry: () => setState(() {}),
                    );
                  }
                  final all = snapshot.data ?? const [];
                  final q = _searchQuery.toLowerCase();
                  final filtered = all.where((s) {
                    if (q.isEmpty) return true;
                    return s.name.toLowerCase().contains(q) ||
                        s.admissionNumber.toLowerCase().contains(q) ||
                        s.rollNumber.toLowerCase().contains(q) ||
                        s.parentName.toLowerCase().contains(q);
                  }).toList();

                  if (all.isEmpty &&
                      _selectedGrade == 'All' &&
                      _selectedSection == 'All' &&
                      _selectedStatus == 'All') {
                    return EmptyStateView(
                      icon: Icons.school_outlined,
                      title: 'No Students Added Yet',
                      message: 'No students have been added yet.',
                      actionLabel: _isAdmin ? 'Add First Student' : null,
                      onAction: _isAdmin ? () => _openStudentForm() : null,
                    );
                  }
                  if (filtered.isEmpty) {
                    return const EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No Matching Students',
                      message:
                          'No student records match your current search or filters.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 84),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _openStudentProfile(s),
                          leading: UserAvatarWidget(
                            name: s.name,
                            photoUrl: s.photoUrl,
                            radius: 22,
                          ),
                          title: Text(
                            s.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${s.username.isNotEmpty ? "Login: ${s.username} • " : ""}${s.classDisplay} • Roll ${s.rollNumber}\n'
                            '${s.studentEmail.isNotEmpty ? "${s.studentEmail} • " : ""}Status: ${s.status}',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          isThreeLine: true,
                          trailing: _isAdmin
                              ? PopupMenuButton<String>(
                                  onSelected: (val) async {
                                    if (val == 'edit') {
                                      _editStudentById(s);
                                    } else if (val == 'create_login') {
                                      _provisionLoginForStudent(s);
                                    } else if (val == 'reset_pw') {
                                      if (s.studentEmail.isEmpty) return;
                                      await AuthService.sendPasswordResetEmail(
                                          s.studentEmail);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Password reset email sent to ${s.studentEmail}.'),
                                          backgroundColor:
                                              AppColors.successGreen,
                                        ),
                                      );
                                    } else if (val == 'archive') {
                                      try {
                                        await StudentRepository.archiveStudent(
                                          s,
                                          archive: s.status == 'Active',
                                        );
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(this.context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(s.status == 'Active'
                                                ? '${s.name} archived.'
                                                : '${s.name} reactivated.'),
                                            backgroundColor:
                                                AppColors.successGreen,
                                          ),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(this.context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(FirestoreErrorHandler
                                                .messageFromException(e)),
                                            backgroundColor:
                                                AppColors.primaryRed,
                                          ),
                                        );
                                      }
                                    } else if (val == 'delete') {
                                      _confirmDelete(s);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                        value: 'edit', child: Text('Edit')),
                                    if (!s.isRegistered)
                                      const PopupMenuItem(
                                          value: 'create_login',
                                          child: Text('Create Login Account')),
                                    if (s.studentEmail.isNotEmpty)
                                      const PopupMenuItem(
                                          value: 'reset_pw',
                                          child: Text('Send Password Reset')),
                                    PopupMenuItem(
                                      value: 'archive',
                                      child: Text(s.status == 'Active'
                                          ? 'Archive / Deactivate'
                                          : 'Activate'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete',
                                          style: TextStyle(
                                              color: AppColors.primaryRed)),
                                    ),
                                  ],
                                )
                              : Chip(
                                  label: Text(
                                    s.status,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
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
