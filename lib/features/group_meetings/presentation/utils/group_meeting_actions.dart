import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/common_peer_selector_sheet.dart';
import '../../../../core/widgets/location_picker_sheet.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/group_meeting_entity.dart';

/// The Peer list, directions, the place picker and the phone calendar.
class GroupMeetingActions {
  GroupMeetingActions._();

  /// Opens the common peer list. The host already has a seat, so they are
  /// left out.
  static Future<List<GroupMeetingPeerEntity>?> pickPeers(
    BuildContext context, {
    List<GroupMeetingPeerEntity> selected = const [],
    Set<String> excludedIds = const {},
    required int limit,
    required bool canInviteFreePeers,
  }) async {
    final myId = context.read<ProfileBloc>().state.profile?.id.toString();
    final peers = await CommonPeerSelectorSheet.showMultiple(
      context,
      maxSelection: limit,
      requirePro: !canInviteFreePeers,
      customRestrictionMessage:
          'Free Peers cannot be invited to this group meeting. Choose a Pro Peer.',
      excludedIds: {...excludedIds, ?myId},
      selectedPeers: [
        for (final peer in selected)
          PeerEntity(
            id: peer.id,
            displayName: peer.name,
            profilePhotoUrl: peer.photoUrl,
            designation: peer.designation,
            companyName: peer.companyName,
            isPro: peer.isPro,
          ),
      ],
    );
    return peers
        ?.map(
          (peer) => GroupMeetingPeerEntity(
            id: peer.id,
            name: peer.displayName,
            photoUrl: peer.profilePhotoUrl,
            designation: peer.designation,
            companyName: peer.companyName,
            isPro: peer.isPro,
          ),
        )
        .toList();
  }

  /// Directions to the exact point, in the maps app of the phone: Apple Maps on
  /// an iPhone, Google Maps on Android. Both start from where the phone is, so
  /// no location permission is needed.
  static Uri directionsUri(GroupMeetingPlaceEntity place) {
    final point = '${place.latitude},${place.longitude}';
    return defaultTargetPlatform == TargetPlatform.iOS
        ? Uri.https('maps.apple.com', '/', {'daddr': point})
        : Uri.https('www.google.com', '/maps/dir/', {
            'api': '1',
            'destination': point,
          });
  }

  static Future<void> openDirections(
    BuildContext context,
    GroupMeetingPlaceEntity place,
  ) async {
    var opened = false;
    try {
      opened = await launchUrl(
        directionsUri(place),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {}
    if (!opened && context.mounted) {
      AppSnackBar.showError(context, 'Could not open maps.');
    }
  }

  static Future<GroupMeetingPlaceEntity?> pickPlace(
    BuildContext context, {
    GroupMeetingPlaceEntity? current,
  }) async {
    final picked = await LocationPickerSheet.show(
      context,
      initialLatitude: current?.latitude,
      initialLongitude: current?.longitude,
      initialAddress: current?.name,
    );
    if (picked == null) return null;
    final name = picked.name?.trim() ?? '';
    return GroupMeetingPlaceEntity(
      name: _short(name.isEmpty ? picked.address : name, 255),
      address: _short(picked.fullAddress ?? picked.address, 500),
      latitude: picked.latitude,
      longitude: picked.longitude,
      placeId: picked.placeId,
    );
  }

  static String _short(String text, int max) =>
      text.length > max ? text.substring(0, max) : text;

  static Future<void> addToCalendar(
    BuildContext context,
    GroupMeetingEntity meeting,
  ) async {
    final start = meeting.confirmedStartsAt;
    if (start == null) return;
    try {
      await DeviceCalendar.instance.showCreateEventModal(
        title: meeting.title,
        startDate: start,
        endDate: start.add(Duration(minutes: meeting.durationMinutes)),
        location: [
          meeting.place?.name,
          meeting.place?.address,
        ].nonNulls.toSet().join(', '),
        description: 'Group Meeting on Peers Unity',
      );
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.showError(context, 'Could not open your calendar.');
      }
    }
  }
}
