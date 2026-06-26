import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/ads/domain/usecases/get_ads_usecase.dart';
import 'package:unity/features/ads/presentation/bloc/ads_event.dart';
import 'package:unity/features/ads/presentation/bloc/ads_state.dart';

class AdsBloc extends Bloc<AdsEvent, AdsState> {
  final GetAdsUseCase getAdsUseCase;

  AdsBloc({required this.getAdsUseCase}) : super(AdsInitial()) {
    on<FetchAdsEvent>(_onFetchAds);
  }

  Future<void> _onFetchAds(
    FetchAdsEvent event,
    Emitter<AdsState> emit,
  ) async {
    if (state is! AdsLoaded || event.forceRefresh) {
      emit(AdsLoading());
    }

    try {
      final ads = await getAdsUseCase();
      emit(AdsLoaded(ads: ads));
    } catch (e) {
      emit(AdsError(message: 'Failed to load ads: $e'));
    }
  }
}
