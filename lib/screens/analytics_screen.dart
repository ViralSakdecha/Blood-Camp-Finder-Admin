// lib/screens/analytics_screen.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/user_model.dart';
import 'package:blood_bank_admin/models/blood_bank_model.dart';
import 'package:blood_bank_admin/models/feedback_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/app_state.dart'; // <-- IMPORT

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Analytics'),
      ),
      body: StreamBuilder<List<dynamic>>(
        stream: Stream.fromFuture(Future.wait([
          _firestoreService.getUsers().first,
          _firestoreService.getBloodBanks().first,
          _firestoreService.getFeedbacks().first,
        ])),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('No data available.'));
          }

          final List<UserModel> users = snapshot.data![0];
          final List<BloodBankModel> bloodBanks = snapshot.data![1];
          final List<CampFeedbackModel> feedbacks = snapshot.data![2];

          Widget listContent = ListView(
            padding: const EdgeInsets.all(16),
            children: [
              UserAnalyticsCard(users: users),
              const SizedBox(height: 20),
              _buildBankAnalyticsCard(bloodBanks),
              const SizedBox(height: 20),
              _buildFeedbackAnalyticsCard(feedbacks),
            ],
          );

          if (!AppAnimationState.hasAnalyticsAnimated) {
            listContent = listContent.animate(onComplete: (controller) {
              AppAnimationState.hasAnalyticsAnimated = true;
            }).fade(duration: 500.ms).slideY(begin: 0.2);
          }

          return listContent;
        },
      ),
    );
  }

  Widget _buildBankAnalyticsCard(List<BloodBankModel> bloodBanks) {
    if (bloodBanks.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No bank data.')));

    Map<String, int> stateCounts = {};
    for (var bank in bloodBanks) {
      if (bank.state.isNotEmpty) {
        stateCounts[bank.state] = (stateCounts[bank.state] ?? 0) + 1;
      }
    }
    final sortedStates = stateCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final int maxCount = sortedStates.isNotEmpty ? sortedStates.first.value : 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Top 5 States by Bank Count', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ...sortedStates.take(5).map((state) => _buildStateProgressRow(state.key, state.value, maxCount)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackAnalyticsCard(List<CampFeedbackModel> feedbacks) {
    if (feedbacks.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No feedback data.')));

    Map<String, double> totalCategoryRatings = {};
    Map<String, int> categoryCounts = {};

    for (var feedback in feedbacks) {
      feedback.categoryRatings.forEach((key, value) {
        totalCategoryRatings[key] = (totalCategoryRatings[key] ?? 0) + value;
        categoryCounts[key] = (categoryCounts[key] ?? 0) + 1;
      });
    }

    final Map<String, double> avgCategoryRatings = totalCategoryRatings.map(
          (key, value) => MapEntry(key, value / (categoryCounts[key] ?? 1)),
    );

    final barGroups = avgCategoryRatings.entries.map((entry) {
      final int index = avgCategoryRatings.keys.toList().indexOf(entry.key);
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: entry.value,
            color: _getRatingColor(entry.value),
            width: 22,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)),
          ),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Average Category Ratings', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: BarChart(
                BarChartData(
                  barGroups: barGroups,
                  maxY: 5,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      tooltipBgColor: Colors.blueGrey,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        String value = rod.toY.toStringAsFixed(2);
                        return BarTooltipItem(
                          value,
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final String title = avgCategoryRatings.keys.toList()[value.toInt()];
                          return SideTitleWidget(axisSide: meta.axisSide, space: 8, child: Text(title, style: const TextStyle(fontSize: 10)));
                        },
                        reservedSize: 38,
                      ),
                    ),
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStateProgressRow(String state, int count, int maxCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(state, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('$count Banks', style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: count / maxCount,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  Color _getRatingColor(double rating) {
    if (rating >= 4.0) return Colors.green;
    if (rating >= 2.5) return Colors.orange;
    return Colors.red;
  }
}

class UserAnalyticsCard extends StatefulWidget {
  final List<UserModel> users;
  const UserAnalyticsCard({super.key, required this.users});

  @override
  State<UserAnalyticsCard> createState() => _UserAnalyticsCardState();
}

class _UserAnalyticsCardState extends State<UserAnalyticsCard> {
  int _pieChartTouchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    if (widget.users.isEmpty) {
      return const Card(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Text('No user data.'),
          ));
    }

    Map<String, int> bloodGroupCounts = {};
    for (var user in widget.users) {
      if (user.bloodGroup.isNotEmpty) {
        bloodGroupCounts[user.bloodGroup] = (bloodGroupCounts[user.bloodGroup] ?? 0) + 1;
      }
    }

    final List<PieChartSectionData> sections =
    bloodGroupCounts.entries.map((entry) {
      final int index = bloodGroupCounts.keys.toList().indexOf(entry.key);
      final isTouched = index == _pieChartTouchedIndex;
      final double radius = isTouched ? 80 : 70;
      final double fontSize = isTouched ? 16 : 12;

      return PieChartSectionData(
        color: _getColorForBloodGroup(entry.key),
        value: entry.value.toDouble(),
        title: '${entry.key}\n(${entry.value})',
        radius: radius,
        titleStyle: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: const [Shadow(color: Colors.black, blurRadius: 2)]),
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('User Blood Group Composition',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: PieChart(
                PieChartData(
                  pieTouchData: PieTouchData(
                    touchCallback: (FlTouchEvent event, pieTouchResponse) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            pieTouchResponse == null ||
                            pieTouchResponse.touchedSection == null) {
                          _pieChartTouchedIndex = -1;
                          return;
                        }
                        _pieChartTouchedIndex =
                            pieTouchResponse.touchedSection!.touchedSectionIndex;
                      });
                    },
                  ),
                  sections: sections,
                  centerSpaceRadius: 40,
                  sectionsSpace: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getColorForBloodGroup(String bloodGroup) {
    switch (bloodGroup) {
      case 'A+': return const Color(0xFFEF5350);
      case 'A-': return const Color(0xFFE57373);
      case 'B+': return const Color(0xFF42A5F5);
      case 'B-': return const Color(0xFF64B5F6);
      case 'AB+': return const Color(0xFFAB47BC);
      case 'AB-': return const Color(0xFFBA68C8);
      case 'O+': return const Color(0xFF66BB6A);
      case 'O-': return const Color(0xFF81C784);
      default: return Colors.grey.shade400;
    }
  }
}