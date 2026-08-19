class EntrepreneurCertificationSubmissionModel {
  final String fullName;
  final String businessName;
  final String email;
  final String contactNo;
  final Map<String, String> answers;

  const EntrepreneurCertificationSubmissionModel({
    required this.fullName,
    required this.businessName,
    required this.email,
    required this.contactNo,
    required this.answers,
  });

  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'business_name': businessName,
      'email': email,
      'contact_no': contactNo,
      ...answers,
    };
  }
}
