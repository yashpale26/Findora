import 'package:flutter/foundation.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'auth_service.dart';

class WelcomeEmailService {
  WelcomeEmailService._();

  static const String _smtpHost = String.fromEnvironment(
    'SMTP_HOST',
    defaultValue: 'smtp.gmail.com',
  );
  static const int _smtpPort = int.fromEnvironment(
    'SMTP_PORT',
    defaultValue: 587,
  );
  static const String _senderEmail = String.fromEnvironment(
    'SMTP_USERNAME',
    defaultValue: '',
  );
  static const String _senderAppPassword = String.fromEnvironment(
    'SMTP_APP_PASSWORD',
    defaultValue: '',
  );

  static Future<WelcomeEmailOutcome> sendWelcomeEmail({
    required String recipientEmail,
    required String recipientName,
  }) async {
    final cleanAppPassword = _senderAppPassword.replaceAll(' ', '').trim();

    if (_senderEmail.trim().isEmpty || cleanAppPassword.isEmpty) {
      const msg =
          'SMTP credentials missing (pass --dart-define-from-file=env.json or --dart-define=SMTP_USERNAME=... and SMTP_APP_PASSWORD=...).';
      debugPrint('WelcomeEmailService: $msg');
      return const WelcomeEmailOutcome(sent: false, errorMessage: msg);
    }

    try {
      final smtpServer = SmtpServer(
        _smtpHost.trim(),
        port: _smtpPort,
        username: _senderEmail.trim(),
        password: cleanAppPassword,
        ignoreBadCertificate: false,
      );

      final message = Message()
        ..from = Address(_senderEmail.trim(), 'Findora — Developed by Yash Pale')
        ..recipients.add(Address(recipientEmail.trim(), recipientName.trim()))
        ..subject = 'Welcome to Findora — Find What Matters!'
        ..text = '''
Hi $recipientName,

Welcome to Findora!

Findora is an intelligent Lost & Found application designed to help reunite people with their lost belongings faster by combining object recognition, text/attribute matching, and structured ownership verification. Developed by Yash Pale.

Key Features of Findora:
• Quick Lost & Found Reporting with photos, categories, locations, and dates.
• AI & Custom ML Image Analysis to identify item categories and visual similarities.
• Smart Match Suggestions & Explanations to connect matching lost and found reports.
• Safe Ownership Verification & Real-Time Notifications so items are returned securely.

Thank you for joining Findora!

Warm regards,
Yash Pale
Developer, Findora
'''
        ..html = '''
<div style="font-family: Arial, sans-serif; line-height: 1.6; color: #161515; max-width: 600px;">
  <h2 style="color: #C94A4B; margin-bottom: 8px;">Welcome to Findora!</h2>
  <p>Hi <strong>$recipientName</strong>,</p>
  <p>
    Welcome to <strong>Findora</strong> (<em>Find What Matters</em>) — an intelligent Lost &amp; Found
    application developed by <strong>Yash Pale</strong>. Findora helps users report lost or found
    items and discover potential matches through AI and machine learning rather than manually
    sifting through endless lists.
  </p>
  <h3 style="color: #0C8AC4; margin-bottom: 6px;">What You Can Do with Findora:</h3>
  <ul>
    <li><strong>Report Lost &amp; Found Items:</strong> Submit detailed reports with photos, location, date, and identifying notes.</li>
    <li><strong>AI &amp; Custom ML Object Analysis:</strong> Automatically classify objects and compare visual features across reports.</li>
    <li><strong>Intelligent Match Scoring:</strong> Rank potential matches using visual similarity, descriptions, category, location, and date.</li>
    <li><strong>Verified Recovery &amp; Alerts:</strong> Receive notifications, verify ownership privately, and mark items as recovered.</li>
  </ul>
  <p style="margin-top: 20px;">
    Best regards,<br />
    <strong>Yash Pale</strong><br />
    Developer, Findora
  </p>
</div>
''';

      await send(message, smtpServer);
      return const WelcomeEmailOutcome(sent: true);
    } on MailerException catch (e) {
      final details = e.problems.map((p) => p.msg).join('; ');
      final err = details.isNotEmpty ? details : e.message;
      debugPrint('MailerException while sending welcome email: $err');
      return WelcomeEmailOutcome(
        sent: false,
        errorMessage: 'Welcome email error: $err',
      );
    } catch (e) {
      debugPrint('Unexpected error sending welcome email: $e');
      return WelcomeEmailOutcome(
        sent: false,
        errorMessage: 'Unexpected error sending welcome email: $e',
      );
    }
  }
}