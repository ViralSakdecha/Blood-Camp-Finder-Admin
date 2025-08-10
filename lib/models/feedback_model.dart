// lib/models/feedback_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class CampFeedbackModel {
  final String id;
  final String campName;
  final String comments;
  final double overallRating;
  final DateTime submittedAt;
  final String userEmail;
  final String userName;
  final Map<String, int> categoryRatings;

  CampFeedbackModel({
    required this.id,
    required this.campName,
    required this.comments,
    required this.overallRating,
    required this.submittedAt,
    required this.userEmail,
    required this.userName,
    required this.categoryRatings,
  });

  factory CampFeedbackModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    Map<String, dynamic> userDetails = data['userDetails'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> ratings = data['ratings'] as Map<String, dynamic>? ?? {};

    final Map<String, int> categories = {
      'Staff Service': (ratings['staffService'] as num?)?.toInt() ?? 0,
      'Cleanliness': (ratings['cleanliness'] as num?)?.toInt() ?? 0,
      'Wait Time': (ratings['waitTime'] as num?)?.toInt() ?? 0,
      'Overall Experience': (ratings['overallExperience'] as num?)?.toInt() ?? 0,
    };

    return CampFeedbackModel(
      id: doc.id,
      campName: data['campName'] ?? '',
      comments: data['comments'] ?? '',
      overallRating: (ratings['overallSatisfaction'] as num?)?.toDouble() ?? 0.0,
      submittedAt: (data['submittedAt'] as Timestamp? ?? Timestamp.now()).toDate(),
      userEmail: userDetails['email'] ?? '',
      userName: userDetails['name'] ?? '',
      categoryRatings: categories,
    );
  }
}