import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class WelcomeEmailOutcome {
  final bool sent;
  final String? errorMessage;

  const WelcomeEmailOutcome({
    required this.sent,
    this.errorMessage,
  });
}

class AuthResult {
  final bool success;
  final String message;
  final User? user;
  final bool verificationEmailSent;
  final bool isEmailVerified;
  final bool welcomeEmailSent;
  final String? welcomeEmailError;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
    this.verificationEmailSent = false,
    this.isEmailVerified = false,
    this.welcomeEmailSent = false,
    this.welcomeEmailError,
  });
}

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static User? get currentUser => _auth.currentUser;

  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Step 1 of Registration Flow:
  /// Creates/signs into the Firebase Auth user with [email] and [password] so
  /// Firebase can send the verification email. Does NOT complete registration,
  /// create the Firestore user profile, or send the welcome email yet.
  static Future<AuthResult> sendVerificationLinkForRegistration({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    try {
      User? user = _auth.currentUser;

      if (user == null || (user.email ?? '').toLowerCase() != cleanEmail) {
        try {
          final cred = await _auth.createUserWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'email-already-in-use') {
            // Account was already initiated; sign in with provided password to
            // check verification status or resend the verification link.
            final signInCred = await _auth.signInWithEmailAndPassword(
              email: cleanEmail,
              password: password,
            );
            user = signInCred.user;
          } else {
            return AuthResult(
              success: false,
              message: _mapAuthError(e.code, fallback: e.message),
            );
          }
        }
      }

      if (user == null) {
        return AuthResult(
          success: false,
          message: 'Unable to prepare verification for $cleanEmail.',
        );
      }

      await user.reload();
      user = _auth.currentUser;

      if (user != null && user.emailVerified) {
        return AuthResult(
          success: true,
          user: user,
          isEmailVerified: true,
          message:
          '$cleanEmail is already verified. You can now tap Register to complete your account.',
        );
      }

      await user?.sendEmailVerification();
      return AuthResult(
        success: true,
        user: user,
        verificationEmailSent: true,
        isEmailVerified: false,
        message:
        'Verification link sent to $cleanEmail. Please verify your email from your inbox, then tap Register.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, fallback: e.message),
      );
    } catch (e) {
      debugPrint('sendVerificationLinkForRegistration error: $e');
      return const AuthResult(
        success: false,
        message: 'Failed to send verification link. Check your network.',
      );
    }
  }

  /// Step 2 of Registration Flow:
  /// Ensures the user's email is verified in Firebase Auth BEFORE completing
  /// registration, saving the Firestore profile, and sending the welcome email.
  /// Signs out afterwards so the user logs in on the Login screen.
  static Future<AuthResult> completeRegistrationAfterVerification({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    Future<WelcomeEmailOutcome> Function({
    required String recipientEmail,
    required String recipientName,
    })? onSendWelcomeEmail,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = phoneNumber.trim();

    try {
      User? user = _auth.currentUser;

      if (user == null || (user.email ?? '').toLowerCase() != cleanEmail) {
        try {
          final cred = await _auth.signInWithEmailAndPassword(
            email: cleanEmail,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
            return const AuthResult(
              success: false,
              isEmailVerified: false,
              message:
              'Please click Verify first to send the verification link and verify your email before registering.',
            );
          }
          return AuthResult(
            success: false,
            message: _mapAuthError(e.code, fallback: e.message),
          );
        }
      }

      if (user == null) {
        return const AuthResult(
          success: false,
          isEmailVerified: false,
          message:
          'Please verify your email first before completing registration.',
        );
      }

      await user.reload();
      user = _auth.currentUser;

      if (user == null || !user.emailVerified) {
        return const AuthResult(
          success: false,
          isEmailVerified: false,
          message:
          'Email is not verified yet. Open the verification link in your email, then tap Register again.',
        );
      }

      try {
        await user.updateDisplayName(cleanName);
      } catch (e) {
        debugPrint('Warning: failed to update displayName: $e');
      }

      try {
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'fullName': cleanName,
          'email': cleanEmail,
          'phoneNumber': cleanPhone,
          'role': 'user',
          'emailVerified': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } on FirebaseException catch (e) {
        debugPrint('Firestore user profile write error: ${e.code} - ${e.message}');
      }

      bool welcomeSent = false;
      String? welcomeError;
      if (onSendWelcomeEmail != null) {
        try {
          final outcome = await onSendWelcomeEmail(
            recipientEmail: cleanEmail,
            recipientName: cleanName,
          );
          welcomeSent = outcome.sent;
          welcomeError = outcome.errorMessage;
        } catch (e) {
          debugPrint('Welcome email error: $e');
          welcomeError = 'Failed to send welcome email.';
        }
      }

      // Sign out so the user logs in explicitly on the Login screen
      await _auth.signOut();

      final welcomeNote = welcomeSent
          ? 'Welcome email sent to $cleanEmail.'
          : (welcomeError ?? 'Welcome email was not sent.');

      return AuthResult(
        success: true,
        isEmailVerified: true,
        welcomeEmailSent: welcomeSent,
        welcomeEmailError: welcomeError,
        message:
        'Account registered successfully! $welcomeNote Please log in with your email and password.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, fallback: e.message),
      );
    } catch (e) {
      debugPrint('completeRegistrationAfterVerification error: $e');
      return const AuthResult(
        success: false,
        message: 'Unexpected error while completing registration.',
      );
    }
  }

  static Future<AuthResult> loginUser({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        try {
          await user.reload();
          final refreshedUser = _auth.currentUser;
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'email': cleanEmail,
            'emailVerified': refreshedUser?.emailVerified ?? user.emailVerified,
            'lastLoginAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } on FirebaseException catch (e) {
          debugPrint('Firestore login sync warning: ${e.code} - ${e.message}');
        }
      }

      return AuthResult(
        success: true,
        user: user,
        isEmailVerified: user?.emailVerified ?? false,
        message: 'Welcome back to Findora!',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, fallback: e.message),
      );
    } catch (e) {
      debugPrint('Login error: $e');
      return const AuthResult(
        success: false,
        message: 'Network or unexpected error occurred during login.',
      );
    }
  }

  static Future<AuthResult> sendPasswordResetEmail({
    required String email,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
      return AuthResult(
        success: true,
        message: 'Password reset link sent to $cleanEmail.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        message: _mapAuthError(e.code, fallback: e.message),
      );
    } catch (e) {
      debugPrint('Password reset error: $e');
      return const AuthResult(
        success: false,
        message: 'Failed to send password reset email. Check your connection.',
      );
    }
  }

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  static String _mapAuthError(String code, {String? fallback}) {
    switch (code) {
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return fallback ?? 'Authentication error ($code). Please try again.';
    }
  }
}