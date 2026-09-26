import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/platform_utils.dart';
import '../models/diagnosis.dart';

class DiagnosisService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Submit a new AI diagnosis to Firestore with initial status 'pending_call'.
  static Future<Diagnosis?> submitDiagnosis({
    required String scanType,
    required String aiDiagnosis,
    String? medicationRecommendation,
    Uint8List? imageBytes,
    String? imageUrl,
    double? aiConfidence,
    bool isEmergency = false,
    Map<String, dynamic>? patientInfoOverride,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        debugPrint("DiagnosisService: No authenticated user found!");
        throw Exception("User must be logged in to submit diagnosis.");
      }

      debugPrint("DiagnosisService: Attempting upload for user UID: ${user.uid} (isAnonymous: ${user.isAnonymous})");

      String uploadedImageUrl = imageUrl ?? '';
      if (imageBytes != null && imageBytes.isNotEmpty) {
        final storagePath =
            'diagnoses/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        try {
          uploadedImageUrl = await PlatformUtils.uploadBytesToStorage(
            storagePath: storagePath,
            bytes: imageBytes,
          );
        } catch (storageError) {
          debugPrint('DiagnosisService: Storage Upload Failed (Continuing without image): $storageError');
          // We continue so the document is still created in Firestore
        }
      }

      // Fetch patient info from user profile if not provided
      Map<String, dynamic> patientInfo = patientInfoOverride ?? {};
      if (patientInfo.isEmpty) {
        final userDoc =
            await _firestore.collection(FirestoreCollections.users).doc(user.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          final data = userDoc.data()!;
          patientInfo = {
            'name': data['fullName'] ?? 'Patient',
            'phone': data['mobile'] ?? '',
            'age': data['age'] ?? '',
            'village': data['address'] ?? '',
          };
        }
      }

      final docRef = _firestore.collection(FirestoreCollections.diagnoses).doc();
      final newDiagnosis = Diagnosis(
        id: docRef.id,
        userId: user.uid,
        scanType: scanType,
        imageUrl: uploadedImageUrl,
        aiDiagnosis: aiDiagnosis,
        medicationRecommendation: medicationRecommendation,
        status: DiagnosisStatus.pendingCall,
        verificationMethod: VerificationMethod.call,
        aiConfidence: aiConfidence,
        isEmergency: isEmergency,
        createdAt: DateTime.now(),
        patientInfo: patientInfo,
      );

      await docRef.set(newDiagnosis.toMap());
      debugPrint('Diagnosis submitted successfully with ID: ${docRef.id}');
      return newDiagnosis;
    } catch (e) {
      debugPrint('Error submitting diagnosis: $e');
      if (e.toString().contains('unauthorized')) {
        throw Exception("Firebase Storage Error: Permission Denied. Please ensure you have applied the latest storage.rules in your Firebase Console and that Storage is 'Enabled'.");
      }
      rethrow;
    }
  }

  /// Called by ASHA Worker after phone call verification to approve the diagnosis.
  /// Updates status to 'approved', sets reviewedAt timestamp, and reveals medication recommendation to user.
  static Future<void> confirmCallVerification({
    required String diagnosisId,
    String? reviewNotes,
    String verificationMethod = VerificationMethod.call,
  }) async {
    try {
      final ashaUser = _auth.currentUser;
      await _firestore
          .collection(FirestoreCollections.diagnoses)
          .doc(diagnosisId)
          .set({
        'status': DiagnosisStatus.approved,
        'verificationMethod': verificationMethod,
        'ashaWorkerId': ashaUser?.uid,
        'ashaReviewNotes': reviewNotes,
        'reviewedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Audit log entry
      await _firestore.collection(FirestoreCollections.auditLog).add({
        'action': 'diagnosis_approved_via_call',
        'diagnosisId': diagnosisId,
        'performedBy': ashaUser?.uid ?? 'unknown',
        'verificationMethod': verificationMethod,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint('Diagnosis $diagnosisId verified and approved.');
    } catch (e) {
      debugPrint('Error confirming call verification: $e');
      rethrow;
    }
  }

  /// Called by ASHA Worker to reject a diagnosis.
  static Future<void> rejectDiagnosis({
    required String diagnosisId,
    required String reasonNotes,
  }) async {
    try {
      final ashaUser = _auth.currentUser;
      await _firestore
          .collection(FirestoreCollections.diagnoses)
          .doc(diagnosisId)
          .set({
        'status': DiagnosisStatus.rejected,
        'ashaWorkerId': ashaUser?.uid,
        'ashaReviewNotes': reasonNotes,
        'reviewedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _firestore.collection(FirestoreCollections.auditLog).add({
        'action': 'diagnosis_rejected',
        'diagnosisId': diagnosisId,
        'performedBy': ashaUser?.uid ?? 'unknown',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error rejecting diagnosis: $e');
      rethrow;
    }
  }

  /// Stream of pending call verification cases for the ASHA Web Dashboard queue.
  /// Prioritizes AI-flagged emergencies first, then sorted by most recent.
  static Stream<List<Diagnosis>> getCallVerificationQueueStream() {
    debugPrint("DiagnosisService: Initializing Call Verification Queue Stream");
    return _firestore
        .collection(FirestoreCollections.diagnoses)
        .where('status', isEqualTo: DiagnosisStatus.pendingCall)
        .snapshots()
        .map((snapshot) {
      debugPrint("DiagnosisService: Received ${snapshot.docs.length} pending diagnoses from Firestore");
      final docs = snapshot.docs.map((doc) => Diagnosis.fromFirestore(doc)).toList();
      // Sort: isEmergency first, then createdAt descending
      docs.sort((a, b) {
        if (a.isEmergency != b.isEmergency) {
          return a.isEmergency ? -1 : 1;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      return docs;
    });
  }

  /// Stream of diagnoses for a specific patient (for user Reports view).
  static Stream<List<Diagnosis>> getUserDiagnosesStream(String userId) {
    return _firestore
        .collection(FirestoreCollections.diagnoses)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Diagnosis.fromFirestore(doc)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  /// Stream of a single diagnosis document for real-time updates.
  static Stream<Diagnosis?> getDiagnosisStream(String diagnosisId) {
    return _firestore
        .collection(FirestoreCollections.diagnoses)
        .doc(diagnosisId)
        .snapshots()
        .map((doc) => doc.exists ? Diagnosis.fromFirestore(doc) : null);
  }

  /// Toggle bookmark status for a specific ASHA worker
  static Future<void> toggleBookmark(String diagnosisId, String ashaUserId) async {
    final docRef = _firestore.collection(FirestoreCollections.diagnoses).doc(diagnosisId);
    final doc = await docRef.get();
    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    final List<String> bookmarkedBy = List<String>.from(data['bookmarkedBy'] ?? []);

    if (bookmarkedBy.contains(ashaUserId)) {
      bookmarkedBy.remove(ashaUserId);
    } else {
      bookmarkedBy.add(ashaUserId);
    }

    await docRef.update({'bookmarkedBy': bookmarkedBy});
  }

  /// Stream of all diagnoses (for History view)
  static Stream<List<Diagnosis>> getAllDiagnosesStream() {
    return _firestore
        .collection(FirestoreCollections.diagnoses)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Diagnosis.fromFirestore(doc)).toList();
    });
  }

  /// Stream of diagnoses bookmarked by a specific user
  static Stream<List<Diagnosis>> getBookmarkedDiagnosesStream(String ashaUserId) {
    return _firestore
        .collection(FirestoreCollections.diagnoses)
        .where('bookmarkedBy', arrayContains: ashaUserId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Diagnosis.fromFirestore(doc)).toList();
    });
  }
}
