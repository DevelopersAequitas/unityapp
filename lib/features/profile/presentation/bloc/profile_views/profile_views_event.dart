abstract class ProfileViewsEvent {
  const ProfileViewsEvent();
}

class LoadProfileViewsEvent extends ProfileViewsEvent {
  final bool isRefresh;
  const LoadProfileViewsEvent({this.isRefresh = false});
}

class LoadMoreProfileViewsEvent extends ProfileViewsEvent {
  const LoadMoreProfileViewsEvent();
}

class FilterProfileViewsEvent extends ProfileViewsEvent {
  final String? filter;
  final String? searchQuery;

  const FilterProfileViewsEvent({
    this.filter,
    this.searchQuery,
  });
}
