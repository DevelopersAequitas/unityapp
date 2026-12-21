import '../../features/planner_calendar/data/datasources/device_calendar_datasource.dart';
import '../../features/planner_calendar/data/datasources/planner_calendar_prefs_datasource.dart';
import '../../features/planner_calendar/data/datasources/planner_calendar_remote_datasource.dart';
import '../../features/planner_calendar/data/repositories_impl/planner_calendar_repository_impl.dart';
import '../../features/planner_calendar/domain/usecases/connect_calendar_on_first_open_usecase.dart';
import '../../features/planner_calendar/domain/usecases/connect_device_calendar_usecase.dart';
import '../../features/planner_calendar/domain/usecases/disconnect_device_calendar_usecase.dart';
import '../../features/planner_calendar/domain/usecases/get_calendar_connection_usecase.dart';
import '../../features/planner_calendar/domain/usecases/get_planner_calendar_events_usecase.dart';
import '../../features/planner_calendar/domain/usecases/open_calendar_settings_usecase.dart';
import '../../features/planner_calendar/domain/usecases/set_device_calendar_selected_usecase.dart';
import '../cache/cache_store.dart';
import '../network/dio_client.dart';

class PlannerCalendarDependencies {
  final GetPlannerCalendarEventsUseCase getEvents;
  final GetCalendarConnectionUseCase getConnection;
  final ConnectDeviceCalendarUseCase connect;
  final ConnectCalendarOnFirstOpenUseCase connectOnFirstOpen;
  final SetDeviceCalendarSelectedUseCase setSelected;
  final DisconnectDeviceCalendarUseCase disconnect;
  final OpenCalendarSettingsUseCase openSettings;

  const PlannerCalendarDependencies._({
    required this.getEvents,
    required this.getConnection,
    required this.connect,
    required this.connectOnFirstOpen,
    required this.setSelected,
    required this.disconnect,
    required this.openSettings,
  });

  factory PlannerCalendarDependencies.create(
    DioClient dioClient,
    CacheStore cacheStore,
  ) {
    final repository = PlannerCalendarRepositoryImpl(
      remote: PlannerCalendarRemoteDataSourceImpl(dioClient: dioClient),
      device: DeviceCalendarDataSourceImpl(),
      prefs: PlannerCalendarPrefsDataSourceImpl(cacheStore: cacheStore),
    );
    return PlannerCalendarDependencies._(
      getEvents: GetPlannerCalendarEventsUseCase(repository),
      getConnection: GetCalendarConnectionUseCase(repository),
      connect: ConnectDeviceCalendarUseCase(repository),
      connectOnFirstOpen: ConnectCalendarOnFirstOpenUseCase(repository),
      setSelected: SetDeviceCalendarSelectedUseCase(repository),
      disconnect: DisconnectDeviceCalendarUseCase(repository),
      openSettings: OpenCalendarSettingsUseCase(repository),
    );
  }
}
