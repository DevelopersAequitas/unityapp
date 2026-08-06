import 'package:equatable/equatable.dart';

/// LoginState - States for LoginBloc
/// 
/// States represent the different UI states during the login process.
abstract class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

/// LoginInitial - Initial state when login screen is first loaded
class LoginInitial extends LoginState {
  const LoginInitial();
}

/// LoginLoading - State when login API call is in progress
/// 
/// UI should show loading indicator during this state.
class LoginLoading extends LoginState {
  const LoginLoading();
}

/// OtpSent - State when OTP has been successfully sent
/// 
/// Contains the email or phone number that OTP was sent to.
/// UI should show OTP input field when this state is emitted.
class OtpSent extends LoginState {
  final String emailOrPhone;

  const OtpSent({required this.emailOrPhone});

  @override
  List<Object?> get props => [emailOrPhone];
}

/// LoginSuccess - State when login is successful
/// 
/// Contains the response data and token from the API.
/// UI should navigate to HomeScreen when this state is emitted.
class LoginSuccess extends LoginState {
  final Map<String, dynamic>? data;
  final String? token;

  const LoginSuccess({
    this.data,
    this.token,
  });

  @override
  List<Object?> get props => [data, token];
}

/// LoginFailure - State when login fails
/// 
/// Contains the error message to display to the user.
/// UI should show error message when this state is emitted.
class LoginFailure extends LoginState {
  final String message;

  const LoginFailure(this.message);

  @override
  List<Object?> get props => [message];
}

