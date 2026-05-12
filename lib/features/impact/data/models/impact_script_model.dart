import 'package:equatable/equatable.dart';

class ImpactScriptModel extends Equatable {
  final bool success;
  final String message;
  final ImpactScriptData data;

  const ImpactScriptModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory ImpactScriptModel.fromJson(Map<String, dynamic> json) {
    return ImpactScriptModel(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: ImpactScriptData.fromJson(json['data'] ?? {}),
    );
  }

  @override
  List<Object?> get props => [success, message, data];
}

class ImpactScriptData extends Equatable {
  final ImpactScriptUser user;
  final ImpactScriptPeriod period;
  final ImpactScriptSummary summary;
  final List<ImpactChecklistItem> checklistItems;
  final ImpactBusinessDeals businessDealsThisMonth;
  final ImpactFormFields formFields;
  final ImpactScriptContent script;

  const ImpactScriptData({
    required this.user,
    required this.period,
    required this.summary,
    required this.checklistItems,
    required this.businessDealsThisMonth,
    required this.formFields,
    required this.script,
  });

  factory ImpactScriptData.fromJson(Map<String, dynamic> json) {
    return ImpactScriptData(
      user: ImpactScriptUser.fromJson(json['user'] ?? {}),
      period: ImpactScriptPeriod.fromJson(json['period'] ?? {}),
      summary: ImpactScriptSummary.fromJson(json['summary'] ?? {}),
      checklistItems: (json['checklist_items'] as List?)
              ?.map((e) => ImpactChecklistItem.fromJson(e))
              .toList() ??
          [],
      businessDealsThisMonth:
          ImpactBusinessDeals.fromJson(json['business_deals_this_month'] ?? {}),
      formFields: ImpactFormFields.fromJson(json['form_fields'] ?? {}),
      script: ImpactScriptContent.fromJson(json['script'] ?? {}),
    );
  }

  @override
  List<Object?> get props => [
        user,
        period,
        summary,
        checklistItems,
        businessDealsThisMonth,
        formFields,
        script,
      ];
}

class ImpactScriptUser extends Equatable {
  final String userId;
  final String displayName;
  final String? businessName;
  final String? category;
  final String? profilePhotoUrl;

  const ImpactScriptUser({
    required this.userId,
    required this.displayName,
    this.businessName,
    this.category,
    this.profilePhotoUrl,
  });

  factory ImpactScriptUser.fromJson(Map<String, dynamic> json) {
    return ImpactScriptUser(
      userId: json['user_id'] ?? '',
      displayName: json['display_name'] ?? '',
      businessName: json['business_name'] ?? json['company_name'],
      category: json['category'],
      profilePhotoUrl: json['profile_photo_url'],
    );
  }

  @override
  List<Object?> get props => [userId, displayName, businessName, category, profilePhotoUrl];
}

class ImpactScriptPeriod extends Equatable {
  final String month;
  final int year;
  final int totalLivesImpacted;

  const ImpactScriptPeriod({
    required this.month,
    required this.year,
    required this.totalLivesImpacted,
  });

  factory ImpactScriptPeriod.fromJson(Map<String, dynamic> json) {
    return ImpactScriptPeriod(
      month: json['month'] ?? '',
      year: json['year'] ?? 0,
      totalLivesImpacted: json['total_lives_impacted_this_month'] ?? 0,
    );
  }

  @override
  List<Object?> get props => [month, year, totalLivesImpacted];
}

class ImpactScriptSummary extends Equatable {
  final int monthlyLivesImpacted;
  final double monthlyBusinessDone;
  final int lifetimeLivesImpacted;
  final double lifetimeBusinessDone;

  const ImpactScriptSummary({
    required this.monthlyLivesImpacted,
    required this.monthlyBusinessDone,
    required this.lifetimeLivesImpacted,
    required this.lifetimeBusinessDone,
  });

  factory ImpactScriptSummary.fromJson(Map<String, dynamic> json) {
    return ImpactScriptSummary(
      monthlyLivesImpacted: json['total_lives_impacted_this_month'] ?? 0,
      monthlyBusinessDone: (json['total_business_done_with_peers_this_month'] ?? 0).toDouble(),
      lifetimeLivesImpacted: json['lifetime_total_lives_impacted'] ?? 0,
      lifetimeBusinessDone: (json['lifetime_total_business_done_with_peers'] ?? 0).toDouble(),
    );
  }

  @override
  List<Object?> get props => [
        monthlyLivesImpacted,
        monthlyBusinessDone,
        lifetimeLivesImpacted,
        lifetimeBusinessDone,
      ];
}

