import 'dart:io';
import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/entities/follower_entity.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/connection_model.dart';

abstract class ProfileRepository {
  Future<ProfileEntity> getProfile();
  Future<ProfileEntity> getMemberDetail(String id);
  Future<ActivitySummaryEntity> getActivitySummary(String userId);
  Future<List<PostModel>> getUserPosts(String id, {bool isOwnProfile = false});
  Future<List<ConnectionModel>> getMyConnections();
  Future<void> refreshMembership();
  Future<String?> getReferralCode();
  Future<String?> generateReferralCode();
  Future<List<CircleJoinEntity>> getJoinedCircles();
  Future<int> getMyFollowersCount();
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
    
    // New fields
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
  });
  Future<String> uploadFile(File file);
  Future<File?> downloadImageFromUrl(String url);
  ProfileEntity? getCachedProfile();
  Future<void> updateOnlineStatus(bool isOnline);
  Future<List<Map<String, dynamic>>> getConnectionsOnlineStatus();
  Future<void> followUser(String userId);
  Future<void> unfollowUser(String userId);
  Future<void> connectUser(String userId);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<void> removeConnection(String userId);
  Future<void> cancelConnectionRequest(String userId);
  Future<FollowerResponseEntity> getFollowers(String userId);
}
