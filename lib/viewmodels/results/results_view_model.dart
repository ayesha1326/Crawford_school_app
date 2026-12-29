import 'package:crawford_school_app/data/models/exam_mark_model.dart';
import 'package:crawford_school_app/data/models/examination_model.dart';
import 'package:crawford_school_app/data/repositories/exam_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class ResultsViewModel extends BaseViewModel {
  Stream<List<ExaminationModel>> watchExaminations({bool publishedOnly = false}) =>
      ExamRepository.watchExaminations(publishedOnly: publishedOnly);

  Stream<List<StudentExamMark>> watchMarks({
    String? examId,
    String? grade,
    String? section,
    String? subject,
    String? studentId,
    String? studentUid,
    String? academicSession,
    bool publishedOnly = false,
  }) =>
      ExamRepository.watchMarks(
        examId: examId,
        grade: grade,
        section: section,
        subject: subject,
        studentId: studentId,
        studentUid: studentUid,
        academicSession: academicSession,
        publishedOnly: publishedOnly,
      );

  Future<bool> saveMark(StudentExamMark mark) async {
    final res = await runAsync<bool>(
      () async {
        await ExamRepository.saveMark(mark);
        return true;
      },
      successText: 'Marks saved for ${mark.studentName}.',
    );
    return res ?? false;
  }

  Future<bool> saveBatchMarks(List<StudentExamMark> marks) async {
    final res = await runAsync<bool>(
      () async {
        await ExamRepository.saveBatchMarks(marks);
        return true;
      },
      successText: 'Saved ${marks.length} student mark record(s).',
    );
    return res ?? false;
  }

  Future<bool> togglePublishExam(ExaminationModel exam, bool publish) async {
    final res = await runAsync<bool>(
      () async {
        await ExamRepository.togglePublishExamination(exam, publish);
        return true;
      },
      successText: publish
          ? 'Examination results published to Student & Parent portals.'
          : 'Examination results reverted to draft.',
    );
    return res ?? false;
  }
}
