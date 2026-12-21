import 'package:flutter_bloc/flutter_bloc.dart';

/// What the hub itself holds: the task a reminder pointed at.
class PlannerHubCubit extends Cubit<int> {
  /// A task a reminder pointed at. It opens once, when Today has loaded.
  String? _launchTaskId;

  PlannerHubCubit({String? launchTaskId})
    : _launchTaskId = launchTaskId,
      super(0);

  String? takeLaunchTask() {
    final id = _launchTaskId;
    _launchTaskId = null;
    return id;
  }

  bool get hasLaunchTask => _launchTaskId != null;
}
