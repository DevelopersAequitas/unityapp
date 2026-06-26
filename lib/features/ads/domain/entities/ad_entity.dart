import 'package:equatable/equatable.dart';

class AdEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final String actionUrl;

  const AdEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.actionUrl,
  });

  @override
  List<Object?> get props => [id, title, description, imageUrl, actionUrl];
}
