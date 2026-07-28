import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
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
  final String? phone;
  final List<String> skills;
  final List<String> interests;
  final String? linkedin;
  final String? facebook;
  final String? instagram;
  final String? website;
  final String? profilePhotoId;
  final String? coverPhotoId;
  final String? introVideoId;

  // New fields
  final String? businessType;
  final String? state;
  final String? country;
  final String? preferredLanguage;
  final String? businessSubCategory;
  final String? mainBusinessCategoryId;
  final String? businessCategoryId;
  final String? companyType;
  final int? yearOfEstablishment;
  final String? annualRevenueRange;
  final String? numberOfEmployees;
  final String? gstNumber;
  final String? businessWebsite;
  final String? superpower;
  final List<String> iCanHelpWith;
  final List<String> iAmLookingFor;
  final List<String> businessKeywords;
  final String? productsServicesOffered;
  final String? secondaryMobile;
  final String? linkedinProfile;
  final String? instagramHandle;
  final String? twitterHandle;
  final String? facebookProfile;
  final String? youtubeChannel;
  final String? otherWebsite;
  final String? contactVisibility;
  final String? businessAddress;
  final String? businessCity;
  final String? businessState;
  final String? businessPincode;
  final String? businessCountry;
  final double? googleMapsLatitude;
  final double? googleMapsLongitude;
  final List<String> industriesOfInterest;
  final List<String> collaborationGoals;
  final String? preferredMeetingFormat;
  final bool willingToMentor;
  final bool openToCrossCityCollaboration;
  final bool openToSpeakingAtEvents;
  final List<ProfileMediaEntity>? media;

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
    this.phone,
    required this.skills,
    required this.interests,
    this.linkedin,
    this.facebook,
    this.instagram,
    this.website,
    this.profilePhotoId,
    this.coverPhotoId,
    this.introVideoId,
    this.businessType,
    this.state,
    this.country,
    this.preferredLanguage,
    this.businessSubCategory,
    this.mainBusinessCategoryId,
    this.businessCategoryId,
    this.companyType,
    this.yearOfEstablishment,
    this.annualRevenueRange,
    this.numberOfEmployees,
    this.gstNumber,
    this.businessWebsite,
    this.superpower,
    this.iCanHelpWith = const [],
    this.iAmLookingFor = const [],
    this.businessKeywords = const [],
    this.productsServicesOffered,
    this.secondaryMobile,
    this.linkedinProfile,
    this.instagramHandle,
    this.twitterHandle,
    this.facebookProfile,
    this.youtubeChannel,
    this.otherWebsite,
    this.contactVisibility,
    this.businessAddress,
    this.businessCity,
    this.businessState,
    this.businessPincode,
    this.businessCountry,
    this.googleMapsLatitude,
    this.googleMapsLongitude,
    this.industriesOfInterest = const [],
    this.collaborationGoals = const [],
    this.preferredMeetingFormat,
    this.willingToMentor = false,
    this.openToCrossCityCollaboration = false,
    this.openToSpeakingAtEvents = false,
    this.media,
  });

  @override
  List<Object?> get props => [
    firstName, lastName, companyName, designation, about, gender, dob,
    experienceYears, experienceSummary, city, phone, skills, interests,
    linkedin, facebook, instagram, website, profilePhotoId, coverPhotoId,
    businessType, state, country, preferredLanguage, businessSubCategory,
    mainBusinessCategoryId, businessCategoryId,
    companyType, yearOfEstablishment, annualRevenueRange, numberOfEmployees,
    gstNumber, businessWebsite, superpower, iCanHelpWith, iAmLookingFor,
    businessKeywords, productsServicesOffered, secondaryMobile,
    linkedinProfile, instagramHandle, twitterHandle, facebookProfile,
    youtubeChannel, otherWebsite, contactVisibility, businessAddress,
    businessCity, businessState, businessPincode, businessCountry,
    googleMapsLatitude, googleMapsLongitude, industriesOfInterest,
    collaborationGoals, preferredMeetingFormat, willingToMentor,
    openToCrossCityCollaboration, openToSpeakingAtEvents,
    media,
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

class UploadVideoEvent extends EditProfileEvent {
  final File file;
  const UploadVideoEvent({required this.file});

  @override
  List<Object?> get props => [file];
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

class VideoUploading extends EditProfileState {
  const VideoUploading();
}

class VideoUploadSuccess extends EditProfileState {
  final String fileId;
  const VideoUploadSuccess({required this.fileId});
  @override
  List<Object?> get props => [fileId];
}

class VideoUploadError extends EditProfileState {
  final String message;
  const VideoUploadError({required this.message});
  @override
  List<Object?> get props => [message];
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
    on<UploadVideoEvent>(_onUploadVideo);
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
        phone: event.phone,
        skills: event.skills,
        interests: event.interests,
        linkedin: event.linkedin,
        facebook: event.facebook,
        instagram: event.instagram,
        website: event.website,
        profilePhotoId: _sanitizeId(event.profilePhotoId),
        coverPhotoId: _sanitizeId(event.coverPhotoId),
        introVideoId: _sanitizeId(event.introVideoId),
        businessType: event.businessType,
        state: event.state,
        country: event.country,
        preferredLanguage: event.preferredLanguage,
        businessSubCategory: event.businessSubCategory,
        mainBusinessCategoryId: event.mainBusinessCategoryId,
        businessCategoryId: event.businessCategoryId,
        companyType: event.companyType,
        yearOfEstablishment: event.yearOfEstablishment,
        annualRevenueRange: event.annualRevenueRange,
        numberOfEmployees: event.numberOfEmployees,
        gstNumber: event.gstNumber,
        businessWebsite: event.businessWebsite,
        superpower: event.superpower,
        iCanHelpWith: event.iCanHelpWith,
        iAmLookingFor: event.iAmLookingFor,
        businessKeywords: event.businessKeywords,
        productsServicesOffered: event.productsServicesOffered,
        secondaryMobile: event.secondaryMobile,
        linkedinProfile: event.linkedinProfile,
        instagramHandle: event.instagramHandle,
        twitterHandle: event.twitterHandle,
        facebookProfile: event.facebookProfile,
        youtubeChannel: event.youtubeChannel,
        otherWebsite: event.otherWebsite,
        contactVisibility: event.contactVisibility,
        businessAddress: event.businessAddress,
        businessCity: event.businessCity,
        businessState: event.businessState,
        businessPincode: event.businessPincode,
        businessCountry: event.businessCountry,
        googleMapsLatitude: event.googleMapsLatitude,
        googleMapsLongitude: event.googleMapsLongitude,
        industriesOfInterest: event.industriesOfInterest,
        collaborationGoals: event.collaborationGoals,
        preferredMeetingFormat: event.preferredMeetingFormat,
        willingToMentor: event.willingToMentor,
        openToCrossCityCollaboration: event.openToCrossCityCollaboration,
        openToSpeakingAtEvents: event.openToSpeakingAtEvents,
        media: event.media,
      );
      debugPrint('✅ Profile updated successfully');
      emit(const EditProfileSuccess('Profile updated successfully!'));
    } catch (e) {
      debugPrint('❌ Profile update failed: $e');
      String message = e.toString();
      if (message.contains('uq_users_phone') ||
          message.contains('duplicate key value violates unique constraint "uq_users_phone"')) {
        message = 'This phone number is already registered to another account.';
      } else if (message.contains('SQLSTATE[23505]') ||
          message.contains('Unique violation')) {
        message = 'This information is already registered to another account.';
      } else if (message.contains('SQLSTATE')) {
        message = 'Invalid data format. Please check your inputs.';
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

  Future<void> _onUploadVideo(
    UploadVideoEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    emit(const VideoUploading());
    try {
      final fileId = await uploadProfileFileUseCase(event.file);
      emit(VideoUploadSuccess(fileId: fileId));
    } catch (e) {
      emit(VideoUploadError(message: e.toString()));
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
