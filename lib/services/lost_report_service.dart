import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../queries/models/item_report_model.dart';

class ItemMatchComparison {
  final String reportId;
  final ItemReportModel foundReport;
  final double nameSimilarity;
  final double characteristicsSimilarity;
  final double spatioTemporalSimilarity;
  final double descriptionSimilarity;
  final double? imageSimilarity;
  final double overallConfidence;

  const ItemMatchComparison({
    required this.reportId,
    required this.foundReport,
    required this.nameSimilarity,
    required this.characteristicsSimilarity,
    required this.spatioTemporalSimilarity,
    required this.descriptionSimilarity,
    this.imageSimilarity,
    required this.overallConfidence,
  });
}

class LostMatchSearchResult {
  final bool success;
  final String message;
  final String? lostReportId;
  final List<ItemMatchComparison> matches;

  const LostMatchSearchResult({
    required this.success,
    required this.message,
    this.lostReportId,
    this.matches = const <ItemMatchComparison>[],
  });
}

class LostReportService {
  LostReportService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _mlApiUrl = String.fromEnvironment(
    'ML_API_URL',
    defaultValue: '',
  );

  static const String _mlMatchApiUrl = String.fromEnvironment(
    'ML_MATCH_API_URL',
    defaultValue: '',
  );

  static String _resolveUploadEndpoint() {
    final String base = _mlApiUrl.trim();
    if (base.isEmpty) return '';
    final Uri parsed = Uri.parse(base);
    return parsed.replace(path: '/upload-image').toString();
  }

