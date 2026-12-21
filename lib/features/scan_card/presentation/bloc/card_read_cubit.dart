import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/scanned_card.dart';
import '../../domain/usecases/read_card_photo_usecase.dart';
import '../utils/card_read_failure.dart';

enum CardReadStatus { idle, reading, empty, failed }

class CardReadState extends Equatable {
  final CardReadStatus status;

  /// Why a read failed, when [status] is `failed`.
  final CardReadFailure? failure;

  const CardReadState([this.status = CardReadStatus.idle, this.failure]);

  @override
  List<Object?> get props => [status, failure];
}

/// Reads one photo at a time. It returns the draft and leaves it to the screen
/// to open the review. An empty or failed read is a state to recover from,
/// with the photo still on the phone to retry.
class CardReadCubit extends Cubit<CardReadState> {
  final ReadCardPhotoUseCase _read;

  CardReadCubit(this._read) : super(const CardReadState());

  /// The draft read from [path], or null if nothing useful was found.
  Future<ScannedCard?> read(String path) async {
    if (state.status == CardReadStatus.reading) return null;
    emit(const CardReadState(CardReadStatus.reading));
    try {
      final card = await _read(path);
      if (isClosed) return null;
      if (card.isEmpty) {
        emit(const CardReadState(CardReadStatus.empty));
        return null;
      }
      emit(const CardReadState());
      return card;
    } catch (e) {
      if (!isClosed) {
        emit(CardReadState(CardReadStatus.failed, CardReadFailure.from(e)));
      }
      return null;
    }
  }

  void reset() => emit(const CardReadState());
}
