import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/help_support_entity.dart';
import '../../domain/usecases/get_help_support_usecase.dart';

enum HelpSupportStatus { loading, success, error }

class HelpSupportState extends Equatable {
  const HelpSupportState({
    this.status = HelpSupportStatus.loading,
    this.details,
  });

  final HelpSupportStatus status;
  final HelpSupportEntity? details;

  @override
  List<Object?> get props => [status, details];
}

class HelpSupportCubit extends Cubit<HelpSupportState> {
  HelpSupportCubit(this._getHelpSupport) : super(const HelpSupportState());
  final GetHelpSupportUseCase _getHelpSupport;

  Future<void> load() async {
    // What is already on screen stays there while it refreshes.
    final shown = state.details;
    if (shown == null) emit(const HelpSupportState());
    try {
      final details = await _getHelpSupport();
      if (isClosed) return;
      emit(
        HelpSupportState(status: HelpSupportStatus.success, details: details),
      );
    } catch (_) {
      if (isClosed) return;
      emit(HelpSupportState(status: HelpSupportStatus.error, details: shown));
    }
  }
}
