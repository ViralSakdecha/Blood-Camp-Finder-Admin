// lib/screens/analytics_screen.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:blood_bank_admin/models/user_model.dart';
import 'package:blood_bank_admin/models/blood_bank_model.dart';
import 'package:blood_bank_admin/models/feedback_model.dart';
import 'package:blood_bank_admin/services/firestore_service.dart';
import 'package:blood_bank_admin/utils/app_state.dart';
import 'package:intl/intl.dart';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:csv/csv.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  late Future<List<dynamic>> _analyticsDataFuture;

  final _userChartKey = GlobalKey();
  final _bankChartKey = GlobalKey();
  final _feedbackChartKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _analyticsDataFuture = Future.wait([
      _firestoreService.getUsers().first,
      _firestoreService.getBloodBanks().first,
      _firestoreService.getFeedbacks().first,
    ]);
  }

  Future<Uint8List?> _captureWidget(GlobalKey key) async {
    try {
      final RenderRepaintBoundary boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print("Error capturing widget: $e");
      return null;
    }
  }

  Future<String?> _getDownloadsPath() async {
    Directory? directory;
    try {
      if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getDownloadsDirectory();
      }
    } catch (err) {
      print("Error: Could not get downloads directory: $err");
    }
    return directory?.path;
  }

  Future<void> _generatePdfReport(List<UserModel> users, List<BloodBankModel> banks, List<CampFeedbackModel> feedbacks) async {
    final userChartImageBytes = await _captureWidget(_userChartKey);
    final bankChartImageBytes = await _captureWidget(_bankChartKey);
    final feedbackChartImageBytes = await _captureWidget(_feedbackChartKey);

    if (userChartImageBytes == null || bankChartImageBytes == null || feedbackChartImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to capture charts for PDF.'), backgroundColor: Colors.red));
      return;
    }

    final pdf = pw.Document();
    final dateFormat = DateFormat('d MMM, yyyy');
    final pPrimaryColor = PdfColor.fromHex("#4A90E2");
    final pTextColor = PdfColor.fromHex("#4A4A4A");
    final pLightBlue = PdfColor.fromHex("#E3F2FD");

    final font = await rootBundle.load("assets/fonts/Poppins-Regular.ttf");
    final boldFont = await rootBundle.load("assets/fonts/Poppins-Bold.ttf");
    final ttf = pw.Font.ttf(font);
    final boldTtf = pw.Font.ttf(boldFont);

    final logoBytes = await rootBundle.load('assets/icon/icon_foreground.png');
    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

    final userImage = pw.MemoryImage(userChartImageBytes);
    final bankImage = pw.MemoryImage(bankChartImageBytes);
    final feedbackImage = pw.MemoryImage(feedbackChartImageBytes);

    pdf.addPage(pw.Page(
      theme: pw.ThemeData.withFont(base: ttf, bold: boldTtf),
      build: (pw.Context context) {
        return pw.Center(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Image(logoImage, height: 100, width: 100),
              pw.SizedBox(height: 20),
              pw.Text('Blood Camp Finder', style: pw.TextStyle(font: boldTtf, fontSize: 32, color: pPrimaryColor)),
              pw.SizedBox(height: 10),
              pw.Text('Comprehensive Analytics Report', style: pw.TextStyle(font: ttf, fontSize: 18, color: pTextColor)),
              pw.SizedBox(height: 30),
              pw.Text('Generated on: ${dateFormat.format(DateTime.now())}', style: pw.TextStyle(font: ttf, fontSize: 12, color: PdfColors.grey600)),
            ],
          ),
        );
      },
    ));

    pdf.addPage(pw.Page(
      theme: pw.ThemeData.withFont(base: ttf, bold: boldTtf),
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Header(level: 0, child: pw.Text('Visual Analytics Dashboard', style: pw.TextStyle(font: boldTtf, fontSize: 24, color: pPrimaryColor))),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 2,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Header(level: 1, text: 'User Blood Group Composition'),
                      pw.Image(userImage),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Header(level: 1, text: 'Top 5 States by Bank Count'),
                      pw.Image(bankImage),
                      pw.SizedBox(height: 20),
                      pw.Header(level: 1, text: 'Average Feedback Ratings'),
                      pw.Image(feedbackImage),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ));

    pdf.addPage(pw.MultiPage(
        theme: pw.ThemeData.withFont(base: ttf, bold: boldTtf),
        pageFormat: PdfPageFormat.a4,
        header: (context) => pw.Header(level: 0, child: pw.Text('Detailed Data Tables', style: pw.TextStyle(font: boldTtf, fontSize: 20, color: pPrimaryColor))),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
        ),
        build: (pw.Context context) => [
          pw.Header(level: 1, child: pw.Text('User Data')),
          pw.TableHelper.fromTextArray(
            headers: ['Name', 'Email', 'Blood Group', 'City', 'State'],
            data: users.map((user) => [user.name, user.email, user.bloodGroup, user.city, user.state]).toList(),
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerStyle: pw.TextStyle(font: boldTtf, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: pPrimaryColor),
            cellHeight: 30,
            cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft, 2: pw.Alignment.center, 3: pw.Alignment.center, 4: pw.Alignment.center},
            oddRowDecoration: pw.BoxDecoration(color: pLightBlue),
          ),
          pw.SizedBox(height: 30),
          pw.Header(level: 1, child: pw.Text('Blood Banks & Camps Data')),
          pw.TableHelper.fromTextArray(
            headers: ['Name', 'City', 'State', 'Type'],
            data: banks.map((bank) => [bank.name, bank.city, bank.state, bank.isBloodCamp ? 'Camp' : 'Bank']).toList(),
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerStyle: pw.TextStyle(font: boldTtf, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: pPrimaryColor),
            cellHeight: 30,
            cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.center, 2: pw.Alignment.center, 3: pw.Alignment.center},
            oddRowDecoration: pw.BoxDecoration(color: pLightBlue),
          ),
          pw.SizedBox(height: 30),
          pw.Header(level: 1, child: pw.Text('User Feedback Data')),
          pw.TableHelper.fromTextArray(
            headers: ['Camp Name', 'User', 'Rating (out of 5)', 'Submitted At'],
            data: feedbacks.map((fb) => [fb.campName, fb.userName, fb.overallRating.toStringAsFixed(1), dateFormat.format(fb.submittedAt)]).toList(),
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headerStyle: pw.TextStyle(font: boldTtf, color: PdfColors.white),
            headerDecoration: pw.BoxDecoration(color: pPrimaryColor),
            cellHeight: 30,
            cellAlignments: {0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft, 2: pw.Alignment.center, 3: pw.Alignment.centerRight},
            oddRowDecoration: pw.BoxDecoration(color: pLightBlue),
          ),
        ]));

    try {
      final path = await _getDownloadsPath();
      if (path == null) throw Exception("Downloads directory not found.");
      final fileName = "BloodCamp_Analytics_Report_${DateTime.now().millisecondsSinceEpoch}.pdf";
      final file = File("$path/$fileName");
      await file.writeAsBytes(await pdf.save());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Professional PDF report saved to Downloads folder!')));
      OpenFile.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving PDF: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _generateCsvReport(List<UserModel> users, List<BloodBankModel> banks, List<CampFeedbackModel> feedbacks) async {
    List<List<dynamic>> rows = [];
    final dateFormat = DateFormat('yyyy-MM-dd');
    Map<String, int> bloodGroupCounts = {};
    for (var user in users) {
      bloodGroupCounts[user.bloodGroup] = (bloodGroupCounts[user.bloodGroup] ?? 0) + 1;
    }
    rows.addAll([
      ['--- Chart Data: User Blood Group Distribution ---'],
      ['Blood Group', 'User Count'],
      ...bloodGroupCounts.entries.map((e) => [e.key, e.value])
    ]);
    rows.add([]);
    rows.addAll([
      ['--- Raw Data: All Users ---'],
      ['Name', 'Email', 'Phone', 'Blood Group', 'Gender', 'City', 'State', 'Address', 'DOB'],
      ...users.map((user) => [user.name, user.email, user.phone, user.bloodGroup, user.gender, user.city, user.state, user.address, dateFormat.format(user.dob)])
    ]);
    rows.add([]);
    rows.addAll([
      ['--- Raw Data: Blood Banks & Camps ---'],
      ['Name', 'City', 'State', 'Phone', 'Type', 'Start Date', 'End Date', 'Organized By'],
      ...banks.map((bank) => [bank.name, bank.city, bank.state, bank.phone, bank.isBloodCamp ? 'Camp' : 'Bank', dateFormat.format(bank.startDate), dateFormat.format(bank.endDate), bank.organizedBy])
    ]);
    rows.add([]);
    rows.addAll([
      ['--- Raw Data: Feedbacks ---'],
      ['Camp Name', 'User', 'Email', 'Overall Rating', 'Submitted At', 'Comments'],
      ...feedbacks.map((fb) => [fb.campName, fb.userName, fb.userEmail, fb.overallRating, dateFormat.format(fb.submittedAt), fb.comments])
    ]);
    String csv = const ListToCsvConverter().convert(rows);
    try {
      final path = await _getDownloadsPath();
      if (path == null) throw Exception("Downloads directory not found.");
      final fileName = "analytics_report_${DateTime.now().millisecondsSinceEpoch}.csv";
      final file = File("$path/$fileName");
      await file.writeAsString(csv);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV report saved to Downloads folder!')));
      OpenFile.open(file.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving CSV: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Analytics'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _analyticsDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}. Please check Firestore rules and collection names.'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No data available.'));
          }

          final List<UserModel> users = snapshot.data![0];
          final List<BloodBankModel> bloodBanks = snapshot.data![1];
          final List<CampFeedbackModel> feedbacks = snapshot.data![2];

          Widget listContent = ListView(
            padding: const EdgeInsets.all(16),
            children: [
              RepaintBoundary(
                key: _userChartKey,
                child: UserAnalyticsCard(users: users),
              ),
              const SizedBox(height: 20),
              RepaintBoundary(
                key: _bankChartKey,
                child: _buildBankAnalyticsCard(bloodBanks),
              ),
              const SizedBox(height: 20),
              RepaintBoundary(
                key: _feedbackChartKey,
                child: _buildFeedbackAnalyticsCard(feedbacks),
              ),
              const SizedBox(height: 80),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // Await the data from the future so it's available when the button is pressed
          final data = await _analyticsDataFuture;
          final List<UserModel> users = data[0];
          final List<BloodBankModel> bloodBanks = data[1];
          final List<CampFeedbackModel> feedbacks = data[2];

          showDialog(
              context: context,
              builder: (builder) {
                return AlertDialog(
                  title: const Text("Generate Report"),
                  content: const Text("Which format would you like to generate?"),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _generatePdfReport(users, bloodBanks, feedbacks);
                      },
                      child: const Text("PDF"),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _generateCsvReport(users, bloodBanks, feedbacks);
                      },
                      child: const Text("CSV"),
                    ),
                  ],
                );
              });
        },
        label: const Text("Generate Report"),
        icon: const Icon(Icons.download_rounded),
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
      color: Colors.white,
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
      color: Colors.white,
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
        bloodGroupCounts[user.bloodGroup] =
            (bloodGroupCounts[user.bloodGroup] ?? 0) + 1;
      }
    }
    final List<PieChartSectionData> sections = bloodGroupCounts.entries.map((
        entry) {
      final int index = bloodGroupCounts.keys.toList().indexOf(entry.key);
      final isTouched = index == _pieChartTouchedIndex;
      final double radius = isTouched ? 80 : 70;
      final double fontSize = isTouched ? 16 : 12;
      return PieChartSectionData(
        color: _getColorForBloodGroup(entry.key),
        value: entry.value.toDouble(),
        title: '${entry.key}\n(${entry.value})',
        radius: radius,
        titleStyle: TextStyle(fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: const [Shadow(color: Colors.black, blurRadius: 2)]),
      );
    }).toList();
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('User Blood Group Composition', style: Theme
                .of(context)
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
                            pieTouchResponse == null || pieTouchResponse
                            .touchedSection == null) {
                          _pieChartTouchedIndex = -1;
                          return;
                        }
                        _pieChartTouchedIndex = pieTouchResponse.touchedSection!
                            .touchedSectionIndex;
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
      case 'A+':
        return const Color(0xFFEF5350);
      case 'A-':
        return const Color(0xFFE57373);
      case 'B+':
        return const Color(0xFF42A5F5);
      case 'B-':
        return const Color(0xFF64B5F6);
      case 'AB+':
        return const Color(0xFFAB47BC);
      case 'AB-':
        return const Color(0xFFBA68C8);
      case 'O+':
        return const Color(0xFF66BB6A);
      case 'O-':
        return const Color(0xFF81C784);
      default:
        return Colors.grey.shade400;
    }
  }
}