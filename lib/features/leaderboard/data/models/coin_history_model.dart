import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';

class CoinHistoryModel extends CoinHistory {
  CoinHistoryModel({
    required super.id,
    required super.title,
    required super.description,
    required super.coins,
    required super.createdAt,
    required super.type,
  });

  factory CoinHistoryModel.fromJson(Map<String, dynamic> json) {
    return CoinHistoryModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? 'Coin Reward',
      description: json['description'] ?? '',
      coins: json['coins'] is int ? json['coins'] : int.tryParse(json['coins']?.toString() ?? '0') ?? 0,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      type: json['type'] ?? 'credit',
    );
  }
}
