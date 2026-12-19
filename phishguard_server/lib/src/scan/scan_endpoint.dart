
import 'dart:convert';
import 'package:serverpod/serverpod.dart';

class ScanEndpoint extends Endpoint {
  Future<String> scanMessage(
    Session session,
    String message,
  ) async {
    final text = message.toLowerCase();

    int score = 0;
    final reasons = <String>[];

    void check(
      List<String> keywords,
      String reason,
      int points,
    ) {
      if (keywords.any((word) => text.contains(word))) {
        score += points;
        reasons.add(reason);
      }
    }

    // Recruitment and job scams
    check([
      'registration fee',
      'pay to apply',
      'application fee',
      'security deposit',
      'training fee',
      'pay first',
      'job confirmation fee',
      'interview fee',
    ], 'Upfront payment requested for a job opportunity.', 3);

    check([
      'guaranteed job',
      '100% placement',
      'earn money instantly',
      'work from home and earn',
      'selected without interview',
      'no interview required',
      'instant joining',
    ], 'Unusual job or income promise detected.', 2);

    // Banking and credential theft
    check([
      'otp',
      'one time password',
      'upi pin',
      'atm pin',
      'share your pin',
      'cvv',
      'card number',
      'internet banking password',
    ], 'Sensitive banking or authentication information requested.', 4);

    check([
      'account blocked',
      'account suspended',
      'account will be closed',
      'update your kyc',
      'kyc expired',
      'verify your bank account',
      'bank account deactivated',
    ], 'Possible banking impersonation or KYC threat.', 3);

    // Urgency and manipulation
    check([
      'immediately',
      'within 24 hours',
      'urgent action',
      'act now',
      'last warning',
      'limited time',
      'offer expires today',
    ], 'Urgency or pressure tactics detected.', 2);

    // Rewards and unrealistic offers
    check([
      'prize winner',
      'you have won',
      'free reward',
      'claim your prize',
      'guaranteed returns',
      'free money',
    ], 'Unusual prize or financial reward promise.', 2);

    // Link analysis
    final urlPattern = RegExp(
      r'(https?:\/\/|www\.)[^\s]+',
      caseSensitive: false,
    );

    if (urlPattern.hasMatch(message)) {
      final shorteners = [
        'bit.ly',
        'tinyurl.com',
        't.co',
        'cutt.ly',
        'is.gd',
      ];

      if (shorteners.any((domain) => text.contains(domain))) {
        score += 3;
        reasons.add('A shortened URL may hide its destination.');
      } else {
        score += 1;
        reasons.add('A web link is present and has not been verified.');
      }
    }

    // Result classification
    String risk;
    String advice;

    if (score >= 5) {
      risk = 'High Risk Indicators';
      advice =
          'Do not pay, share OTPs or passwords, or open suspicious links. Verify independently.';
    } else if (score >= 2) {
      risk = 'Suspicious Indicators';
      advice =
          'Be cautious. Verify the sender and organisation through official channels.';
    } else {
      risk = 'Needs Verification';
      advice =
          'No strong warning patterns were detected. This does not prove the message is genuine.';
    }

    if (reasons.isEmpty) {
      reasons.add('No matching warning patterns were detected.');
    }

    return jsonEncode({
      'score': score,
      'risk': risk,
      'reasons': reasons,
      'advice': advice,
    });
  }
}
