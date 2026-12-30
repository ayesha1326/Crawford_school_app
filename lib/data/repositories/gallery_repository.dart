import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';
import 'package:crawford_school_app/data/models/gallery_item_model.dart';
import 'package:crawford_school_app/data/repositories/audit_log_repository.dart';

class GalleryRepository {
  GalleryRepository._();

  static FirebaseFirestore get _db => FirebaseInitializer.firestore;
  static CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('gallery');

  static Stream<List<GalleryItemModel>> watchGallery({
    bool publishedOnly = false,
  }) {
    Query<Map<String, dynamic>> query = _col;
    if (publishedOnly) {
      query = query.where('isPublished', isEqualTo: true);
    }
    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => GalleryItemModel.fromMap(d.data(), id: d.id))
          .toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime.now()).compareTo(a.createdAt ?? DateTime.now()));
      return list;
    });
  }

  static Future<String> saveGalleryItem(GalleryItemModel item) async {
    await FirebaseInitializer.ensureInitialized();
    if (item.id.isNotEmpty) {
      await _col.doc(item.id).update(item.toMap(isNew: false));
      return item.id;
    }
    final ref = await _col.add(item.toMap(isNew: true));
    await AuditLogRepository.log(
      action: 'UPLOAD_GALLERY',
      module: 'Gallery',
      details: 'Added gallery image "${item.title}" (${item.category})',
    );
    return ref.id;
  }

  static Future<void> togglePublish(String id, bool publish) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).update({
      'isPublished': publish,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteGalleryItem(String id) async {
    await FirebaseInitializer.ensureInitialized();
    await _col.doc(id).delete();
  }
}
