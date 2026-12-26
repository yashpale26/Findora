import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../queries/models/item_report_model.dart';
import 'lost_report_service.dart';

class PdfShareOutcome {
  final bool success;
  final String message;

  const PdfShareOutcome({
    required this.success,
    required this.message,
  });
}

class MatchReportPdfService {
  MatchReportPdfService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Minimum overall confidence required to generate a match PDF (anti-scam guard).
  static const double minReportConfidence = 60.0;

  /// Threshold above which the finder's contact details are included in the PDF.
  static const double highMatchContactThreshold = 75.0;

  static Future<PdfShareOutcome> shareFromComparison({
    required ItemMatchComparison match,
    required String lostItemName,
    required List<String> lostCharacteristics,
    required String lostLocation,
    required String lostDate,
    required String lostTime,
    required String lostDescription,
  }) async {
    if (match.overallConfidence < minReportConfidence) {
      return const PdfShareOutcome(
        success: false,
        message: 'Item is not matched. PDF report is blocked to avoid scam.',
      );
    }

    Map<String, dynamic>? finderProfile;
    if (match.overallConfidence >= highMatchContactThreshold &&
        match.foundReport.userId.trim().isNotEmpty) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> snap = await _firestore
        .collection('users')
        .doc(match.foundReport.userId.trim())
        .get();
    finderProfile = snap.data();
    } catch (_) {
    finderProfile = null;
    }
    }

    return _buildAndSharePdf(
    reportId: match.reportId,
    generatedAt: DateTime.now().toString().split('.').first,
    overallConfidence: match.overallConfidence,
    nameSimilarity: match.nameSimilarity,
    characteristicsSimilarity: match.characteristicsSimilarity,
    spatioTemporalSimilarity: match.spatioTemporalSimilarity,
    descriptionSimilarity: match.descriptionSimilarity,
    imageSimilarity: match.imageSimilarity,
    foundItemName: match.foundReport.itemName,
    foundCharacteristics: match.foundReport.characteristics,
    foundLocation: match.foundReport.location,
    foundDate: match.foundReport.date,
    foundTime: match.foundReport.time,
    foundDescription: match.foundReport.description,
    lostItemName: lostItemName,
    lostCharacteristics: lostCharacteristics,
    lostLocation: lostLocation,
    lostDate: lostDate,
    lostTime: lostTime,
    lostDescription: lostDescription,
    finderProfile: finderProfile,
    );
  }

  static Future<PdfShareOutcome> shareFromHistoryDoc(
      Map<String, dynamic> docData,
      ) async {
    final double overall =
        double.tryParse((docData['overallConfidence'] ?? 0).toString()) ?? 0.0;

    if (overall < minReportConfidence) {
      return const PdfShareOutcome(
        success: false,
        message: 'Item is not matched. PDF report is blocked to avoid scam.',
      );
    }

    final Map<String, dynamic> scores =
        (docData['scores'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Map<String, dynamic> foundSnap =
        (docData['foundSnapshot'] as Map<String, dynamic>?) ??
            <String, dynamic>{};
    final Map<String, dynamic> lostSnap =
        (docData['lostSnapshot'] as Map<String, dynamic>?) ??
            <String, dynamic>{};

    final String foundUserId =
    (docData['foundReportUserId'] ?? '').toString().trim();
    Map<String, dynamic>? finderProfile;
    if (overall >= highMatchContactThreshold && foundUserId.isNotEmpty) {
      try {
        final DocumentSnapshot<Map<String, dynamic>> snap =
    await _firestore.collection('users').doc(foundUserId).get();
    finderProfile = snap.data();
    } catch (_) {
    finderProfile = null;
    }
    }

    List<String> parseList(dynamic raw) {
    if (raw is List) {
    return raw
        .map((dynamic e) => e.toString().trim())
        .where((String s) => s.isNotEmpty)
        .toList();
    }
    return const <String>[];
    }

    double parseScore(String key) {
    return double.tryParse((scores[key] ?? 0).toString()) ?? 0.0;
    }

    final double? imgScore = scores['imageSimilarity'] == null
    ? null
        : double.tryParse(scores['imageSimilarity'].toString());

    return _buildAndSharePdf(
    reportId: (docData['reportId'] ?? 'FND-MATCH').toString(),
    generatedAt: DateTime.now().toString().split('.').first,
    overallConfidence: overall,
    nameSimilarity: parseScore('nameSimilarity'),
    characteristicsSimilarity: parseScore('characteristicsSimilarity'),
    spatioTemporalSimilarity: parseScore('spatioTemporalSimilarity'),
    descriptionSimilarity: parseScore('descriptionSimilarity'),
    imageSimilarity: imgScore,
    foundItemName: (foundSnap['itemName'] ?? '').toString(),
    foundCharacteristics: parseList(foundSnap['characteristics']),
    foundLocation: (foundSnap['location'] ?? '').toString(),
    foundDate: (foundSnap['date'] ?? '').toString(),
    foundTime: (foundSnap['time'] ?? '').toString(),
    foundDescription: (foundSnap['description'] ?? '').toString(),
    lostItemName: (lostSnap['itemName'] ?? '').toString(),
    lostCharacteristics: parseList(lostSnap['characteristics']),
    lostLocation: (lostSnap['location'] ?? '').toString(),
    lostDate: (lostSnap['date'] ?? '').toString(),
    lostTime: (lostSnap['time'] ?? '').toString(),
    lostDescription: (lostSnap['description'] ?? '').toString(),
    finderProfile: finderProfile,
    );
    }

  static Future<PdfShareOutcome> _buildAndSharePdf({
    required String reportId,
    required String generatedAt,
    required double overallConfidence,
    required double nameSimilarity,
    required double characteristicsSimilarity,
    required double spatioTemporalSimilarity,
    required double descriptionSimilarity,
    required double? imageSimilarity,
    required String foundItemName,
    required List<String> foundCharacteristics,
    required String foundLocation,
    required String foundDate,
    required String foundTime,
    required String foundDescription,
    required String lostItemName,
    required List<String> lostCharacteristics,
    required String lostLocation,
    required String lostDate,
    required String lostTime,
    required String lostDescription,
    required Map<String, dynamic>? finderProfile,
  }) async {
    try {
      final String foundCharsText = foundCharacteristics.isEmpty
          ? 'None recorded'
          : foundCharacteristics.join('; ');
      final String lostCharsText = lostCharacteristics.isEmpty
          ? 'None provided'
          : lostCharacteristics.join('; ');

      final bool includeContact =
          overallConfidence >= highMatchContactThreshold && finderProfile != null;

      final String finderName = (finderProfile?['fullName'] ??
          finderProfile?['name'] ??
          'Not listed')
          .toString()
          .trim();
      final String finderEmail =
      (finderProfile?['email'] ?? 'Not listed').toString().trim();
      final String finderPhone = (finderProfile?['phone'] ??
          finderProfile?['contactNumber'] ??
          finderProfile?['mobile'] ??
          'Not listed')
          .toString()
          .trim();

      final pw.Document pdfDoc = pw.Document();
      pdfDoc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.copyWith(
            marginLeft: 24,
            marginRight: 24,
            marginTop: 28,
            marginBottom: 28,
          ),
          build: (pw.Context ctx) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(
                  'FINDORA - Item Match & Verification Report',
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Report ID: $reportId | Generated On: $generatedAt',
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Overall Confidence Score: ${overallConfidence.toStringAsFixed(1)}%',
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 14),
                pw.TableHelper.fromTextArray(
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  columnWidths: const <int, pw.TableColumnWidth>{
                    0: pw.FixedColumnWidth(76),
                    1: pw.FlexColumnWidth(1.45),
                    2: pw.FlexColumnWidth(1.30),
                    3: pw.FixedColumnWidth(54),
                  },
                  headers: const <String>[
                    'Field',
                    'Found Report',
                    'Lost Report',
                    'Score',
                  ],
                  headerStyle: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  data: <List<String>>[
                    <String>[
                      'Item Name',
                      foundItemName,
                      lostItemName,
                      '${nameSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Characteristics',
                      foundCharsText,
                      lostCharsText,
                      '${characteristicsSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Location / Date / Time',
                      '$foundLocation | $foundDate | $foundTime',
                      '$lostLocation | $lostDate | $lostTime',
                      '${spatioTemporalSimilarity.toStringAsFixed(1)}%',
                    ],
                    <String>[
                      'Description',
                      foundDescription,
                      lostDescription,
                      '${descriptionSimilarity.toStringAsFixed(1)}%',
                    ],
                    if (imageSimilarity != null)
                      <String>[
                        'Image Similarity',
                        'Uploaded Image',
                        'Uploaded Image',
                        '${imageSimilarity.toStringAsFixed(1)}%',
                      ],
                  ],
                ),
                pw.SizedBox(height: 16),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.8),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  child: includeContact
                      ? pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      pw.Text(
                        'High-Confidence Match - Finder Contact Details',
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Finder Name: $finderName',
                        style: const pw.TextStyle(fontSize: 9.5),
                      ),
                      pw.Text(
                        'Email: $finderEmail',
                        style: const pw.TextStyle(fontSize: 9.5),
                      ),
                      pw.Text(
                        'Contact No.: $finderPhone',
                        style: const pw.TextStyle(fontSize: 9.5),
                      ),
                    ],
                  )
                      : pw.Text(
                    'Moderate Match ($overallConfidence%): Finder contact details are withheld until confidence reaches ${highMatchContactThreshold.toStringAsFixed(0)}%+ to prevent false claims.',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            );
          },
        ),
      );

      final bytes = await pdfDoc.save();
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${reportId}_Findora_Match_Report.pdf',
      );
      return const PdfShareOutcome(
        success: true,
        message: 'PDF match report ready to share.',
      );
    } catch (_) {
      return const PdfShareOutcome(
        success: false,
        message: 'Failed to generate or share PDF report.',
      );
    }
  }
}