import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackModel {
  final String id;
  final String ticketId;
  final String category;
  final String userRole;
  final int rating;
  final bool isAnonymous;
  final String name;
  final String email;
  final String subject;
  final String comments;

  const FeedbackModel({
    this.id = '',
    required this.ticketId,
    required this.category,
    required this.userRole,
    required this.rating,
    required this.isAnonymous,
    this.name = '',
    this.email = '',
    required this.subject,
    required this.comments,
  });

  Map<String, dynamic> toMap() {
    return {
      'ticketId': ticketId,
      'category': category,
      'userRole': userRole,
      'rating': rating,
      'isAnonymous': isAnonymous,
      'name': isAnonymous ? 'Anonymous' : name.trim(),
      'email': isAnonymous ? '' : email.trim().toLowerCase(),
      'subject': subject.trim(),
      'comments': comments.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
