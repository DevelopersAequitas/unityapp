/// PaginationInfo - Holds pagination metadata from API responses
class PaginationInfo {
  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  const PaginationInfo({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  bool get hasNextPage => currentPage < lastPage;
  bool get isFirstPage => currentPage == 1;

  factory PaginationInfo.fromJson(Map<String, dynamic> json) {
    return PaginationInfo(
      currentPage: json['current_page'] ?? json['page'] ?? 1,
      perPage: json['per_page'] ?? json['limit'] ?? 20,
      total: json['total'] ?? 0,
      lastPage: json['last_page'] ?? json['total_pages'] ?? 1,
    );
  }

  /// Creates a default pagination info for empty results
  factory PaginationInfo.empty() {
    return const PaginationInfo(
      currentPage: 1,
      perPage: 20,
      total: 0,
      lastPage: 1,
    );
  }
}

/// PaginatedResponse - Wrapper for paginated API responses
class PaginatedResponse<T> {
  final List<T> items;
  final PaginationInfo pagination;
  final bool success;
  final String? message;

  const PaginatedResponse({
    required this.items,
    required this.pagination,
    required this.success,
    this.message,
  });

  bool get hasMore => pagination.hasNextPage;
  int get nextPage => pagination.currentPage + 1;
  int get totalItems => pagination.total;
}
