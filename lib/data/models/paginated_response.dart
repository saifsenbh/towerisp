class PaginatedResponse<T> {
  final int total;
  final int page;
  final int pageSize;
  final List<T> items;

  const PaginatedResponse({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.items,
  });

  bool get hasMore => (page * pageSize) < total;

  factory PaginatedResponse.fromJson(
      Map<String, dynamic> json,
      T Function(Map<String, dynamic>) fromJsonT,
      ) {
    final rawItems = (json['items'] as List<dynamic>? ?? []);
    return PaginatedResponse<T>(
      total: (json['total'] as num).toInt(),
      page: (json['page'] as num).toInt(),
      pageSize: (json['pageSize'] as num).toInt(),
      items: rawItems
          .map((e) => fromJsonT(e as Map<String, dynamic>))
          .toList(),
    );
  }
}