class CoinHistory {
  final String id;
  final String title;
  final String description;
  final int coins;
  final DateTime createdAt;
  final String type; // 'credit' or 'debit'

  CoinHistory({
    required this.id,
    required this.title,
    required this.description,
    required this.coins,
    required this.createdAt,
    required this.type,
  });
}
