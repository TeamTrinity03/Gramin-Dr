import 'package:cloud_firestore/cloud_firestore.dart';

class DiagnosisStatus {
  static const String pendingCall = 'pending_call';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
  static const String needsReview = 'needs_review';
}

class VerificationMethod {
  static const String call = 'call';
  static const String inPerson = 'in_person';
}

class Diagnosis {
  final String id;
  final String userId;
  final String? ashaWorkerId;
  final String scanType;
  final String imageUrl;
  final String aiDiagnosis;
  final String? medicationRecommendation;
  final String status; // 'pending_call' | 'approved' | 'rejected' | 'needs_review'
  final String verificationMethod; // 'call' | 'in_person'
  final String? ashaReviewNotes;
  final double? aiConfidence;
  final bool isEmergency;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final Map<String, dynamic>? patientInfo;
  final Map<String, dynamic>? metadata;
  final List<String> bookmarkedBy;

  Diagnosis({
    required this.id,
    required this.userId,
    this.ashaWorkerId,
    required this.scanType,
    required this.imageUrl,
    required this.aiDiagnosis,
    this.medicationRecommendation,
    this.status = DiagnosisStatus.pendingCall,
    this.verificationMethod = VerificationMethod.call,
    this.ashaReviewNotes,
    this.aiConfidence,
    this.isEmergency = false,
    required this.createdAt,
    this.reviewedAt,
    this.patientInfo,
    this.metadata,
    this.bookmarkedBy = const [],
  });

  bool get isApproved => status == DiagnosisStatus.approved;
  bool get isPendingCall => status == DiagnosisStatus.pendingCall;
  bool get isRejected => status == DiagnosisStatus.rejected;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'ashaWorkerId': ashaWorkerId,
      'scanType': scanType,
      'imageUrl': imageUrl,
      'aiDiagnosis': aiDiagnosis,
      'medicationRecommendation': medicationRecommendation,
      'status': status,
      'verificationMethod': verificationMethod,
      'ashaReviewNotes': ashaReviewNotes,
      'aiConfidence': aiConfidence,
      'isEmergency': isEmergency,
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'patientInfo': patientInfo,
      'metadata': metadata,
      'bookmarkedBy': bookmarkedBy,
    };
  }

  factory Diagnosis.fromMap(Map<String, dynamic> map, String docId) {
    return Diagnosis(
      id: docId,
      userId: map['userId'] ?? '',
      ashaWorkerId: map['ashaWorkerId'],
      scanType: map['scanType'] ?? 'general',
      imageUrl: map['imageUrl'] ?? '',
      aiDiagnosis: map['aiDiagnosis'] ?? '',
      medicationRecommendation: map['medicationRecommendation'],
      status: map['status'] ?? DiagnosisStatus.pendingCall,
      verificationMethod: map['verificationMethod'] ?? VerificationMethod.call,
      ashaReviewNotes: map['ashaReviewNotes'],
      aiConfidence: (map['aiConfidence'] as num?)?.toDouble(),
      isEmergency: map['isEmergency'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
      patientInfo: map['patientInfo'] != null
          ? Map<String, dynamic>.from(map['patientInfo'])
          : null,
      metadata: map['metadata'] != null
          ? Map<String, dynamic>.from(map['metadata'])
          : null,
      bookmarkedBy: map['bookmarkedBy'] != null
          ? List<String>.from(map['bookmarkedBy'])
          : [],
    );
  }

  factory Diagnosis.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Diagnosis.fromMap(data, doc.id);
  }

  Diagnosis copyWith({
    String? id,
    String? userId,
    String? ashaWorkerId,
    String? scanType,
    String? imageUrl,
    String? aiDiagnosis,
    String? medicationRecommendation,
    String? status,
    String? verificationMethod,
    String? ashaReviewNotes,
    double? aiConfidence,
    bool? isEmergency,
    DateTime? createdAt,
    DateTime? reviewedAt,
    Map<String, dynamic>? patientInfo,
    Map<String, dynamic>? metadata,
    List<String>? bookmarkedBy,
  }) {
    return Diagnosis(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      ashaWorkerId: ashaWorkerId ?? this.ashaWorkerId,
      scanType: scanType ?? this.scanType,
      imageUrl: imageUrl ?? this.imageUrl,
      aiDiagnosis: aiDiagnosis ?? this.aiDiagnosis,
      medicationRecommendation:
          medicationRecommendation ?? this.medicationRecommendation,
      status: status ?? this.status,
      verificationMethod: verificationMethod ?? this.verificationMethod,
      ashaReviewNotes: ashaReviewNotes ?? this.ashaReviewNotes,
      aiConfidence: aiConfidence ?? this.aiConfidence,
      isEmergency: isEmergency ?? this.isEmergency,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      patientInfo: patientInfo ?? this.patientInfo,
      metadata: metadata ?? this.metadata,
      bookmarkedBy: bookmarkedBy ?? this.bookmarkedBy,
    );
  }
}
