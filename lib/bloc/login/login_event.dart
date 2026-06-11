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
/// Contains the email entered by the user.
/// This event triggers the OTP request API call.
class OtpRequested extends LoginEvent {
  final String email;

  const OtpRequested({
    required this.email,
  });

  @override
  List<Object?> get props => [email];
}

/// OtpVerified - Event fired when user verifies OTP
/// 
/// Contains the email and OTP entered by the user.
/// This event triggers the OTP verification API call.
class OtpVerified extends LoginEvent {
  final String email;
  final String otp;
  final String deviceName;

  const OtpVerified({
    required this.email,
    required this.otp,
    required this.deviceName,
  });

  @override
  List<Object?> get props => [email, otp, deviceName];
}
class LoginSubmitted extends LoginEvent {
  final String email;
  final String password;
  final String deviceName;

  const LoginSubmitted({
    required this.email,
    required this.password,
    required this.deviceName,
  });

  @override
  List<Object?> get props => [email, password, deviceName];
}
