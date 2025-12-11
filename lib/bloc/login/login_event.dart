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

/// LoginSubmitted - Event fired when user submits login form
/// 
/// Contains the email and password entered by the user.
/// This event triggers the login API call.
class LoginSubmitted extends LoginEvent {
  final String email;
  final String password;

  const LoginSubmitted({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}