  static Future<LostMatchSearchResult> submitLostAndFindMatches({
    required String itemName,
    File? imageFile,
    required List<String> characteristics,
    required String location,
    required String date,
    required String time,
    required String description,
  }) async {
    final User? user = _auth.currentUser;
    if (user == null) {
      return const LostMatchSearchResult(
        success: false,
        message: 'You must be logged in to submit a lost item report.',
      );
    }

    try {
      final String uid = user.uid;
      final String docId = _firestore.collection('lost_reports').doc().id;
      String? uploadedImageUrl;

      if (imageFile != null) {
        final String uploadUrl = _resolveUploadEndpoint();
        if (uploadUrl.isEmpty) {
          return const LostMatchSearchResult(
            success: false,
            message:
            'Image server URL is not configured. Run Flutter with --dart-define=ML_API_URL=http://<YOUR_IP>:8000/analyse-found-item.',
          );
        }

        final http.MultipartRequest request =
        http.MultipartRequest('POST', Uri.parse(uploadUrl));
        request.files.add(
          await http.MultipartFile.fromPath('image', imageFile.path),
        );
        final http.StreamedResponse streamed = await request.send();
        final http.Response response = await http.Response.fromStream(streamed);

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return LostMatchSearchResult(
            success: false,
            message: 'Lost image upload failed (HTTP ${response.statusCode}).',
          );
        }

        final dynamic decoded = jsonDecode(response.body);
        final String imgUrl = decoded is Map<String, dynamic>
            ? (decoded['imageUrl'] ?? '').toString().trim()
            : '';
        if (imgUrl.isEmpty) {
          return const LostMatchSearchResult(
            success: false,
            message: 'Image server did not return a valid imageUrl.',
          );
        }
        uploadedImageUrl = imgUrl;
      }

      final List<String> cleanChars = characteristics
          .map((String c) => c.trim())
          .where((String c) => c.isNotEmpty)
          .toList();

      final ItemReportModel lostReport = ItemReportModel(
        id: docId,
        type: ReportType.lost,
        userId: uid,
        itemName: itemName.trim(),
        imageUrl: uploadedImageUrl,
        characteristics: cleanChars,
        location: location.trim(),
        date: date.trim(),
        time: time.trim(),
        description: description.trim(),
        status: 'active',
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('lost_reports')
          .doc(docId)
          .set(lostReport.toFirestore());

      final QuerySnapshot<Map<String, dynamic>> foundSnapshot = await _firestore
        .collection('found_reports')
        .where('status', isEqualTo: 'active')
        .get();

    final List<ItemMatchComparison> comparisons = <ItemMatchComparison>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
    in foundSnapshot.docs) {
    final ItemReportModel foundItem =
    ItemReportModel.fromFirestore(doc, ReportType.found);

    final double nameSim = _textSimilarity(
    lostReport.itemName,
    foundItem.itemName,
    );
    final double charSim = _textSimilarity(
    lostReport.characteristics.join(' '),
    foundItem.characteristics.join(' '),
    );
    final double spatioSim = _spatioTemporalSimilarity(
    lostLoc: lostReport.location,
    lostDate: lostReport.date,
    lostTime: lostReport.time,
    foundLoc: foundItem.location,
    foundDate: foundItem.date,
    foundTime: foundItem.time,
    );
    final double descSim = _textSimilarity(
    lostReport.description,
    foundItem.description,
    );

    double? imgSim;
    if (imageFile != null &&
    foundItem.imageUrl != null &&
    foundItem.imageUrl!.trim().isNotEmpty &&
    _mlMatchApiUrl.trim().isNotEmpty) {
    imgSim = await _fetchMlImageSimilarity(
    lostImageFile: imageFile,
    foundImageUrl: foundItem.imageUrl!,
    );
    }

    final double overall = imgSim != null
    ? (nameSim * 0.20) +
    (imgSim * 0.30) +
    (charSim * 0.20) +
    (spatioSim * 0.15) +
    (descSim * 0.15)
        : (nameSim * 0.25) +
    (charSim * 0.25) +
    (spatioSim * 0.20) +
    (descSim * 0.30);

    if (overall >= 25.0) {
    comparisons.add(
    ItemMatchComparison(
    reportId:
    'FND-${doc.id.substring(0, min(8, doc.id.length)).toUpperCase()}',
    foundReport: foundItem,
    nameSimilarity: double.parse(nameSim.toStringAsFixed(1)),
    characteristicsSimilarity:
    double.parse(charSim.toStringAsFixed(1)),
    spatioTemporalSimilarity:
    double.parse(spatioSim.toStringAsFixed(1)),
    descriptionSimilarity: double.parse(descSim.toStringAsFixed(1)),
    imageSimilarity: imgSim != null
    ? double.parse(imgSim.toStringAsFixed(1))
        : null,
    overallConfidence: double.parse(overall.toStringAsFixed(1)),
    ),
    );
    }
    }

    comparisons.sort(
    (ItemMatchComparison a, ItemMatchComparison b) =>
    b.overallConfidence.compareTo(a.overallConfidence),
    );

    if (comparisons.isEmpty) {
    return LostMatchSearchResult(
    success: true,
    lostReportId: docId,
    matches: const <ItemMatchComparison>[],
    message:
    'Lost report saved. No matching found item was identified in Firebase yet.',
    );
    }

    for (final ItemMatchComparison match in comparisons) {
    await saveMatchHistory(
    reportId: match.reportId,
    lostReportId: docId,
    lostReport: lostReport,
    match: match,
    );
    }

    return LostMatchSearchResult(
    success: true,
    lostReportId: docId,
    matches: comparisons,
    message:
    'Found ${comparisons.length} potential match(es) from live Firebase reports.',
    );
    } on FirebaseException catch (e) {
    return LostMatchSearchResult(
    success: false,
    message:
    e.message ?? 'Firebase error during lost report matching (${e.code}).',
    );
    } catch (_) {
    return const LostMatchSearchResult(
    success: false,
    message: 'Unexpected error while saving lost report or running matching.',
    );
    }
  }

  static Future<double?> _fetchMlImageSimilarity({
    required File lostImageFile,
    required String foundImageUrl,
  }) async {
    try {
      final Uri uri = Uri.parse(_mlMatchApiUrl.trim());
      final http.MultipartRequest request = http.MultipartRequest('POST', uri);
      request.fields['found_image_url'] = foundImageUrl;
      request.files.add(
        await http.MultipartFile.fromPath('lost_image', lostImageFile.path),
      );
      final http.StreamedResponse streamed = await request.send();
      final http.Response res = await http.Response.fromStream(streamed);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final dynamic body = jsonDecode(res.body);
        if (body is Map<String, dynamic> && body['similarity'] != null) {
          final double? raw = double.tryParse(body['similarity'].toString());
          if (raw != null) {
            return (raw <= 1.0 ? raw * 100.0 : raw).clamp(0.0, 100.0);
          }
        }
      }
    } catch (_) {
      // Ignore ML endpoint failure so text/attribute matching still succeeds
    }
    return null;
  }

  static Future<void> saveMatchHistory({
    required String reportId,
    required String lostReportId,
    required ItemReportModel lostReport,
    required ItemMatchComparison match,
  }) async {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) return;

    await _firestore.collection('match_reports').doc(reportId).set(<String, dynamic>{
      'reportId': reportId,
      'userId': uid,
      'lostReportId': lostReportId,
      'foundReportId': match.foundReport.id,
      'foundReportUserId': match.foundReport.userId,
      'overallConfidence': match.overallConfidence,
      'scores': <String, dynamic>{
        'nameSimilarity': match.nameSimilarity,
        'characteristicsSimilarity': match.characteristicsSimilarity,
        'spatioTemporalSimilarity': match.spatioTemporalSimilarity,
        'descriptionSimilarity': match.descriptionSimilarity,
        'imageSimilarity': match.imageSimilarity,
      },
      'foundSnapshot': <String, dynamic>{
        'itemName': match.foundReport.itemName,
        'characteristics': match.foundReport.characteristics,
        'location': match.foundReport.location,
        'date': match.foundReport.date,
        'time': match.foundReport.time,
        'description': match.foundReport.description,
        'imageUrl': match.foundReport.imageUrl,
      },
      'lostSnapshot': <String, dynamic>{
        'itemName': lostReport.itemName,
        'characteristics': lostReport.characteristics,
        'location': lostReport.location,
        'date': lostReport.date,
        'time': lostReport.time,
        'description': lostReport.description,
        'imageUrl': lostReport.imageUrl,
      },
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static double _spatioTemporalSimilarity({
    required String lostLoc,
    required String lostDate,
    required String lostTime,
    required String foundLoc,
    required String foundDate,
    required String foundTime,
  }) {
    final double locScore = _textSimilarity(lostLoc, foundLoc);
    final double dateScore =
    lostDate.trim().toLowerCase() == foundDate.trim().toLowerCase()
        ? 100.0
        : _textSimilarity(lostDate, foundDate);
    final double timeScore =
    lostTime.trim().toLowerCase() == foundTime.trim().toLowerCase()
        ? 100.0
        : _textSimilarity(lostTime, foundTime);
    return (locScore * 0.50) + (dateScore * 0.30) + (timeScore * 0.20);
  }

  static double _textSimilarity(String a, String b) {
    final Set<String> tokensA = _tokenize(a);
    final Set<String> tokensB = _tokenize(b);
    if (tokensA.isEmpty || tokensB.isEmpty) {
      return 0.0;
    }
    final int intersection = tokensA.intersection(tokensB).length;
    final int union = tokensA.union(tokensB).length;
    if (union == 0) return 0.0;
    return (intersection / union) * 100.0;
  }

  static Set<String> _tokenize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((String w) => w.length > 1)
        .toSet();
  }
}