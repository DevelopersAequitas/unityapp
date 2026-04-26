import 'package:equatable/equatable.dart';

abstract class RegisterEvent extends Equatable {
  const RegisterEvent();

  @override
  List<Object?> get props => [];
}

class RegisterSubmitted extends RegisterEvent {
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String companyName;
  final String designation;
  final String? referralCode;
  /// When null or blank, password fields are omitted from the register request.
  final String? password;
  final String? passwordConfirmation;

  const RegisterSubmitted({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.companyName,
    required this.designation,
    this.referralCode,
    this.password,
    this.passwordConfirmation,
  });

  @override
  List<Object?> get props => [
        firstName,
        lastName,
        email,
        phone,
        companyName,
        designation,
        referralCode,
        password,
        passwordConfirmation,
      ];
}
