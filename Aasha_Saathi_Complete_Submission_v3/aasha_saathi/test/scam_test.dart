import 'package:aasha_saathi/models/models.dart';
import 'package:aasha_saathi/services/scam_detector.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final detector = ScamDetector();
  void suspicious(String name, String text, [String? reason]) {
    test('suspicious: $name', () {
      final r = detector.analyze(text);
      expect(r.risk, ScamRisk.suspicious, reason: '${r.reasonKeys}');
      if (reason != null) expect(r.reasonKeys, contains(reason));
    });
  }

  suspicious('OTP request', 'Please share the OTP you received to verify.', 'scam_otp_request');
  suspicious('OTP request in Hindi', 'अपना OTP तुरंत भेजें', 'scam_otp_request');
  suspicious('OTP request in Telugu', 'వెంటనే మీ OTP చెప్పండి', 'scam_otp_request');
  suspicious('KYC', 'Your KYC has expired. Update now or lose access.', 'scam_kyc');
  suspicious('KYC in Hindi', 'आपका KYC अपडेट करें', 'scam_kyc');
  suspicious(
    'short URL with account threat',
    'Your account is blocked. Visit bit.ly/abc123',
    'scam_short_url',
  );
  suspicious('lottery', 'Congratulations! You have won Rs 25 lakh in KBC lottery', 'scam_prize');
  suspicious(
    'urgent payment',
    'Send money immediately to release your parcel',
    'scam_urgent_payment',
  );
  suspicious('UPI link', 'upi://pay?pa=someone@bank&am=5000', 'scam_payment_link');
  suspicious('PIN request', 'Enter your UPI PIN to receive the refund', 'scam_credentials');
  suspicious('remote access', 'Install AnyDesk so our officer can help', 'scam_remote_app');
  suspicious('digital arrest', 'You are under digital arrest by CBI', 'scam_threat');

  test('a suspicious short URL on its own needs verification at least', () {
    expect(detector.analyze('see https://tinyurl.com/xyz').risk, isNot(ScamRisk.safeLooking));
  });

  test('a genuine-style OTP warning is not called suspicious, but needs care', () {
    final r = detector.analyze('123456 is your OTP. Do not share it with anyone.');
    expect(r.risk, ScamRisk.needsVerification);
    expect(r.reasonKeys, isNot(contains('scam_otp_request')));
  });

  test('a warning sentence cannot hide a later request', () {
    expect(
      detector.analyze('Do not share OTP with others. Share the OTP with our officer now.').risk,
      ScamRisk.suspicious,
    );
  });

  test('ordinary message is only "safe-looking" and says it proves nothing', () {
    final r = detector.analyze('Amma, we will come home on Sunday for lunch.');
    expect(r.risk, ScamRisk.safeLooking);
    expect(r.reasonKeys, ['scam_no_signs']);
  });

  test('redaction removes numbers and links', () {
    final r = ScamDetector.redact('OTP 482913 card 4111 1111 1111 1111 http://x.test/a me@bank');
    expect(r, isNot(contains('482913')));
    expect(r, isNot(contains('4111')));
    expect(r, isNot(contains('x.test')));
    expect(r, isNot(contains('me@bank')));
  });

  test('message text is not stored by default; suspicious result alerts guardian', () async {
    final h = Harness();
    await h.demo();
    final e = (await h.app.checkMessage('Share your OTP 998877 now'))!;
    expect(e.excerpt, isEmpty);
    expect(e.guardianNotified, isTrue);
    expect(h.store.data.values.join(), isNot(contains('998877')));
  });

  test('empty input records nothing', () async {
    final h = Harness();
    await h.demo();
    expect(await h.app.checkMessage('   '), isNull);
    expect(h.repo.scams, isEmpty);
  });
}
