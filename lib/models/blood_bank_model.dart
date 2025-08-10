  // lib/models/blood_bank_model.dart
  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:intl/intl.dart';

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

    static final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');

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

    /// Parses a date stored as a String ("yyyy-MM-dd") or a Timestamp
    static DateTime _parseDate(dynamic dateValue) {
      if (dateValue is String) {
        return DateTime.tryParse(dateValue) ?? DateTime.now();
      } else if (dateValue is Timestamp) {
        // If somehow still stored as Timestamp, fallback conversion
        return dateValue.toDate();
      }
      return DateTime.now();
    }

    factory BloodBankModel.fromFirestore(DocumentSnapshot doc) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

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
        startDate: _parseDate(data['start_date']),
        endDate: _parseDate(data['end_date']),
        latitude: (data['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (data['longitude'] as num?)?.toDouble() ?? 0.0,
      );
    }

    /// Converts the model to Firestore-friendly map
    /// Dates are stored as yyyy-MM-dd strings (no time component)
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
        'start_date': _dateFormat.format(startDate),
        'end_date': _dateFormat.format(endDate),
        'latitude': latitude,
        'longitude': longitude,
      };
    }
  }
