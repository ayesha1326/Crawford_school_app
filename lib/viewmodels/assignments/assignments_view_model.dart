import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/data/models/assignment_model.dart';
import 'package:crawford_school_app/data/models/assignment_submission_model.dart';
import 'package:crawford_school_app/data/models/homework_model.dart';
import 'package:crawford_school_app/data/models/study_material_model.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/homework_repository.dart';
import 'package:crawford_school_app/data/repositories/study_material_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class AssignmentsViewModel extends BaseViewModel {
  Stream<List<AssignmentModel>> watchAssignments({
    String? grade,
    String? section,
    String? teacherUid,
  }) =>
      AcademicExtrasRepository.watchAssignments(
        grade: grade,
        section: section,
        teacherUid: teacherUid,
      );

  Stream<List<HomeworkModel>> watchHomework({
    String? grade,
    String? section,
    String? teacherUid,
    String? subject,
  }) =>
      HomeworkRepository.watchHomework(
        grade: grade,
        section: section,
        teacherUid: teacherUid,
        subject: subject,
      );

  Stream<List<StudyMaterialModel>> watchStudyMaterials({
    String? grade,
    String? teacherUid,
    String? subject,
  }) =>
      StudyMaterialRepository.watchStudyMaterials(
        grade: grade,
        teacherUid: teacherUid,
        subject: subject,
      );

  Stream<List<AssignmentSubmissionModel>> watchSubmissions({
    String? assignmentId,
    String? studentId,
  }) =>
      StudyMaterialRepository.watchSubmissions(
        assignmentId: assignmentId,
        studentId: studentId,
      );

  Future<UploadedImageResult?> uploadFile(
    PickedAttachment attachment,
    String folder,
    String prefix,
  ) async {
    return runAsync<UploadedImageResult>(
      () => StorageService.uploadAttachmentBytes(
        attachment: attachment,
        storageFolder: folder,
        fileNamePrefix: prefix,
      ),
    );
  }

  Future<bool> saveHomework(HomeworkModel hw) async {
    final res = await runAsync<bool>(
      () async {
        await HomeworkRepository.saveHomework(hw);
        return true;
      },
      successText: 'Homework saved.',
    );
    return res ?? false;
  }

  Future<bool> deleteHomework(String id) async {
    final res = await runAsync<bool>(
      () async {
        await HomeworkRepository.deleteHomework(id);
        return true;
      },
      successText: 'Homework deleted.',
    );
    return res ?? false;
  }

  Future<bool> saveAssignment(AssignmentModel assignment) async {
    final res = await runAsync<bool>(
      () async {
        if (assignment.id.isNotEmpty) {
          await AcademicExtrasRepository.updateAssignment(assignment);
        } else {
          await AcademicExtrasRepository.createAssignment(assignment);
        }
        return true;
      },
      successText: 'Assignment saved.',
    );
    return res ?? false;
  }

  Future<bool> deleteAssignment(String id) async {
    final res = await runAsync<bool>(
      () async {
        await AcademicExtrasRepository.deleteAssignment(id);
        return true;
      },
      successText: 'Assignment deleted.',
    );
    return res ?? false;
  }

  Future<bool> saveStudyMaterial(StudyMaterialModel material) async {
    final res = await runAsync<bool>(
      () async {
        await StudyMaterialRepository.saveStudyMaterial(material);
        return true;
      },
      successText: 'Study material uploaded.',
    );
    return res ?? false;
  }

  Future<bool> deleteStudyMaterial(String id) async {
    final res = await runAsync<bool>(
      () async {
        await StudyMaterialRepository.deleteStudyMaterial(id);
        return true;
      },
      successText: 'Study material removed.',
    );
    return res ?? false;
  }

  Future<bool> submitAssignment(AssignmentSubmissionModel submission) async {
    final res = await runAsync<bool>(
      () async {
        await StudyMaterialRepository.submitAssignment(submission);
        return true;
      },
      successText: 'Assignment submitted successfully.',
    );
    return res ?? false;
  }

  Future<bool> gradeSubmission({
    required String submissionId,
    required double obtainedMarks,
    required String feedback,
  }) async {
    final res = await runAsync<bool>(
      () async {
        await StudyMaterialRepository.gradeSubmission(
          submissionId: submissionId,
          obtainedMarks: obtainedMarks,
          feedback: feedback,
        );
        return true;
      },
      successText: 'Submission graded.',
    );
    return res ?? false;
  }
}
