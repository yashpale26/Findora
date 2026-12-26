import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../queries/models/item_report_model.dart';

class ReportService {
  ReportService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static String? get currentUserId => _auth.currentUser?.uid;

  static Stream<List<ItemReportModel>> watchUserReports(ReportType type) {
    final String? uid = currentUserId;
    if (uid == null) {
      return Stream<List<ItemReportModel>>.value(const <ItemReportModel>[]);
    }

    final String collectionName =
    type == ReportType.found ? 'found_reports' : 'lost_reports';

    return _firestore
        .collection(collectionName)
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
    final List<ItemReportModel> reports = snapshot.docs
        .map(
    (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
    ItemReportModel.fromFirestore(doc, type),
    )
        .toList();

    reports.sort((ItemReportModel a, ItemReportModel b) {
    final DateTime timeA =
    a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final DateTime timeB =
    b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return timeB.compareTo(timeA);
    });

    return reports;
    });
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>?>
  watchCurrentUserProfile() {
    final String? uid = currentUserId;
    if (uid == null) {
      return Stream<DocumentSnapshot<Map<String, dynamic>>?>.value(null);
    }

    return _firestore.collection('users').doc(uid).snapshots();
  }
}