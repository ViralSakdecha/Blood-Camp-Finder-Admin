// lib/models/blood_bank_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class BloodBankModel {
  final String id;
  String name;
  String address;
  String city;
  String state;
  String phone;
  String hoursActive;
  List<String> bloodRequired;
  bool isBloodCamp;
  String organizedBy;
  DateTime startDate;
  DateTime endDate;
  double latitude;
  double longitude;

  BloodBankModel({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.state,
    required this.phone,
    required this.hoursActive,
    required this.bloodRequired,
    required this.isBloodCamp,
    required this.organizedBy,
    required this.startDate,
    required this.endDate,
    required this.latitude,
    required this.longitude,
  });

  // Helper function to safely parse dates from Firestore
  static DateTime _parseDate(dynamic dateValue) {
    if (dateValue is Timestamp) {
      return dateValue.toDate();
    } else if (dateValue is String) {
      return DateTime.tryParse(dateValue) ?? DateTime.now();
    }
    // Return current date as a fallback
    return DateTime.now();
  }

  factory BloodBankModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return BloodBankModel(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      state: data['state'] ?? '',
      phone: data['phone'] ?? '',
      hoursActive: data['hours_active'] ?? '',
      bloodRequired: List<String>.from(data['blood_required'] ?? []),
      isBloodCamp: data['is_blood_camp'] ?? false,
      organizedBy: data['organized_by'] ?? '',
      // Use the new helper function to handle dates safely
      startDate: _parseDate(data['start_date']),
      endDate: _parseDate(data['end_date']),
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'city': city,
      'state': state,
      'phone': phone,
      'hours_active': hoursActive,
      'blood_required': bloodRequired,
      'is_blood_camp': isBloodCamp,
      'organized_by': organizedBy,
      // Always save as a Timestamp for consistency
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}