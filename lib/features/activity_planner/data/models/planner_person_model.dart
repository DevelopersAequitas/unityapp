import '../../domain/entities/planner_person_entity.dart';

class PlannerPersonModel {
  final String id;
  final String name;
  final String? company;
  final String? photoUrl;
  final String? phone;

  const PlannerPersonModel({
    required this.id,
    required this.name,
    this.company,
    this.photoUrl,
    this.phone,
  });

  factory PlannerPersonModel.fromJson(Map<String, dynamic> json) {
    return PlannerPersonModel(
      id: (json['id'] ?? json['user_id'] ?? '').toString(),
      name: (json['name'] ?? json['display_name'] ?? '').toString(),
      company: json['company']?.toString(),
      photoUrl: (json['photo_url'] ?? json['profile_photo_url'])?.toString(),
      phone: json['phone']?.toString(),
    );
  }

  PlannerPersonEntity toEntity() => PlannerPersonEntity(
    id: id,
    name: name,
    company: company,
    photoUrl: photoUrl,
    phone: phone,
  );
}
