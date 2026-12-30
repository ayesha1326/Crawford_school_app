import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crawford_school_app/core/utils/formatters.dart';

class LibraryBook {
  final String id;
  final String title;
  final String author;
  final String category;
  final String isbn;
  final bool isAvailable;
  final String shelfLocation;
  final String coverPlaceholder;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const LibraryBook({
    this.id = '',
    required this.title,
    required this.author,
    required this.category,
    required this.isbn,
    this.isAvailable = true,
    this.shelfLocation = '',
    this.coverPlaceholder = '',
    this.createdAt,
    this.updatedAt,
  });

  factory LibraryBook.fromMap(Map<String, dynamic> map, {String? id}) {
    return LibraryBook(
      id: id ?? (map['id'] as String? ?? ''),
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      isbn: map['isbn'] as String? ?? '',
      isAvailable: map['isAvailable'] as bool? ?? true,
      shelfLocation: map['shelfLocation'] as String? ?? '',
      coverPlaceholder: map['coverPlaceholder'] as String? ?? '',
      createdAt: AppFormatters.parseDate(map['createdAt']),
      updatedAt: AppFormatters.parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'author': author.trim(),
      'category': category.trim(),
      'isbn': isbn.trim(),
      'isAvailable': isAvailable,
      'shelfLocation': shelfLocation.trim(),
      'coverPlaceholder': coverPlaceholder.trim(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
