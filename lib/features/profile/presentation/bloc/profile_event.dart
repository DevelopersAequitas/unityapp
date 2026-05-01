import 'package:equatable/equatable.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class LoadProfileEvent extends ProfileEvent {
  final bool isOwnProfile;
  final String? userId;
  final ProfileEntity? providedProfile;

  const LoadProfileEvent({
    this.isOwnProfile = true,
    this.userId,
    this.providedProfile,
  });

  @override
  List<Object?> get props => [isOwnProfile, userId, providedProfile];
}

class RefreshMembershipEvent extends ProfileEvent {
  const RefreshMembershipEvent();
}

class LoadReferralEvent extends ProfileEvent {
  const LoadReferralEvent();
}

class GenerateReferralCodeEvent extends ProfileEvent {
  const GenerateReferralCodeEvent();
}

class SetDownloadingImageEvent extends ProfileEvent {
  final bool isDownloading;
  const SetDownloadingImageEvent(this.isDownloading);

  @override
  List<Object?> get props => [isDownloading];
}
