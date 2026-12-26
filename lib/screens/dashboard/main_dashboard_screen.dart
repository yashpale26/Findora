import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

import '../../theme/app_colors.dart';

import '../auth/login_screen.dart';

import '../reports/report_section_screen.dart';

import '../home/home_screen.dart';

import '../explore/explore_screen.dart';

import '../profile/profile_screen.dart';

class MainDashboardScreen extends StatefulWidget {
  const MainDashboardScreen({super.key});

  @override
  State<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<MainDashboardScreen> {
  int _selectedIndex = 0;

  bool _isLoggingOut = false;

  static const List<String> _titles = ['Home', 'Explore', 'Reports', 'Profile'];

  static const List<IconData> _icons = [
    Icons.home_rounded,

    Icons.explore_rounded,

    Icons.assignment_rounded,

    Icons.person_rounded,
  ];

  Future<void> _handleTemporaryLogout() async {
    setState(() => _isLoggingOut = true);

    await AuthService.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),

      (_) => false,
    );
  }

  Widget _buildTabContent(int index) {
    if (index == 0) {
      return const HomeScreen();
    }

    if (index == 1) {
      return const ExploreScreen();
    }

    if (index == 2) {
      return const ReportSectionScreen();
    }

    if (index == 3) {
      return const ProfileScreen();
    }

    final isProfile = index == 3;

    return Container(
      width: double.infinity,

      height: double.infinity,

      decoration: const BoxDecoration(
        gradient: AppColors.lightBackgroundGradient,
      ),

      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Text(
              _titles[index],

              style: const TextStyle(
                fontSize: 28,

                fontWeight: FontWeight.w800,

                color: AppColors.black,
              ),
            ),

            if (isProfile) ...[
              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _isLoggingOut ? null : _handleTemporaryLogout,

                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coralDark,

                  foregroundColor: AppColors.ivory,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,

                    vertical: 12,
                  ),

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),

                icon: _isLoggingOut
                    ? const SizedBox(
                        width: 18,

                        height: 18,

                        child: CircularProgressIndicator(
                          strokeWidth: 2,

                          color: AppColors.ivory,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),

                label: const Text(
                  'Logout',

                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,

        elevation: 0,

        backgroundColor: Colors.transparent,

        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.logoGradient),
        ),

        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),

          child: Text(
            _titles[_selectedIndex],

            key: ValueKey<String>(_titles[_selectedIndex]),

            style: const TextStyle(
              color: AppColors.ivory,

              fontWeight: FontWeight.w700,

              fontSize: 20,
            ),
          ),
        ),
      ),

      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),

        switchInCurve: Curves.easeOutCubic,

        switchOutCurve: Curves.easeInCubic,

        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,

            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.03, 0),

                end: Offset.zero,
              ).animate(animation),

              child: child,
            ),
          );
        },

        child: KeyedSubtree(
          key: ValueKey<int>(_selectedIndex),

          child: _buildTabContent(_selectedIndex),
        ),
      ),

      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.logoGradient,

          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),

              blurRadius: 12,

              offset: Offset(0, -3),
            ),
          ],
        ),

        child: SafeArea(
          top: false,

          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),

            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,

              children: List.generate(_titles.length, (index) {
                final selected = _selectedIndex == index;

                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),

                  behavior: HitTestBehavior.opaque,

                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),

                    curve: Curves.easeOutCubic,

                    padding: EdgeInsets.symmetric(
                      horizontal: selected ? 16 : 12,

                      vertical: 8,
                    ),

                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.ivory.withValues(alpha: 0.16)
                          : Colors.transparent,

                      borderRadius: BorderRadius.circular(14),

                      border: Border.all(
                        color: selected
                            ? AppColors.cyanSoft.withValues(alpha: 0.6)
                            : Colors.transparent,
                      ),
                    ),

                    child: Row(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        AnimatedScale(
                          scale: selected ? 1.12 : 1.0,

                          duration: const Duration(milliseconds: 220),

                          child: Icon(
                            _icons[index],

                            size: 22,

                            color: selected
                                ? AppColors.cyanSoft
                                : AppColors.ivory.withValues(alpha: 0.72),
                          ),
                        ),

                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),

                          curve: Curves.easeOutCubic,

                          child: selected
                              ? Padding(
                                  padding: const EdgeInsets.only(left: 8),

                                  child: Text(
                                    _titles[index],

                                    style: const TextStyle(
                                      color: AppColors.ivory,

                                      fontWeight: FontWeight.w700,

                                      fontSize: 13.5,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
