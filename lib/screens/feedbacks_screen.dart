// lib/screens/feedbacks_screen.dart
import 'package:blood_bank_admin/utils/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/feedback_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/dialogs.dart';
import 'package:intl/intl.dart';

class FeedbacksScreen extends StatelessWidget {
  const FeedbacksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('View Feedbacks')),
      body: StreamBuilder<List<CampFeedbackModel>>(
        stream: firestoreService.getFeedbacks(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No feedbacks found.'));
          }

          final feedbacks = snapshot.data!;

          Widget listWidget = ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            itemCount: feedbacks.length,
            itemBuilder: (context, index) {
              final feedback = feedbacks[index];
              final displayName = feedback.userName.isNotEmpty
                  ? feedback.userName
                  : (feedback.userEmail.isNotEmpty ? feedback.userEmail : 'Anonymous User');

              return Card(
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.amber.withOpacity(0.1),
                    child: Text(
                      feedback.overallRating.toStringAsFixed(0),
                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text('Feedback from $displayName', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(feedback.campName, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  childrenPadding: const EdgeInsets.all(16.0),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    _buildDetailRow(Icons.campaign_outlined, 'Camp', feedback.campName),
                    _buildDetailRow(Icons.calendar_today_outlined, 'Submitted', DateFormat.yMMMd().add_jm().format(feedback.submittedAt)),
                    const SizedBox(height: 16),
                    if (feedback.comments.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '"${feedback.comments}"',
                          style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.black54),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text('Category Ratings:', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...feedback.categoryRatings.entries.map(
                          (e) => _buildDetailRow(Icons.star_border_outlined, e.key, '${e.value} / 5 ★'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          label: const Text('Delete', style: TextStyle(color: Colors.red)),
                          onPressed: () => confirmDelete(context, 'feedback', feedback.id, firestoreService.removeFeedback),
                        ),
                      ],
                    )
                  ],
                ),
              );
            },
          );

          if (!AppAnimationState.hasFeedbacksAnimated) {
            AppAnimationState.hasFeedbacksAnimated = true;
            listWidget = listWidget.animate().fade(duration: 500.ms).slideY(begin: 0.2);
          }

          return listWidget;
        },
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text('$title: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey.shade800))),
        ],
      ),
    );
  }
}