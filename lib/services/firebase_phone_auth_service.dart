// import 'package:firebase_auth/firebase_auth.dart';

// /// Firebase Phone Auth helpers using the native SDK [`verifyPhoneNumber`].
// ///
// /// **Android (minimize reCAPTCHA fallback)** — project / Play Console checklist:
// /// - Register **debug + release** SHA-1 and SHA-256 for this app in Firebase
// ///   (Project settings → Your apps → Android).
// /// - Use a **physical device** or an emulator **with Google Play** (not “Google APIs”
// ///   only images) so Play Integrity can run.
// /// - In Google Cloud, enable **Play Integrity API** for the same project linked
// ///   to Firebase.
// /// - Firebase Console → Authentication → Sign-in method → **Phone** enabled.
// /// - Use **Authentication → Phone → Test phone numbers** during development.
// ///
// /// reCAPTCHA can still appear when integrity checks fail; that is controlled by
// /// Firebase/Google, not by client-only code.
// class FirebasePhoneAuthService {
//   FirebasePhoneAuthService._();

//   static final FirebaseAuth _auth = FirebaseAuth.instance;

//   /// Normalizes user input to E.164 for India (`+91` + 10 digits), or returns
//   /// trimmed input if it already starts with `+`.
//   static String formatPhoneE164India(String raw) {
//     final trimmed = raw.trim();
//     if (trimmed.startsWith('+')) return trimmed;
//     final digits = trimmed.replaceAll(RegExp(r'\D'), '');
//     if (digits.length == 10) return '+91$digits';
//     if (digits.length == 12 && digits.startsWith('91')) return '+$digits';
//     throw FormatException('Enter a valid 10-digit mobile number');
//   }

//   /// Maps [FirebaseAuthException] to short UI copy for common phone-auth codes.
//   static String messageForException(FirebaseAuthException e) {
//     switch (e.code) {
//       case 'invalid-verification-code':
//         return 'Invalid code. Check the SMS and try again, or request a new code.';
//       case 'invalid-verification-id':
//       case 'session-expired':
//         return 'This code has expired. Tap Resend OTP and enter the new code.';
//       case 'credential-already-in-use':
//         return 'This phone number is already linked to another account.';
//       case 'missing-client-identifier':
//         return 'Phone sign-in is not configured for this platform.';
//       case 'too-many-requests':
//         return 'Too many attempts. Wait a few minutes and try again.';
//       case 'quota-exceeded':
//         return 'SMS quota exceeded. Try again later or use a test number in Firebase.';
//       case 'invalid-phone-number':
//         return 'Invalid phone number format.';
//       case 'operation-not-allowed':
//         return 'Phone sign-in is disabled in Firebase Console.';
//       default:
//         final m = e.message?.trim();
//         return (m != null && m.isNotEmpty) ? m : e.code;
//     }
//   }

//   /// Starts SMS / instant verification. The returned [Future] completes when the
//   /// request is **submitted**; SMS arrival is signaled by [codeSent].
//   static Future<void> verifyPhoneNumber({
//     required String phoneNumberE164,
//     required PhoneVerificationCompleted verificationCompleted,
//     required PhoneVerificationFailed verificationFailed,
//     required PhoneCodeSent codeSent,
//     required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
//     int? forceResendingToken,
//     Duration timeout = const Duration(seconds: 120),
//   }) {
//     return _auth.verifyPhoneNumber(
//       phoneNumber: phoneNumberE164,
//       timeout: timeout,
//       forceResendingToken: forceResendingToken,
//       verificationCompleted: verificationCompleted,
//       verificationFailed: verificationFailed,
//       codeSent: codeSent,
//       codeAutoRetrievalTimeout: codeAutoRetrievalTimeout,
//     );
//   }

//   static Future<UserCredential> signInWithSmsCode({
//     required String verificationId,
//     required String smsCode,
//   }) {
//     final credential = PhoneAuthProvider.credential(
//       verificationId: verificationId,
//       smsCode: smsCode.trim(),
//     );
//     return _auth.signInWithCredential(credential);
//   }
// }
