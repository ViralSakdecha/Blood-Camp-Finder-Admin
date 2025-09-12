import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  String name;
  String email;
  String phone;
  String bloodGroup;
  String address;
  String gender;
  String state;
  String city;
  DateTime dob;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.bloodGroup,
    required this.address,
    required this.gender,
    required this.state,
    required this.city,
    required this.dob,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      bloodGroup: data['bloodGroup'] ?? '',
      address: data['address'] ?? '',
      gender: data['gender'] ?? '',
      state: data['state'] ?? 'N/A',
      city: data['city'] ?? 'N/A',
      dob: (data['dob'] as Timestamp).toDate(),
      createdAt: (data['created_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'bloodGroup': bloodGroup,
      'address': address,
      'gender': gender,
      'state': state,
      'city': city,
      'dob': dob,
    };
  }
}