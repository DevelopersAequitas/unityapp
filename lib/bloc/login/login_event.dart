import 'package:equatable/equatable.dart';

/// LoginEvent - Events for LoginBloc
/// 
/// Events represent user actions or system triggers
/// that the BLoC needs to handle.
abstract class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

/// OtpRequested - Event fired when user requests OTP
/// 
/// Contains the email or phone number entered by the user.
/// This event triggers the OTP request API call.
class OtpRequested extends LoginEvent {
  final String emailOrPhone;

  const OtpRequested({
    required this.emailOrPhone,
  });

  @override
  List<Object?> get props => [emailOrPhone];
}

/// OtpVerified - Event fired when user verifies OTP
/// 
/// Contains the email/phone and OTP entered by the user.
/// This event triggers the OTP verification API call.
class OtpVerified extends LoginEvent {
  final String emailOrPhone;
  final String otp;
  final String deviceName;

  const OtpVerified({
    required this.emailOrPhone,
    required this.otp,
    required this.deviceName,
  });

  @override
  List<Object?> get props => [emailOrPhone, otp, deviceName];
}
class LoginSubmitted extends LoginEvent {
  final String emailOrPhone;
  final String password;
  final String deviceName;

  const LoginSubmitted({
    required this.emailOrPhone,
    required this.password,
    required this.deviceName,
  });

  @override
  List<Object?> get props => [emailOrPhone, password, deviceName];
}
