import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/match_report_pdf_service.dart';
import '../../theme/app_colors.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _handleShareHistoryPdf(
      BuildContext context,
      Map<String, dynamic> data,
      ) async {
    final PdfShareOutcome outcome =
    await MatchReportPdfService.shareFromHistoryDoc(data);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(outcome.message),
        backgroundColor:
        outcome.success ? AppColors.cyanDarkest : AppColors.coralDarkest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;

    return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.lightBackgroundGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
          // Overall Summary Banner
          Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Findora Overview',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.black,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Browse blurred found items in Explore, submit reports in Report Center, and review or share your saved match history reports as PDFs anytime.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          'Match History',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.black,
          ),
        ),
        const SizedBox(height: 10),

        if (uid == null)
    const Text(
      'Sign in to view your match history.',
      style: TextStyle(color: AppColors.textMuted),
    )
    else
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('match_reports')
        .where('userId', isEqualTo: uid)
        .snapshots(),
    builder: (
    BuildContext context,
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    ) {
    if (snapshot.hasError) {
    return const Text(
    'Could not load match history.',
    style: TextStyle(color: AppColors.coralDarkest),
    );
    }
    if (!snapshot.hasData) {
    return const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Center(child: CircularProgressIndicator()),
    );
    }

    final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
    snapshot.data!.docs.toList()
    ..sort((a, b) {
    final Timestamp? ta = a.data()['createdAt'] as Timestamp?;
    final Timestamp? tb = b.data()['createdAt'] as Timestamp?;
    final DateTime da = ta?.toDate() ??
    DateTime.fromMillisecondsSinceEpoch(0);
    final DateTime db = tb?.toDate() ??
    DateTime.fromMillisecondsSinceEpoch(0);
    return db.compareTo(da);
    });

    if (docs.isEmpty) {
    return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
    color: AppColors.surfaceLight,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppColors.borderLight),
    ),
    child: const Text(
    'No match reports saved yet. Run a search in Report Lost Item to generate match history.',
    style: TextStyle(color: AppColors.textMuted),
    ),
    );
    }

    return ListView.separated(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: docs.length,
    separatorBuilder: (_, _) => const SizedBox(height: 12),
    itemBuilder: (BuildContext context, int index) {
    final Map<String, dynamic> data = docs[index].data();
    final String reportId =
    (data['reportId'] ?? docs[index].id).toString();
    final double confidence = double.tryParse(
    (data['overallConfidence'] ?? 0).toString(),
    ) ??
    0.0;
    final Map<String, dynamic> foundSnap =
    (data['foundSnapshot'] as Map<String, dynamic>?) ??
    <String, dynamic>{};
    final String foundName =
    (foundSnap['itemName'] ?? 'Matched Item').toString();

    return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
    color: AppColors.surfaceLight,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.borderLight),
    ),
    child: Row(
    children: <Widget>[
    Expanded(
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
    Text(
    '$foundName ($reportId)',
    style: const TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w800,
    color: AppColors.black,
    ),
    ),
    const SizedBox(height: 4),
    Text(
    'Confidence: ${confidence.toStringAsFixed(1)}%',
    style: const TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w700,
    color: AppColors.cyanDark,
    ),
    ),
    ],
    ),
    ),
    ElevatedButton.icon(
    onPressed: () =>
    _handleShareHistoryPdf(context, data),
    style: ElevatedButton.styleFrom(
    backgroundColor: AppColors.cyanDark,
    foregroundColor: AppColors.ivory,
    shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    ),
    ),
    icon: const Icon(
    Icons.picture_as_pdf_rounded,
    size: 18,
    ),
    label: const Text(
    'PDF',
    style: TextStyle(fontWeight: FontWeight.w700),
    ),
    ),
    ],
    ),
    );
    },
    );
    },
    ),
    ],
    ),
    ),
    );
  }
}