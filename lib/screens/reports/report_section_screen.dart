import 'package:Findora/screens/reports/report_found_item_screen.dart';
import 'package:Findora/screens/reports/report_lost_item_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../queries/models/item_report_model.dart';
import '../../services/report_service.dart';
import '../../theme/app_colors.dart';

class ReportSectionScreen extends StatefulWidget {
  const ReportSectionScreen({super.key});

  @override
  State<ReportSectionScreen> createState() => _ReportSectionScreenState();
}

class _ReportSectionScreenState extends State<ReportSectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onSelectReportType(ReportType type) {
    if (type == ReportType.found) {
      Navigator.of(context).push(
        MaterialPageRoute<bool>(
          builder: (_) => const ReportFoundItemScreen(),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ReportLostItemScreen(initialItemName: '',),
      ),
    );

    // ScaffoldMessenger.of(context).hideCurrentSnackBar();
    // ScaffoldMessenger.of(context).showSnackBar(
    //   const SnackBar(
    //     content: Text('Report Lost Item selected — ready for next stage.'),
    //     backgroundColor: AppColors.cyanDarkest,
    //     behavior: SnackBarBehavior.floating,
    //   ),
    // );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.lightBackgroundGradient,
      ),
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
                stream: ReportService.watchCurrentUserProfile(),
            builder: (
                BuildContext context,
                AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>?>
                snapshot,
            ) {
          if (snapshot.hasError) {
          return const _StatusBanner(
          icon: Icons.error_outline,
          color: AppColors.coralDarkest,
          text: 'Unable to load user profile from Firestore.',
          );
          }

          final Map<String, dynamic>? userData = snapshot.data?.data();
          final String fullName =
          (userData?['fullName'] ?? '').toString().trim();
          final String greeting = fullName.isNotEmpty
          ? 'Hello, $fullName'
              : 'Report Center';

          return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
          color: AppColors.surfaceLight.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
          Text(
          greeting,
          style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.black,
          ),
          ),
          const SizedBox(height: 6),
          const Text(
          'Select whether you found an item or lost an item. Each report allows only one image and uses real-time Firebase data.',
          style: TextStyle(
          fontSize: 13.5,
          height: 1.45,
          color: AppColors.textMuted,
          ),
          ),
          ],
          ),
          );
          },
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: StreamBuilder<List<ItemReportModel>>(
                  stream: ReportService.watchUserReports(ReportType.found),
                  builder: (
                      BuildContext context,
                      AsyncSnapshot<List<ItemReportModel>> snapshot,
                      ) {
                    final String countLabel = snapshot.hasError
                        ? '—'
                        : (snapshot.data?.length.toString() ?? '0');
                    return _LiveCountTile(
                      label: 'My Found Reports',
                      count: countLabel,
                      accentColor: AppColors.cyanDark,
                      bgColor: AppColors.cyanLight,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StreamBuilder<List<ItemReportModel>>(
                  stream: ReportService.watchUserReports(ReportType.lost),
                  builder: (
                      BuildContext context,
                      AsyncSnapshot<List<ItemReportModel>> snapshot,
                      ) {
                    final String countLabel = snapshot.hasError
                        ? '—'
                        : (snapshot.data?.length.toString() ?? '0');
                    return _LiveCountTile(
                      label: 'My Lost Reports',
                      count: countLabel,
                      accentColor: AppColors.coralDark,
                      bgColor: AppColors.coralLight,
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _ReportActionCard(
            title: 'Report Found Item',
            subtitle:
            'Upload one photo, analyze item characteristics with ML, and submit a found item report.',
            icon: Icons.add_photo_alternate_outlined,
            iconColor: AppColors.cyanDark,
            badgeBg: AppColors.cyanLight,
            buttonColor: AppColors.cyanDark,
            onTap: () => _onSelectReportType(ReportType.found),
          ),
          const SizedBox(height: 16),
          _ReportActionCard(
            title: 'Report Lost Item',
            subtitle:
            'Enter lost item details and an optional single photo to check for matching found reports.',
            icon: Icons.search_rounded,
            iconColor: AppColors.coralDark,
            badgeBg: AppColors.coralLight,
            buttonColor: AppColors.coral,
            onTap: () => _onSelectReportType(ReportType.lost),
          ),
          ],
        ),
      ),
    ),
    ),
    );
  }
}

class _LiveCountTile extends StatelessWidget {
  final String label;
  final String count;
  final Color accentColor;
  final Color bgColor;

  const _LiveCountTile({
    required this.label,
    required this.count,
    required this.accentColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color badgeBg;
  final Color buttonColor;
  final VoidCallback onTap;

  const _ReportActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.badgeBg,
    required this.buttonColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceLight.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderLight, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: iconColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.black,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: iconColor,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: AppColors.ivory,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}