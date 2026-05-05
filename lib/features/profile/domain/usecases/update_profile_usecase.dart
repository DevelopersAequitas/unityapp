import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class UpdateProfileUseCase {
  final ProfileRepository repository;

  UpdateProfileUseCase(this.repository);

  Future<void> call({
    required String firstName,
    required String lastName,
    required String companyName,
    required String designation,
    required String about,
    required String gender,
    required DateTime dob,
    required int experienceYears,
    required String experienceSummary,
    String? city,
    required List<String> skills,
    required List<String> interests,
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
    String? profilePhotoId,
    String? coverPhotoId,
  }) async {
    return await repository.updateProfile(
      firstName: firstName,
      lastName: lastName,
      companyName: companyName,
      designation: designation,
      about: about,
      gender: gender,
      dob: dob,
      experienceYears: experienceYears,
      experienceSummary: experienceSummary,
      city: city,
      skills: skills,
      interests: interests,
      linkedin: linkedin,
      facebook: facebook,
      instagram: instagram,
      website: website,
      profilePhotoId: profilePhotoId,
      coverPhotoId: coverPhotoId,
    );
  }
}
