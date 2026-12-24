import 'package:flutter/widgets.dart';
import '../../../../../core/di/app_dependencies.dart';
import '../../../../../core/di/peers_talk_dependencies.dart';
import '../../../../group_meetings/presentation/bloc/home_group_meeting_cubit.dart';
import '../../../../peers_talk/presentation/bloc/discussion_highlight_cubit.dart';
import '../../../../peers_talk/presentation/peers_talk.dart';

/// The data behind the two cards. Home owns it, so scrolling the cards away and
/// back does not load them again.
class HomeConnect {
  static const Duration _freshFor = Duration(seconds: 30);

  /// Null where the app has no live session, as in some tests.
  final DiscussionHighlightCubit? discussion;
  final HomeGroupMeetingCubit meeting;
  DateTime? _loadedAt;

  HomeConnect._({required this.discussion, required this.meeting});

  factory HomeConnect.create(BuildContext context) {
    final session = PeersTalkEntry.sessionOf(context);
    return HomeConnect._(
      discussion: session == null
          ? null
          : createDiscussionHighlightCubit(session),
      meeting: HomeGroupMeetingCubit(AppDependencies.instance.groupMeeting),
    );
  }

  Future<void> load() async {
    _loadedAt = DateTime.now();
    await Future.wait([?discussion?.load(), meeting.load()]);
  }

  /// For coming back to Home, which can happen many times in a row.
  void loadIfOld() {
    final loadedAt = _loadedAt;
    if (loadedAt == null || DateTime.now().difference(loadedAt) > _freshFor) {
      load();
    }
  }

  void dispose() {
    discussion?.close();
    meeting.close();
  }
}
