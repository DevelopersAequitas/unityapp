import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remoteDataSource;

  ProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<ProfileEntity> getProfile() async {
    return await remoteDataSource.getProfile();
  }

  @override
  Future<ProfileEntity> getMemberDetail(String id) async {
    return await remoteDataSource.getMemberDetail(id);
  }

  @override
  Future<ActivitySummaryEntity> getActivitySummary(String userId) async {
    return await remoteDataSource.getActivitySummary(userId);
  }

  @override
  Future<List<PostModel>> getUserPosts(
    String id, {
    bool isOwnProfile = false,
  }) async {
    return await remoteDataSource.getUserPosts(id, isOwnProfile: isOwnProfile);
  }

  @override
  Future<List<ConnectionModel>> getMyConnections() async {
    return await remoteDataSource.getMyConnections();
  }

  @override
  Future<void> refreshMembership() async {
    await remoteDataSource.refreshMembership();
  }

  @override
  Future<String?> getReferralCode() async {
    return await remoteDataSource.getReferralCode();
  }

  @override
  Future<String?> generateReferralCode() async {
    return await remoteDataSource.generateReferralCode();
  }

  @override
  Future<List<CircleJoinEntity>> getJoinedCircles() async {
    return await remoteDataSource.getJoinedCircles();
  }

  @override
  Future<int> getMyFollowersCount() async {
    return await remoteDataSource.getMyFollowersCount();
  }

  @override
  Future<void> updateProfile({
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
    String? phone,
    required List<String> skills,
    required List<String> interests,
    String? linkedin,
    String? facebook,
    String? instagram,
    String? website,
    String? profilePhotoId,
    String? coverPhotoId,
    String? introVideoId,
    String? businessType,
    String? state,
    String? country,
    String? preferredLanguage,
    String? businessSubCategory,
    String? mainBusinessCategoryId,
    String? businessCategoryId,
    String? companyType,
    int? yearOfEstablishment,
    String? annualRevenueRange,
    String? numberOfEmployees,
    String? gstNumber,
    String? businessWebsite,
    String? superpower,
    List<String>? iCanHelpWith,
    List<String>? iAmLookingFor,
    List<String>? businessKeywords,
    String? productsServicesOffered,
    String? secondaryMobile,
    String? linkedinProfile,
    String? instagramHandle,
    String? twitterHandle,
    String? facebookProfile,
    String? youtubeChannel,
    String? otherWebsite,
    String? contactVisibility,
    String? businessAddress,
    String? businessCity,
    String? businessState,
    String? businessPincode,
    String? businessCountry,
    double? googleMapsLatitude,
    double? googleMapsLongitude,
    List<String>? industriesOfInterest,
    List<String>? collaborationGoals,
    String? preferredMeetingFormat,
    bool? willingToMentor,
    bool? openToCrossCityCollaboration,
    bool? openToSpeakingAtEvents,
    List<ProfileMediaEntity>? media,
  }) async {
    await remoteDataSource.updateProfile(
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
      phone: phone,
      skills: skills,
      interests: interests,
      linkedin: linkedin,
      facebook: facebook,
      instagram: instagram,
      website: website,
      profilePhotoId: profilePhotoId,
      coverPhotoId: coverPhotoId,
      introVideoId: introVideoId,
      businessType: businessType,
      state: state,
      country: country,
      preferredLanguage: preferredLanguage,
      businessSubCategory: businessSubCategory,
      mainBusinessCategoryId: mainBusinessCategoryId,
      businessCategoryId: businessCategoryId,
      companyType: companyType,
      yearOfEstablishment: yearOfEstablishment,
      annualRevenueRange: annualRevenueRange,
      numberOfEmployees: numberOfEmployees,
      gstNumber: gstNumber,
      businessWebsite: businessWebsite,
      superpower: superpower,
      iCanHelpWith: iCanHelpWith,
      iAmLookingFor: iAmLookingFor,
      businessKeywords: businessKeywords,
      productsServicesOffered: productsServicesOffered,
      secondaryMobile: secondaryMobile,
      linkedinProfile: linkedinProfile,
      instagramHandle: instagramHandle,
      twitterHandle: twitterHandle,
      facebookProfile: facebookProfile,
      youtubeChannel: youtubeChannel,
      otherWebsite: otherWebsite,
      contactVisibility: contactVisibility,
      businessAddress: businessAddress,
      businessCity: businessCity,
      businessState: businessState,
      businessPincode: businessPincode,
      businessCountry: businessCountry,
      googleMapsLatitude: googleMapsLatitude,
      googleMapsLongitude: googleMapsLongitude,
      industriesOfInterest: industriesOfInterest,
      collaborationGoals: collaborationGoals,
      preferredMeetingFormat: preferredMeetingFormat,
      willingToMentor: willingToMentor,
      openToCrossCityCollaboration: openToCrossCityCollaboration,
      openToSpeakingAtEvents: openToSpeakingAtEvents,
      media: media,
    );
  }

  @override
  Future<String> uploadFile(File file) async {
    return await remoteDataSource.uploadFile(file);
  }

  @override
  Future<File?> downloadImageFromUrl(String url) async {
    return await remoteDataSource.downloadImageFromUrl(url);
  }

  @override
  ProfileEntity? getCachedProfile() {
    return remoteDataSource.getCachedProfile();
  }

  @override
  Future<void> updateOnlineStatus(bool isOnline) async {
    await remoteDataSource.updateOnlineStatus(isOnline);
  }

  @override
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus() async {
    return await remoteDataSource.getConnectionsOnlineStatus();
  }

  @override
  Future<void> followUser(String userId) async {
    await remoteDataSource.followUser(userId);
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Add to followed list
      final followedList = prefs.getStringList('locally_followed_ids') ?? [];
      if (!followedList.contains(userId)) {
        followedList.add(userId);
        await prefs.setStringList('locally_followed_ids', followedList);
        debugPrint('DEBUG: Saved follow user ID $userId to locally_followed_ids');
      }
      
      // Remove from unfollowed list
      final unfollowedList = prefs.getStringList('locally_unfollowed_ids') ?? [];
      if (unfollowedList.contains(userId)) {
        unfollowedList.remove(userId);
        await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
        debugPrint('DEBUG: Removed follow user ID $userId from locally_unfollowed_ids');
      }
    } catch (e) {
      debugPrint('DEBUG: Error saving followed ID locally: $e');
    }
  }

  @override
  Future<void> unfollowUser(String userId) async {
    await remoteDataSource.unfollowUser(userId);
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Remove from followed list
      final followedList = prefs.getStringList('locally_followed_ids') ?? [];
      if (followedList.contains(userId)) {
        followedList.remove(userId);
        await prefs.setStringList('locally_followed_ids', followedList);
        debugPrint('DEBUG: Removed follow user ID $userId from locally_followed_ids');
      }
      
      // Add to unfollowed list
      final unfollowedList = prefs.getStringList('locally_unfollowed_ids') ?? [];
      if (!unfollowedList.contains(userId)) {
        unfollowedList.add(userId);
        await prefs.setStringList('locally_unfollowed_ids', unfollowedList);
        debugPrint('DEBUG: Saved unfollow user ID $userId to locally_unfollowed_ids');
      }
    } catch (e) {
      debugPrint('DEBUG: Error removing followed ID locally: $e');
    }
  }

  @override
  Future<void> connectUser(String userId) async {
    await remoteDataSource.connectUser(userId);
  }

  @override
  Future<void> blockUser(String userId) async {
    await remoteDataSource.blockUser(userId);
  }

  @override
  Future<void> unblockUser(String userId) async {
    await remoteDataSource.unblockUser(userId);
  }

  @override
  Future<void> removeConnection(String userId) async {
    await remoteDataSource.removeConnection(userId);
  }

  @override
  Future<void> cancelConnectionRequest(String userId) async {
    await remoteDataSource.cancelConnectionRequest(userId);
  }

  @override
  Future<FollowerResponseEntity> getFollowers(String userId) async {
    return await remoteDataSource.getFollowers(userId);
  }
}
