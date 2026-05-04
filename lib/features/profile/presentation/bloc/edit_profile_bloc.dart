import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/upload_profile_file_usecase.dart';
import 'package:unity/features/profile/domain/usecases/download_image_usecase.dart'; 

// Events
abstract class EditProfileEvent extends Equatable {
  const EditProfileEvent();
  @override
  List<Object?> get props => [];
}

class SubmitProfileEvent extends EditProfileEvent {
  final String firstName;
  final String lastName;
  final String companyName;
  final String designation;
  final String about;
  final String gender;
  final DateTime dob;
  final int experienceYears;
  final String experienceSummary;
  final String? city;
  final List<String> skills;
  final List<String> interests;
  final String? linkedin;
  final String? facebook;
  final String? instagram;
  final String? website;
  final String? profilePhotoId;
  final String? coverPhotoId;

  const SubmitProfileEvent({
    required this.firstName,
    required this.lastName,
    required this.companyName,
    required this.designation,
    required this.about,
    required this.gender,
    required this.dob,
    required this.experienceYears,
    required this.experienceSummary,
    this.city,
    required this.skills,
    required this.interests,
    this.linkedin,
    this.facebook,
    this.instagram,
    this.website,
    this.profilePhotoId,
    this.coverPhotoId,
  });

  @override
  List<Object?> get props => [
    firstName, lastName, companyName, designation, about, gender, dob,
    experienceYears, experienceSummary, city, skills, interests,
    linkedin, facebook, instagram, website, profilePhotoId, coverPhotoId,
  ];
}

class UploadImageEvent extends EditProfileEvent {
  final File file;
  final bool isProfilePhoto;

  const UploadImageEvent({required this.file, required this.isProfilePhoto});

  @override
  List<Object?> get props => [file, isProfilePhoto];
}

class DownloadAndUploadImageEvent extends EditProfileEvent {
  final String url;
  final bool isProfilePhoto;

  const DownloadAndUploadImageEvent({required this.url, required this.isProfilePhoto});

  @override
  List<Object?> get props => [url, isProfilePhoto];
}

// States
abstract class EditProfileState extends Equatable {
  const EditProfileState();
  @override
  List<Object?> get props => [];
}

class EditProfileInitial extends EditProfileState {}

class EditProfileSubmitting extends EditProfileState {}

class EditProfileSuccess extends EditProfileState {
  final String message;
  const EditProfileSuccess(this.message);
  @override
  List<Object?> get props => [message];
}

class EditProfileError extends EditProfileState {
  final String message;
  const EditProfileError(this.message);
  @override
  List<Object?> get props => [message];
}

class ImageUploading extends EditProfileState {
  final bool isProfilePhoto;
  const ImageUploading({required this.isProfilePhoto});
  @override
  List<Object?> get props => [isProfilePhoto];
}

class ImageUploadSuccess extends EditProfileState {
  final String fileId;
  final bool isProfilePhoto;
  const ImageUploadSuccess({required this.fileId, required this.isProfilePhoto});
  @override
  List<Object?> get props => [fileId, isProfilePhoto];
}

class ImageUploadError extends EditProfileState {
  final String message;
  final bool isProfilePhoto;
  const ImageUploadError({required this.message, required this.isProfilePhoto});
  @override
  List<Object?> get props => [message, isProfilePhoto];
}

// Bloc
class EditProfileBloc extends Bloc<EditProfileEvent, EditProfileState> {
  final UpdateProfileUseCase updateProfileUseCase;
  final UploadProfileFileUseCase uploadProfileFileUseCase;
  final DownloadImageUseCase downloadImageUseCase;

  EditProfileBloc({
    required this.updateProfileUseCase,
    required this.uploadProfileFileUseCase,
    required this.downloadImageUseCase,
  }) : super(EditProfileInitial()) {
    on<SubmitProfileEvent>(_onSubmitProfile);
    on<UploadImageEvent>(_onUploadImage);
    on<DownloadAndUploadImageEvent>(_onDownloadAndUploadImage);
  }

  Future<void> _onSubmitProfile(
    SubmitProfileEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    emit(EditProfileSubmitting());
    try {
      await updateProfileUseCase(
        firstName: event.firstName,
        lastName: event.lastName,
        companyName: event.companyName,
        designation: event.designation,
        about: event.about,
        gender: event.gender,
        dob: event.dob,
        experienceYears: event.experienceYears,
        experienceSummary: event.experienceSummary,
        city: event.city,
        skills: event.skills,
        interests: event.interests,
        linkedin: event.linkedin,
        facebook: event.facebook,
        instagram: event.instagram,
        website: event.website,
        profilePhotoId: _sanitizeId(event.profilePhotoId),
        coverPhotoId: _sanitizeId(event.coverPhotoId),
      );
      debugPrint('✅ Profile updated successfully');
      emit(const EditProfileSuccess('Profile updated successfully!'));
    } catch (e) {
      debugPrint('❌ Profile update failed: $e');
      String message = e.toString();
      if (message.contains('SQLSTATE')) {
        message = 'Invalid data format. Please check your inputs and images.';
      } else if (message.contains('Exception:')) {
        message = message.replaceFirst('Exception:', '').trim();
      }
      emit(EditProfileError(message));
    }
  }

  Future<void> _onUploadImage(
    UploadImageEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    emit(ImageUploading(isProfilePhoto: event.isProfilePhoto));
    try {
      final fileId = await uploadProfileFileUseCase(event.file);
      emit(ImageUploadSuccess(fileId: fileId, isProfilePhoto: event.isProfilePhoto));
    } catch (e) {
      emit(ImageUploadError(message: e.toString(), isProfilePhoto: event.isProfilePhoto));
    }
  }

  Future<void> _onDownloadAndUploadImage(
    DownloadAndUploadImageEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    emit(ImageUploading(isProfilePhoto: event.isProfilePhoto));
    try {
      final file = await downloadImageUseCase(event.url);
      if (file == null) {
        emit(ImageUploadError(message: 'Failed to download image', isProfilePhoto: event.isProfilePhoto));
        return;
      }
      final fileId = await uploadProfileFileUseCase(file);
      emit(ImageUploadSuccess(fileId: fileId, isProfilePhoto: event.isProfilePhoto));
    } catch (e) {
      emit(ImageUploadError(message: e.toString(), isProfilePhoto: event.isProfilePhoto));
    }
  }

  String? _sanitizeId(String? idOrUrl) {
    if (idOrUrl == null || idOrUrl.isEmpty) return null;
    debugPrint('🔍 Sanitizing ID/URL: $idOrUrl');
    if (idOrUrl.startsWith('http')) {
      try {
        final uri = Uri.parse(idOrUrl);
        final sanitized = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : idOrUrl;
        debugPrint('✨ Sanitized to: $sanitized');
        return sanitized;
      } catch (e) {
        debugPrint('⚠️ Sanitization failed: $e');
        return idOrUrl;
      }
    }
    return idOrUrl;
  }
}
