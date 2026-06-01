import 'dart:io';
import 'package:equatable/equatable.dart';

abstract class P2PMeetingEvent extends Equatable {
  const P2PMeetingEvent();

  @override
  List<Object?> get props => [];
}

class ResetP2PMeetingFormEvent extends P2PMeetingEvent {
  const ResetP2PMeetingFormEvent();
}

class FetchP2PMeetingsEvent extends P2PMeetingEvent {
  final String filter;
  final bool isRefresh;

  const FetchP2PMeetingsEvent({
    required this.filter,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [filter, isRefresh];
}

class UploadP2PMeetingMediaEvent extends P2PMeetingEvent {
  final File file;

  const UploadP2PMeetingMediaEvent(this.file);

  @override
  List<Object?> get props => [file];
}

class SubmitP2PMeetingEvent extends P2PMeetingEvent {
  final String peerUserId;
  final String peerUserName;
  final DateTime meetingDate;
  final String meetingPlace;
  final String remarks;
  final List<String>? mediaFileIds;
  final File? creativeImage;

  const SubmitP2PMeetingEvent({
    required this.peerUserId,
    required this.peerUserName,
    required this.meetingDate,
    required this.meetingPlace,
    required this.remarks,
    this.mediaFileIds,
    this.creativeImage,
  });

  @override
  List<Object?> get props => [
        peerUserId,
        peerUserName,
        meetingDate,
        meetingPlace,
        remarks,
        mediaFileIds,
        creativeImage,
      ];
}
