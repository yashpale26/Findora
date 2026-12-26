import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../queries/models/item_report_model.dart';
import '../../theme/app_colors.dart';
import '../reports/report_lost_item_screen.dart';

class FoundItemDetailScreen extends StatelessWidget {
  final ItemReportModel report;

  const FoundItemDetailScreen({
    super.key,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;
    final bool isOwner = currentUid != null && currentUid == report.userId;
    // Other users see blurred image and blurred sensitive details until matching
    final bool shouldBlurDetails = !isOwner;

    final String charsDisplay = report.characteristics.isEmpty
        ? 'No characteristics recorded'
        : report.characteristics.join(' • ');

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Found Item: ${report.itemName}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.lightBackgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Name of the found item (always visible)
                Text(
                  report.itemName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 14),

                // Image of the found item (blurred for non-owners)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        _ReportImage(imageUrl: report.imageUrl),
                        if (shouldBlurDetails)
                          BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: Container(
                              color: AppColors.black.withValues(alpha: 0.18),
                              alignment: Alignment.center,
                              child: const Text(
                                'Blurred for Privacy',
                                style: TextStyle(
                                  color: AppColors.ivory,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Characteristics, Location, Date, Time, Description (blurred for non-owners)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: <Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Characteristics',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              charsDisplay,
                              style: const TextStyle(
                                fontSize: 14.5,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Location',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              report.location,
                              style: const TextStyle(
                                fontSize: 14.5,
                                color: AppColors.black,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'Date',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      Text(
                                        report.date,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          color: AppColors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: <Widget>[
                                      const Text(
                                        'Time',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                      Text(
                                        report.time,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          color: AppColors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Description',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            Text(
                              report.description,
                              style: const TextStyle(
                                fontSize: 14.5,
                                color: AppColors.black,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (shouldBlurDetails)
                        Positioned.fill(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: Container(
                              color: AppColors.surfaceLight
                                  .withValues(alpha: 0.45),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(16),
                              child: const Text(
                                'Characteristics, location, date, time, and description are blurred until you submit a lost item match.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.black,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Button to match -> navigates to ReportLostItemScreen
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReportLostItemScreen(
                            initialItemName: report.itemName,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.coral,
                      foregroundColor: AppColors.ivory,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.compare_arrows_rounded),
                    label: const Text(
                      'Match Belongings',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportImage extends StatelessWidget {
  final String? imageUrl;

  const _ReportImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final String url = (imageUrl ?? '').trim();
    if (url.isEmpty) {
      return Container(
        color: AppColors.cyanLight,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          size: 40,
          color: AppColors.cyanDark,
        ),
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: AppColors.cyanLight,
        alignment: Alignment.center,
        child: const Icon(
          Icons.broken_image_outlined,
          size: 40,
          color: AppColors.coralDark,
        ),
      ),
    );
  }
}