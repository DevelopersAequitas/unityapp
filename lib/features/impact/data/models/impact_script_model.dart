import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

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
    final payload = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    return ImpactScriptModel(
      success: json['success'] ?? true,
      message: json['message']?.toString() ?? '',
      data: ImpactScriptData.fromJson(payload),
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
    final userMap = (json['user'] is Map<String, dynamic>)
        ? json['user'] as Map<String, dynamic>
        : ((json['member'] is Map<String, dynamic>)
            ? json['member'] as Map<String, dynamic>
            : json);

    final periodMap = (json['period'] is Map<String, dynamic>)
        ? json['period'] as Map<String, dynamic>
        : json;

    final summaryMap = (json['summary'] is Map<String, dynamic>)
        ? json['summary'] as Map<String, dynamic>
        : ((json['impact_summary'] is Map<String, dynamic>)
            ? json['impact_summary'] as Map<String, dynamic>
            : json);

    final checklistRaw = json['checklist_items'] ?? json['checklistItems'] ?? json['items'] ?? json['checklists'];
    final checklistList = (checklistRaw is List)
        ? checklistRaw.map((e) => ImpactChecklistItem.fromJson(e is Map<String, dynamic> ? e : {})).toList()
        : <ImpactChecklistItem>[];

    final dealsMap = (json['business_deals_this_month'] is Map<String, dynamic>)
        ? json['business_deals_this_month'] as Map<String, dynamic>
        : ((json['businessDealsThisMonth'] is Map<String, dynamic>)
            ? json['businessDealsThisMonth'] as Map<String, dynamic>
            : ((json['business_deals'] is Map<String, dynamic>)
                ? json['business_deals'] as Map<String, dynamic>
                : json));

    final formMap = (json['form_fields'] is Map<String, dynamic>)
        ? json['form_fields'] as Map<String, dynamic>
        : ((json['formFields'] is Map<String, dynamic>)
            ? json['formFields'] as Map<String, dynamic>
            : json);

    final scriptMap = (json['script'] is Map<String, dynamic>)
        ? json['script'] as Map<String, dynamic>
        : ((json['script_content'] is Map<String, dynamic>)
            ? json['script_content'] as Map<String, dynamic>
            : json);

    return ImpactScriptData(
      user: ImpactScriptUser.fromJson(userMap),
      period: ImpactScriptPeriod.fromJson(periodMap),
      summary: ImpactScriptSummary.fromJson(summaryMap),
      checklistItems: checklistList,
      businessDealsThisMonth: ImpactBusinessDeals.fromJson(dealsMap),
      formFields: ImpactFormFields.fromJson(formMap),
      script: ImpactScriptContent.fromJson(scriptMap),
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
      userId: json['user_id']?.toString() ?? json['id']?.toString() ?? json['userId']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? json['name']?.toString() ?? json['full_name']?.toString() ?? json['displayName']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? json['company_name']?.toString() ?? json['company']?.toString() ?? json['business']?.toString(),
      category: json['category']?.toString() ?? json['business_type']?.toString(),
      profilePhotoUrl: json['profile_photo_url']?.toString() ?? json['profile_photo']?.toString() ?? json['avatar']?.toString(),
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
    final now = DateTime.now();
    final lastMonthDate = DateTime(now.year, now.month - 1);

    String m = json['month']?.toString() ?? json['month_name']?.toString() ?? '';
    if (m.trim().isEmpty) {
      m = DateFormat('MMMM').format(lastMonthDate);
    }

    int y = (json['year'] as num?)?.toInt() ?? int.tryParse(json['year']?.toString() ?? '') ?? 0;
    if (y <= 0) {
      y = lastMonthDate.year;
    }

    int lives = (json['total_lives_impacted_this_month'] as num?)?.toInt() ??
        (json['total_lives_impacted'] as num?)?.toInt() ??
        (json['total_impacts'] as num?)?.toInt() ??
        0;

    return ImpactScriptPeriod(
      month: m,
      year: y,
      totalLivesImpacted: lives,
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
      monthlyLivesImpacted: (json['total_lives_impacted_this_month'] as num?)?.toInt() ??
          (json['monthly_lives_impacted'] as num?)?.toInt() ??
          (json['monthly_impact'] as num?)?.toInt() ??
          0,
      monthlyBusinessDone: (json['total_business_done_with_peers_this_month'] as num?)?.toDouble() ??
          (json['monthly_business_done'] as num?)?.toDouble() ??
          (json['monthly_business'] as num?)?.toDouble() ??
          0.0,
      lifetimeLivesImpacted: (json['lifetime_total_lives_impacted'] as num?)?.toInt() ??
          (json['lifetime_lives_impacted'] as num?)?.toInt() ??
          (json['lifetime_impact'] as num?)?.toInt() ??
          0,
      lifetimeBusinessDone: (json['lifetime_total_business_done_with_peers'] as num?)?.toDouble() ??
          (json['lifetime_business_done'] as num?)?.toDouble() ??
          (json['lifetime_business'] as num?)?.toDouble() ??
          0.0,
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
    final itemsRaw = json['related_items'] ?? json['relatedItems'] ?? json['items'];
    final parsedItems = (itemsRaw is List)
        ? itemsRaw.map((e) => ImpactRelatedItem.fromJson(e is Map<String, dynamic> ? e : {})).toList()
        : <ImpactRelatedItem>[];

    int parsedCount = (json['count'] as num?)?.toInt() ?? 0;
    if (parsedCount == 0 && parsedItems.isNotEmpty) {
      parsedCount = parsedItems.length;
    }

    String text = json['display_text']?.toString() ?? json['displayText']?.toString() ?? json['text']?.toString() ?? '';
    if (text.trim().isEmpty && parsedItems.isNotEmpty) {
      final names = parsedItems.map((e) => e.displayText ?? e.peerName).whereType<String>().where((n) => n.trim().isNotEmpty).toList();
      if (names.isNotEmpty) {
        text = names.join(', ');
      }
    }

    return ImpactChecklistItem(
      key: json['key']?.toString() ?? json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? json['title']?.toString() ?? json['name']?.toString() ?? '',
      count: parsedCount,
      displayText: text,
      isAvailable: json['is_available'] == true || json['isAvailable'] == true || parsedCount > 0,
      relatedItems: parsedItems,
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
      displayText: json['display_text']?.toString() ?? json['displayText']?.toString(),
      peerName: json['peer_name']?.toString() ?? json['display_name']?.toString() ?? json['name']?.toString(),
      date: json['date']?.toString() ?? json['meeting_date']?.toString() ?? json['created_at']?.toString(),
      connectedWithName: json['connected_with_name']?.toString() ?? json['connected_with']?.toString(),
      peerOneName: json['peer_one_name']?.toString(),
      peerTwoName: json['peer_two_name']?.toString(),
      area: json['area']?.toString() ?? json['topic']?.toString(),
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
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? (json['amount'] as num?)?.toDouble() ?? 0.0,
      dealsCount: (json['deals_count'] as num?)?.toInt() ?? (json['count'] as num?)?.toInt() ?? 0,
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
      meaningfulProgress: json['meaningful_progress_this_month']?.toString() ?? json['meaningfulProgress']?.toString(),
      goalForNextMonth: json['goal_for_next_month']?.toString() ?? json['goalForNextMonth']?.toString(),
      story: json['experience_or_story_optional']?.toString() ?? json['story']?.toString(),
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
    final itemsRaw = json['checklist_items'] ?? json['checklistItems'] ?? json['items'];
    final itemsList = (itemsRaw is List)
        ? itemsRaw.map((e) => ImpactChecklistItem.fromJson(e is Map<String, dynamic> ? e : {})).toList()
        : <ImpactChecklistItem>[];

    return ImpactScriptContent(
      greeting: json['greeting_text']?.toString() ?? json['greeting']?.toString() ?? '',
      introduction: json['introduction_text']?.toString() ?? json['introduction']?.toString() ?? '',
      monthlyImpact: json['monthly_lives_impacted_text']?.toString() ?? json['monthly_impact_text']?.toString() ?? '',
      monthlyBusiness: json['monthly_business_done_text']?.toString() ?? json['monthly_business_text']?.toString() ?? '',
      lifetimeImpact: json['lifetime_impact_text']?.toString() ?? json['lifetime_lives_impacted_text']?.toString() ?? '',
      businessDeals: json['business_deals_text']?.toString() ?? json['business_text']?.toString() ?? '',
      closing: json['closing_text']?.toString() ?? json['closing']?.toString() ?? '',
      checklistItems: itemsList,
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
