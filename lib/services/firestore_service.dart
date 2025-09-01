// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:blood_bank_admin/models/user_model.dart';
import 'package:blood_bank_admin/models/blood_bank_model.dart';
import 'package:blood_bank_admin/models/feedback_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Get Streams
  Stream<List<UserModel>> getUsers() {
    print("FirestoreService: Attempting to get 'users' collection...");
    return _db.collection('users').snapshots().map((snapshot) {
      print("FirestoreService: Successfully received 'users' data snapshot.");
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    });
  }

  Stream<List<BloodBankModel>> getBloodBanks() {
    print("FirestoreService: Attempting to get 'bloodbanks' collection...");
    return _db.collection('bloodbanks').snapshots().map((snapshot) {
      print("FirestoreService: Successfully received 'bloodbanks' data snapshot.");
      return snapshot
          .docs
          .map((doc) => BloodBankModel.fromFirestore(doc))
          .toList();
    });
  }

  Stream<List<CampFeedbackModel>> getFeedbacks() {
    print("FirestoreService: Attempting to get 'campFeedbacks' collection...");
    return _db
        .collection('campFeedbacks')
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      print("FirestoreService: Successfully received 'campFeedbacks' data snapshot.");
      return snapshot.docs
          .map((doc) => CampFeedbackModel.fromFirestore(doc))
          .toList();
    });
  }

  // User CRUD
  Future<void> updateUser(UserModel user) {
    return _db.collection('users').doc(user.id).update(user.toMap());
  }

  Future<void> removeUser(String userId) {
    return _db.collection('users').doc(userId).delete();
  }

  // BloodBank CRUD
  Future<void> addBloodBank(BloodBankModel bloodBank) {
    return _db.collection('bloodbanks').add(bloodBank.toMap());
  }

  Future<void> updateBloodBank(BloodBankModel bloodBank) {
    return _db
        .collection('bloodbanks')
        .doc(bloodBank.id)
        .update(bloodBank.toMap());
  }

  Future<void> removeBloodBank(String bloodBankId) {
    return _db.collection('bloodbanks').doc(bloodBankId).delete();
  }

  // Feedback CRUD
  Future<void> removeFeedback(String feedbackId) {
    return _db.collection('campFeedbacks').doc(feedbackId).delete();
  }

  // Admin Login
  Future<bool> loginAdmin(String email, String password) async {
    final querySnapshot = await _db
        .collection('admin')
        .where('email', isEqualTo: email)
        .where('password', isEqualTo: password)
        .limit(1)
        .get();
    return querySnapshot.docs.isNotEmpty;
  }
}