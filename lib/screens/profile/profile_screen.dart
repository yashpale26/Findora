import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoggingOut = false;

  Future<void> _handleLogout() async {
    setState(() => _isLoggingOut = true);
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
          (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.lightBackgroundGradient,
      ),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: user == null
          ? const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty()
          : FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (
          BuildContext context,
          AsyncSnapshot<DocumentSnapshot<Map<String, dynamic>>> snapshot,
      ) {
    final Map<String, dynamic> data =
    snapshot.data?.data() ?? <String, dynamic>{};

    final String name = (data['fullName'] ??
    data['name'] ??
    user?.displayName ??
    'Not available')
        .toString()
        .trim();
    final String email =
    (data['email'] ?? user?.email ?? 'Not available').toString().trim();
    final String contactNo = (data['phone'] ??
    data['contactNo'] ??
    data['contactNumber'] ??
    data['mobile'] ??
    'Not available')
        .toString()
        .trim();

    return Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
    Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
    color: AppColors.surfaceLight,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.borderLight),
    ),
    child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
    const Text(
    'Name',
    style: TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    ),
    ),
    const SizedBox(height: 2),
    Text(
    name.isEmpty ? 'Not available' : name,
    style: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.black,
    ),
    ),
    const SizedBox(height: 14),
    const Text(
    'Email',
    style: TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    ),
    ),
    const SizedBox(height: 2),
    Text(
    email.isEmpty ? 'Not available' : email,
    style: const TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    color: AppColors.black,
    ),
    ),
    const SizedBox(height: 14),
    const Text(
    'Contact No.',
    style: TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    color: AppColors.textMuted,
    ),
    ),
    const SizedBox(height: 2),
    Text(
    contactNo.isEmpty ? 'Not available' : contactNo,
    style: const TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    color: AppColors.black,
    ),
    ),
    ],
    ),
    ),
    const SizedBox(height: 24),
    SizedBox(
    height: 50,
    child: ElevatedButton.icon(
    onPressed: _isLoggingOut ? null : _handleLogout,
    style: ElevatedButton.styleFrom(
    backgroundColor: AppColors.coralDark,
    foregroundColor: AppColors.ivory,
    shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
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
    style: TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    ),
    ),
    ),
    ),
    ],
    ),
    );
    },
    ),
    );
  }
}