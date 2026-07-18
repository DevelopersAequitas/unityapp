import 'submitted_impact.dart';

class MyImpactsResponse {
  final List<SubmittedImpact> items;
  final int totalLifeImpacted;
  final Map<String, dynamic> pagination;

  const MyImpactsResponse({
    required this.items,
    required this.totalLifeImpacted,
    required this.pagination,
  });
}
