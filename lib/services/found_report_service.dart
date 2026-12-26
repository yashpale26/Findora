import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../queries/models/item_report_model.dart';

class FoundReportResult {
  final bool success;
  final String message;
  final String? reportId;

  const FoundReportResult({
    required this.success,
    required this.message,
    this.reportId,
  });
}

class FoundReportService {
  FoundReportService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _mlApiUrl = String.fromEnvironment(
    'ML_API_URL',
    defaultValue: '',
  );

  static String _resolveUploadEndpoint() {
    final String base = _mlApiUrl.trim();
    if (base.isEmpty) return '';
    final Uri parsed = Uri.parse(base);
    return parsed.replace(path: '/upload-image').toString();
  }

  static Future<FoundReportResult> submitFoundReport({
    required String itemName,
    required File imageFile,
    required List<String> characteristics,
    required String location,
    required String date,
    required String time,
    required String description,
  }) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      return const FoundReportResult(
        success: false,
        message: 'You must be signed in to submit a found item report.',
      );
    }

    final String uploadUrl = _resolveUploadEndpoint();
    if (uploadUrl.isEmpty) {
      return const FoundReportResult(
        success: false,
        message:
        'Image server URL is not configured. Pass --dart-define=ML_API_URL=http://<YOUR_IP>:8000/analyse-found-item.',
      );
    }

    try {
      final String uid = currentUser.uid;
      final String docId = _firestore.collection('found_reports').doc().id;

      // Upload single image to your Python server
      final http.MultipartRequest request =
      http.MultipartRequest('POST', Uri.parse(uploadUrl));
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );
      final http.StreamedResponse streamed = await request.send();
      final http.Response response = await http.Response.fromStream(streamed);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return FoundReportResult(
          success: false,
          message: 'Image upload failed (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      final String downloadUrl = decoded is Map<String, dynamic>
          ? (decoded['imageUrl'] ?? '').toString()
          : '';

      if (downloadUrl.isEmpty) {
        return const FoundReportResult(
          success: false,
          message: 'Image server did not return a valid imageUrl.',
        );
      }

      final ItemReportModel report = ItemReportModel(
        id: docId,
        type: ReportType.found,
        userId: uid,
        itemName: itemName.trim(),
        imageUrl: downloadUrl,
        characteristics: characteristics
            .map((String c) => c.trim())
            .where((String c) => c.isNotEmpty)
            .toList(),
        location: location.trim(),
        date: date.trim(),
        time: time.trim(),
        description: description.trim(),
        status: 'active',
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('found_reports')
          .doc(docId)
          .set(report.toFirestore());

      return FoundReportResult(
        success: true,
        reportId: docId,
        message: 'Found item report submitted successfully.',
      );
    } on FirebaseException catch (e) {
      return FoundReportResult(
        success: false,
        message: e.message ?? 'Firestore error while saving report (${e.code}).',
      );
    } catch (_) {
      return const FoundReportResult(
        success: false,
        message: 'Network error while uploading image to Python server.',
      );
    }
  }
}