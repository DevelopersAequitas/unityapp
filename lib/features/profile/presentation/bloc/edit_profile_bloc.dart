import 'dart:io';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/upload_profile_file_usecase.dart';
import 'package:unity/features/profile/domain/usecases/download_image_usecase.dart'; 
import 'package:unity/utils/media_url_utils.dart';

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
  final String? gender;
  final DateTime? dob;
  final DateTime? anniversaryDate;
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
    this.gender,
    this.dob,
    this.anniversaryDate,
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
    firstName, lastName, companyName, designation, about, gender, dob, anniversaryDate,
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
      final payload = {
        'first_name': event.firstName,
        'last_name': event.lastName,
        'company_name': event.companyName,
        'designation': event.designation,
        'about': event.about,
        if (event.gender != null && event.gender!.isNotEmpty)
          'gender': event.gender,
        if (event.dob != null)
          'dob': DateFormat('yyyy-MM-dd').format(event.dob!),
        if (event.anniversaryDate != null)
          'anniversary_date': DateFormat('yyyy-MM-dd').format(event.anniversaryDate!),
        'experience_years': event.experienceYears,
        'experience_summary': event.experienceSummary,
        if (event.city != null && event.city!.isNotEmpty) 'city': event.city,
        if (event.phone != null && event.phone!.isNotEmpty)
          'phone': event.phone,
        if (event.state != null && event.state!.isNotEmpty)
          'state': event.state,
        if (event.country != null && event.country!.isNotEmpty)
          'country': event.country,
        if (event.preferredLanguage != null &&
            event.preferredLanguage!.isNotEmpty)
          'preferred_language': event.preferredLanguage,
        if (event.mainBusinessCategoryId != null &&
            event.mainBusinessCategoryId!.isNotEmpty)
          'main_business_category_id': event.mainBusinessCategoryId,
        if (event.businessCategoryId != null &&
            event.businessCategoryId!.isNotEmpty &&
            event.businessCategoryId != '-1')
          'business_category_id': event.businessCategoryId,
        if (event.businessSubCategory != null &&
            event.businessSubCategory!.isNotEmpty)
          'business_sub_category': event.businessSubCategory,
        if (event.businessCategoryId == '-1' ||
            (event.businessSubCategory != null && event.businessSubCategory!.isNotEmpty)) ...{
          'is_other_category': true,
          'other_category_name': event.businessSubCategory,
          'custom_category_name': event.businessSubCategory,
        },
        if (event.businessType != null && event.businessType!.isNotEmpty)
          'business_type': event.businessType,
        if (event.companyType != null && event.companyType!.isNotEmpty)
          'company_type': event.companyType,
        if (event.yearOfEstablishment != null)
          'year_of_establishment': event.yearOfEstablishment,
        if (event.annualRevenueRange != null &&
            event.annualRevenueRange!.isNotEmpty)
          'annual_revenue_range': event.annualRevenueRange,
        if (event.numberOfEmployees != null &&
            event.numberOfEmployees!.isNotEmpty)
          'number_of_employees': event.numberOfEmployees,
        if (event.gstNumber != null && event.gstNumber!.isNotEmpty)
          'gst_number': event.gstNumber,
        if (event.businessWebsite != null &&
            event.businessWebsite!.isNotEmpty)
          'business_website': event.businessWebsite,
        if (event.superpower != null && event.superpower!.isNotEmpty)
          'superpower': event.superpower,
        'i_can_help_with': event.iCanHelpWith,
        'i_am_looking_for': event.iAmLookingFor,
        'business_keywords': event.businessKeywords,
        if (event.productsServicesOffered != null)
          'products_services_offered': event.productsServicesOffered,
        if (event.secondaryMobile != null)
          'secondary_mobile': event.secondaryMobile,
        if (event.linkedinProfile != null)
          'linkedin_profile': event.linkedinProfile,
        if (event.instagramHandle != null)
          'instagram_handle': event.instagramHandle,
        if (event.twitterHandle != null) 'twitter_handle': event.twitterHandle,
        if (event.facebookProfile != null)
          'facebook_profile': event.facebookProfile,
        if (event.youtubeChannel != null)
          'youtube_channel': event.youtubeChannel,
        if (event.otherWebsite != null) 'other_website': event.otherWebsite,
        if (event.contactVisibility != null)
          'contact_visibility': event.contactVisibility,
        if (event.businessAddress != null)
          'business_address': event.businessAddress,
        if (event.businessCity != null) 'business_city': event.businessCity,
        if (event.businessState != null) 'business_state': event.businessState,
        if (event.businessPincode != null)
          'business_pincode': event.businessPincode,
        if (event.businessCountry != null)
          'business_country': event.businessCountry,
        if (event.googleMapsLatitude != null)
          'google_maps_latitude': event.googleMapsLatitude,
        if (event.googleMapsLongitude != null)
          'google_maps_longitude': event.googleMapsLongitude,
        'industries_of_interest': event.industriesOfInterest,
        'collaboration_goals': event.collaborationGoals,
        'collaboration_preferences': event.collaborationGoals,
        if (event.preferredMeetingFormat != null)
          'preferred_meeting_format': event.preferredMeetingFormat,
        'willing_to_mentor': event.willingToMentor,
        'open_to_cross_city_collaboration': event.openToCrossCityCollaboration,
        'open_to_speaking_at_events': event.openToSpeakingAtEvents,
        'skills': event.skills,
        'interests': event.interests,
        'social_links': {
          if (event.linkedin != null && event.linkedin!.isNotEmpty)
            'linkedin': event.linkedin,
          if (event.facebook != null && event.facebook!.isNotEmpty)
            'facebook': event.facebook,
          if (event.instagram != null && event.instagram!.isNotEmpty)
            'instagram': event.instagram,
          if (event.website != null && event.website!.isNotEmpty)
            'website': event.website,
        },
        if (event.media != null)
          'media': event.media!.map((m) => m.toJson()).toList(),
        if (event.profilePhotoId != null && event.profilePhotoId!.isNotEmpty)
          'profile_photo_id': _sanitizeId(event.profilePhotoId),
        if (event.coverPhotoId != null && event.coverPhotoId!.isNotEmpty)
          'cover_photo_id': _sanitizeId(event.coverPhotoId),
        if (event.introVideoId != null && event.introVideoId!.isNotEmpty) ...{
          'intro_video_id': _sanitizeId(event.introVideoId),
          'intro_video_url': MediaUrlUtils.resolveMediaUrl(event.introVideoId!),
        },
      };

      debugPrint('📦 [EditProfileBloc] Payload to update profile: $payload');

      await updateProfileUseCase(data: payload);
      debugPrint('✅ Profile updated successfully');

      // Persist intro video ID & URL locally so Intro Videos Screen can display it immediately
      if (event.introVideoId != null && event.introVideoId!.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final resolvedUrl = MediaUrlUtils.resolveMediaUrl(event.introVideoId!);
          await prefs.setString('my_saved_intro_video_id', event.introVideoId!);
          await prefs.setString('my_saved_intro_video_url', resolvedUrl);
        } catch (_) {}
      }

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
      final resolvedUrl = MediaUrlUtils.resolveMediaUrl(fileId);

      // 1. Immediately persist intro video to SharedPreferences so it shows in Intro Videos tab
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('my_saved_intro_video_id', fileId);
        await prefs.setString('my_saved_intro_video_url', resolvedUrl);
      } catch (_) {}

      // 2. Immediately patch profile with intro video ID
      try {
        await updateProfileUseCase(data: {
          'intro_video_id': _sanitizeId(fileId),
          'intro_video_url': resolvedUrl,
        });
      } catch (e) {
        debugPrint('[EditProfileBloc] Note: Immediate profile sync failed, will be saved on form submit: $e');
      }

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