class ImpactChecklistItem extends Equatable {
  final String key;
  final String label;
  final int count;
  final String displayText;
  final bool isAvailable;
  final List<ImpactRelatedItem> relatedItems;

  const ImpactChecklistItem({
    required this.key,
    required this.label,
    required this.count,
    required this.displayText,
    required this.isAvailable,
    required this.relatedItems,
  });

  factory ImpactChecklistItem.fromJson(Map<String, dynamic> json) {
    return ImpactChecklistItem(
      key: json['key'] ?? '',
      label: json['label'] ?? '',
      count: json['count'] ?? 0,
      displayText: json['display_text'] ?? '',
      isAvailable: json['is_available'] ?? false,
      relatedItems: (json['related_items'] as List?)
              ?.map((e) => ImpactRelatedItem.fromJson(e))
              .toList() ??
          [],
    );
  }

  @override
  List<Object?> get props => [key, label, count, displayText, isAvailable, relatedItems];
}

class ImpactRelatedItem extends Equatable {
  final String? displayText;
  final String? peerName;
  final String? date;
  final String? connectedWithName;
  final String? peerOneName;
  final String? peerTwoName;
  final String? area;

  const ImpactRelatedItem({
    this.displayText,
    this.peerName,
    this.date,
    this.connectedWithName,
    this.peerOneName,
    this.peerTwoName,
    this.area,
  });

  factory ImpactRelatedItem.fromJson(Map<String, dynamic> json) {
    return ImpactRelatedItem(
      displayText: json['display_text'],
      peerName: json['peer_name'],
      date: json['date'] ?? json['meeting_date'],
      connectedWithName: json['connected_with_name'],
      peerOneName: json['peer_one_name'],
      peerTwoName: json['peer_two_name'],
      area: json['area'],
    );
  }

  @override
  List<Object?> get props => [
        displayText,
        peerName,
        date,
        connectedWithName,
        peerOneName,
        peerTwoName,
        area,
      ];
}

class ImpactBusinessDeals extends Equatable {
  final double totalAmount;
  final int dealsCount;

  const ImpactBusinessDeals({
    required this.totalAmount,
    required this.dealsCount,
  });

  factory ImpactBusinessDeals.fromJson(Map<String, dynamic> json) {
    return ImpactBusinessDeals(
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
      dealsCount: json['deals_count'] ?? 0,
    );
  }

  @override
  List<Object?> get props => [totalAmount, dealsCount];
}

class ImpactFormFields extends Equatable {
  final String? meaningfulProgress;
  final String? goalForNextMonth;
  final String? story;

  const ImpactFormFields({
    this.meaningfulProgress,
    this.goalForNextMonth,
    this.story,
  });

  factory ImpactFormFields.fromJson(Map<String, dynamic> json) {
    return ImpactFormFields(
      meaningfulProgress: json['meaningful_progress_this_month'],
      goalForNextMonth: json['goal_for_next_month'],
      story: json['experience_or_story_optional'],
    );
  }

  @override
  List<Object?> get props => [meaningfulProgress, goalForNextMonth, story];
}

class ImpactScriptContent extends Equatable {
  final String greeting;
  final String introduction;
  final String monthlyImpact;
  final String monthlyBusiness;
  final String lifetimeImpact;
  final String businessDeals;
  final String closing;
  final List<ImpactChecklistItem> checklistItems;

  const ImpactScriptContent({
    required this.greeting,
    required this.introduction,
    required this.monthlyImpact,
    required this.monthlyBusiness,
    required this.lifetimeImpact,
    required this.businessDeals,
    required this.closing,
    required this.checklistItems,
  });

  factory ImpactScriptContent.fromJson(Map<String, dynamic> json) {
    return ImpactScriptContent(
      greeting: json['greeting_text'] ?? '',
      introduction: json['introduction_text'] ?? '',
      monthlyImpact: json['monthly_lives_impacted_text'] ?? '',
      monthlyBusiness: json['monthly_business_done_text'] ?? '',
      lifetimeImpact: json['lifetime_impact_text'] ?? '',
      businessDeals: json['business_deals_text'] ?? '',
      closing: json['closing_text'] ?? '',
      checklistItems: (json['checklist_items'] as List?)
              ?.map((e) => ImpactChecklistItem.fromJson(e))
              .toList() ??
          [],
    );
  }

  @override
  List<Object?> get props => [
        greeting,
        introduction,
        monthlyImpact,
        monthlyBusiness,
        lifetimeImpact,
        businessDeals,
        closing,
        checklistItems,
      ];
}
