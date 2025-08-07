// lib/models/feedback_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class CampFeedbackModel {
  final String id;
  final String campName;
  final String comments;
  final double overallRating; // This will now be mapped from 'overallSatisfaction'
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

    // Safely access nested maps, providing empty maps as a fallback
    Map<String, dynamic> userDetails = data['userDetails'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> ratings = data['ratings'] as Map<String, dynamic>? ?? {};

    // Create the category ratings map from the nested 'ratings' map
    final Map<String, int> categories = {
      'Cleanliness': (ratings['cleanliness'] as num?)?.toInt() ?? 0,
      'Experience': (ratings['experience'] as num?)?.toInt() ?? 0,
      'Staff Behavior': (ratings['staffBehavior'] as num?)?.toInt() ?? 0,
      'Wait Time': (ratings['waitTime'] as num?)?.toInt() ?? 0,
    };

    return CampFeedbackModel(
      id: doc.id,
      campName: data['campName'] ?? '',
      comments: data['comments'] ?? '',
      // Map overallSatisfaction to overallRating for consistency in the app
      overallRating: (ratings['overallSatisfaction'] as num?)?.toDouble() ?? 0.0,
      submittedAt: (data['submittedAt'] as Timestamp? ?? Timestamp.now()).toDate(),
      userEmail: userDetails['email'] ?? '',
      userName: userDetails['name'] ?? '',
      categoryRatings: categories,
    );
  }
}
