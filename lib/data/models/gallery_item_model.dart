import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class GalleryItemModel {
  final String id;
  final String title;
  final String category;
  final String description;
  final String imageUrl;
  final bool isPublished;
  final String uploadedByUid;
  final String uploadedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const GalleryItemModel({
    this.id = '',
    required this.title,
    required this.category,
    this.description = '',
    required this.imageUrl,
    this.isPublished = true,
    this.uploadedByUid = '',
    this.uploadedByName = '',
    this.createdAt,
    this.updatedAt,
  });

  factory GalleryItemModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return GalleryItemModel(
      id: id ?? (map['id'] as String? ?? ''),
      title: (map['title'] as String? ?? '').trim(),
      category: (map['category'] as String? ?? 'Campus').trim(),
      description: (map['description'] as String? ?? '').trim(),
      imageUrl: (map['imageUrl'] as String? ?? '').trim(),
      isPublished: map['isPublished'] as bool? ?? true,
      uploadedByUid: (map['uploadedByUid'] as String? ?? '').trim(),
      uploadedByName: (map['uploadedByName'] as String? ?? '').trim(),
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'imageUrl': imageUrl.trim(),
      'isPublished': isPublished,
      'uploadedByUid': uploadedByUid,
      'uploadedByName': uploadedByName.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  GalleryItemModel copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    String? imageUrl,
    bool? isPublished,
  }) {
    return GalleryItemModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isPublished: isPublished ?? this.isPublished,
      uploadedByUid: uploadedByUid,
      uploadedByName: uploadedByName,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
