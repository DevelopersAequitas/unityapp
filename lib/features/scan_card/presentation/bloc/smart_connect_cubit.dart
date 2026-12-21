import 'package:flutter_bloc/flutter_bloc.dart';

enum SmartConnectMode { qr, card }

/// Which kind of scan is open. The state is null for a moment while switching,
/// so the old camera is released before the new one starts. The mode is kept
/// while scanning card after card.
class SmartConnectCubit extends Cubit<SmartConnectMode?> {
  SmartConnectCubit([SmartConnectMode initial = SmartConnectMode.qr])
    : super(initial);

  Future<void> select(SmartConnectMode mode) async {
    if (state == mode) return;
    emit(null);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!isClosed) emit(mode);
  }
}
