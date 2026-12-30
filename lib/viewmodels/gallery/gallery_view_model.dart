import 'package:crawford_school_app/core/services/storage_service.dart';
import 'package:crawford_school_app/data/models/gallery_item_model.dart';
import 'package:crawford_school_app/data/models/school_event.dart';
import 'package:crawford_school_app/data/repositories/academic_extras_repository.dart';
import 'package:crawford_school_app/data/repositories/gallery_repository.dart';
import 'package:crawford_school_app/viewmodels/base_view_model.dart';
import 'package:image_picker/image_picker.dart';

class GalleryViewModel extends BaseViewModel {
  Stream<List<GalleryItemModel>> watchGallery({bool publishedOnly = false}) =>
      GalleryRepository.watchGallery(publishedOnly: publishedOnly);

  Stream<List<SchoolEvent>> watchEvents() =>
      AcademicExtrasRepository.watchEvents();

  Future<List<String>> uploadMultipleGalleryImages(
    List<XFile> files,
    String prefix,
  ) async {
    final urls = <String>[];
    await runAsync<void>(() async {
      for (int i = 0; i < files.length; i++) {
        final uploaded = await StorageService.uploadImageFile(
          file: files[i],
          storageFolder: 'gallery',
          fileNamePrefix: '${prefix}_$i',
        );
        urls.add(uploaded.url);
      }
    });
    return urls;
  }

  Future<bool> saveGalleryItem(GalleryItemModel item) async {
    final res = await runAsync<bool>(
      () async {
        await GalleryRepository.saveGalleryItem(item);
        return true;
      },
      successText: 'Gallery item saved.',
    );
    return res ?? false;
  }

  Future<bool> togglePublish(String id, bool publish) async {
    final res = await runAsync<bool>(
      () async {
        await GalleryRepository.togglePublish(id, publish);
        return true;
      },
      successText: publish ? 'Published to gallery.' : 'Hidden from gallery.',
    );
    return res ?? false;
  }

  Future<bool> deleteGalleryItem(String id) async {
    final res = await runAsync<bool>(
      () async {
        await GalleryRepository.deleteGalleryItem(id);
        return true;
      },
      successText: 'Gallery item deleted.',
    );
    return res ?? false;
  }

  Future<bool> saveEvent(SchoolEvent event) async {
    final res = await runAsync<bool>(
      () async {
        if (event.id.isNotEmpty) {
          await AcademicExtrasRepository.updateEvent(event);
        } else {
          await AcademicExtrasRepository.createEvent(event);
        }
        return true;
      },
      successText: 'School event saved.',
    );
    return res ?? false;
  }

  Future<bool> deleteEvent(String id) async {
    final res = await runAsync<bool>(
      () async {
        await AcademicExtrasRepository.deleteEvent(id);
        return true;
      },
      successText: 'School event deleted.',
    );
    return res ?? false;
  }
}
