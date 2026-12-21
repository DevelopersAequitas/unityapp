import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/cache_store.dart';

/// Stores the member's calendar choices on the device. They live in the
/// session box, which the app clears on logout.
abstract class PlannerCalendarPrefsDataSource {
  Future<bool> isEnabled();

  Future<void> setEnabled(bool value);

  /// True once the member has been offered the phone calendar.
  Future<bool> wasAsked();

  Future<void> setAsked();

  /// Null means the member has never chosen, so defaults apply.
  Future<List<String>?> selectedIds();

  Future<void> setSelectedIds(List<String> ids);
}

class PlannerCalendarPrefsDataSourceImpl
    implements PlannerCalendarPrefsDataSource {
  final CacheStore cacheStore;

  const PlannerCalendarPrefsDataSourceImpl({required this.cacheStore});

  @override
  Future<bool> isEnabled() async {
    final value = await cacheStore.get<dynamic>(
      AppCacheBoxes.sessionBox,
      AppCacheKeys.plannerCalendarEnabled,
    );
    return value == true;
  }

  @override
  Future<void> setEnabled(bool value) => cacheStore.set(
    AppCacheBoxes.sessionBox,
    AppCacheKeys.plannerCalendarEnabled,
    value,
  );

  @override
  Future<bool> wasAsked() async {
    final value = await cacheStore.get<dynamic>(
      AppCacheBoxes.sessionBox,
      AppCacheKeys.plannerCalendarAsked,
    );
    return value == true;
  }

  @override
  Future<void> setAsked() => cacheStore.set(
    AppCacheBoxes.sessionBox,
    AppCacheKeys.plannerCalendarAsked,
    true,
  );

  @override
  Future<List<String>?> selectedIds() async {
    final value = await cacheStore.get<dynamic>(
      AppCacheBoxes.sessionBox,
      AppCacheKeys.plannerCalendarSelected,
    );
    if (value is! List) return null;
    return value.map((e) => e.toString()).toList();
  }

  @override
  Future<void> setSelectedIds(List<String> ids) => cacheStore.set(
    AppCacheBoxes.sessionBox,
    AppCacheKeys.plannerCalendarSelected,
    ids,
  );
}
