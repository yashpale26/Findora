import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../queries/models/item_report_model.dart';
import '../../theme/app_colors.dart';
import 'found_item_detail_screen.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.lightBackgroundGradient,
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('found_reports')
          .where('status', isEqualTo: 'active')
          .snapshots(),
      builder: (
          BuildContext context,
          AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
      ) {
    if (snapshot.hasError) {
    return const Center(
    child: Text(
    'Unable to load found items.',
    style: TextStyle(color: AppColors.coralDarkest),
    ),
    );
    }

    if (!snapshot.hasData) {
    return const Center(
    child: CircularProgressIndicator(),
    );
    }

    final List<ItemReportModel> items = snapshot.data!.docs
        .map(
    (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
    ItemReportModel.fromFirestore(doc, ReportType.found),
    )
        .toList()
    ..sort((ItemReportModel a, ItemReportModel b) {
    final DateTime da =
    a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    final DateTime db =
    b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return db.compareTo(da);
    });

    if (items.isEmpty) {
    return const Center(
    child: Text(
    'No found item reports available yet.',
    style: TextStyle(
    fontSize: 15,
    color: AppColors.textMuted,
    fontWeight: FontWeight.w600,
    ),
    ),
    );
    }

    return ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: 14),
    itemBuilder: (BuildContext context, int index) {
    final ItemReportModel item = items[index];
    final bool isFinder =
    currentUid != null && currentUid == item.userId;
    final bool blurImage = !isFinder;

    return Card(
    elevation: 2,
    shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: const BorderSide(color: AppColors.borderLight),
    ),
    color: AppColors.surfaceLight,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
    onTap: () {
    Navigator.of(context).push(
    MaterialPageRoute<void>(
    builder: (_) => FoundItemDetailScreen(report: item),
    ),
    );
    },
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
    SizedBox(
    height: 170,
    child: Stack(
    fit: StackFit.expand,
    children: <Widget>[
    (item.imageUrl ?? '').trim().isNotEmpty
    ? Image.network(
    item.imageUrl!.trim(),
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => Container(
    color: AppColors.cyanLight,
    alignment: Alignment.center,
    child: const Icon(
    Icons.broken_image_outlined,
    size: 36,
    color: AppColors.coralDark,
    ),
    ),
    )
        : Container(
    color: AppColors.cyanLight,
    alignment: Alignment.center,
    child: const Icon(
    Icons.inventory_2_outlined,
    size: 36,
    color: AppColors.cyanDark,
    ),
    ),
    if (blurImage)
    BackdropFilter(
    filter:
    ImageFilter.blur(sigmaX: 12, sigmaY: 12),
    child: Container(
    color: Colors.transparent,
    ),
    ),
    ],
    ),
    ),
    Padding(
    padding: const EdgeInsets.all(14),
    child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: <Widget>[
    Expanded(
    child: Text(
    item.itemName,
    style: const TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w800,
    color: AppColors.black,
    ),
    ),
    ),
    const Icon(
    Icons.chevron_right_rounded,
    color: AppColors.cyanDark,
    ),
    ],
    ),
    ),
    ],
    ),
    ),
    );
    },
    );
    },
    ),
    );
  }
}