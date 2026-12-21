import 'package:equatable/equatable.dart';

/// One progress record. Automatic records come from Peers deals and
/// referrals, manual ones are typed by the member.
class PlannerCheckInEntity extends Equatable {
  final String id;
  final String goalId;
  final String? goalName;
  final DateTime date;
  final double value;
  final String? reference;
  final String? note;
  final bool isAutomatic;

  const PlannerCheckInEntity({
    required this.id,
    required this.goalId,
    required this.date,
    required this.value,
    this.goalName,
    this.reference,
    this.note,
    this.isAutomatic = false,
  });

  @override
  List<Object?> get props => [
    id,
    goalId,
    goalName,
    date,
    value,
    reference,
    note,
    isAutomatic,
  ];
}

/// A Peers deal that looks like a manual entry. The owner decides.
class PlannerPossibleMatch extends Equatable {
  final String dealId;
  final String label;

  const PlannerPossibleMatch({required this.dealId, required this.label});

  @override
  List<Object?> get props => [dealId, label];
}

class PlannerCheckInResult extends Equatable {
  final PlannerCheckInEntity checkIn;
  final PlannerPossibleMatch? possibleMatch;

  const PlannerCheckInResult({required this.checkIn, this.possibleMatch});

  @override
  List<Object?> get props => [checkIn, possibleMatch];
}

class PlannerCheckInPageEntity extends Equatable {
  final List<PlannerCheckInEntity> items;
  final int page;
  final bool hasMore;

  const PlannerCheckInPageEntity({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore];
}
