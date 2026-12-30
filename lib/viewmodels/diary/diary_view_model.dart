import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/data/models/class_diary_model.dart';
import 'package:crawford_school_app/data/repositories/diary_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';

class DiaryViewModel extends BaseViewModel {
  Stream<List<ClassDiaryModel>> watchDiary({
    String? classKey,
    String? teacherUid,
    String? subject,
    String? dateKey,
    bool publishedOnly = false,
  }) =>
      DiaryRepository.watchDiary(
        classKey: classKey,
        teacherUid: teacherUid,
        subject: subject,
        dateKey: dateKey,
        publishedOnly: publishedOnly,
      );

  Future<UploadedImageResult?> uploadAttachment(
    PickedAttachment attachment,
    String prefix,
  ) async {
    return runAsync<UploadedImageResult>(
      () => StorageService.uploadAttachmentBytes(
        attachment: attachment,
        storageFolder: 'diary',
        fileNamePrefix: prefix,
      ),
    );
  }

  Future<bool> saveDiary(ClassDiaryModel entry) async {
    final res = await runAsync<bool>(
      () async {
        await DiaryRepository.saveDiary(entry);
        return true;
      },
      successText: 'Class diary saved.',
    );
    return res ?? false;
  }

  Future<bool> togglePublish(String id, bool publish) async {
    final res = await runAsync<bool>(
      () async {
        await DiaryRepository.togglePublish(id, publish);
        return true;
      },
      successText: publish ? 'Diary published.' : 'Diary unpublished.',
    );
    return res ?? false;
  }

  Future<bool> deleteDiary(String id) async {
    final res = await runAsync<bool>(
      () async {
        await DiaryRepository.deleteDiary(id);
        return true;
      },
      successText: 'Diary entry deleted.',
    );
    return res ?? false;
  }
}
