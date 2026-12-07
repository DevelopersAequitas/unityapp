class LeadershipNominationModel {
  final String id;
  final String userId;
  final String campaignId;
  final String campaignName;
  final String scopeId;
  final String scopeName;
  final String applicationNumber;
  final String fullName;
  final String appliedRoleName;
  final String company;
  final String designation;
  final String photoUrl;
  final String bio;
  final String visionStatement;
  final String status;
  final bool isApproved;
  final bool isMine;
  final bool hasVoted;
  final int votesCount;
  final String creativeUrl;
  final String creativeDownloadUrl;
  final String votingLink;
  final String form2Status;
  final bool form2Submitted;
  final String form2Link;
  final String submittedAt;
  final String rejectionReason;
  final String shareMessage;
  final String category;
  final int impactScore;

  const LeadershipNominationModel({
    required this.id,
    this.userId = '',
    this.campaignId = '',
    this.campaignName = '',
    this.scopeId = '',
    this.scopeName = '',
    this.applicationNumber = '',
    required this.fullName,
    this.appliedRoleName = '',
    this.company = '',
    this.designation = '',
    this.photoUrl = '',
    this.bio = '',
    this.visionStatement = '',
    this.status = 'submitted',
    this.isApproved = false,
    this.isMine = false,
    this.hasVoted = false,
    this.votesCount = 0,
    this.creativeUrl = '',
    this.creativeDownloadUrl = '',
    this.votingLink = '',
    this.form2Status = '',
    this.form2Submitted = false,
    this.form2Link = '',
    this.submittedAt = '',
    this.rejectionReason = '',
    this.shareMessage = '',
    this.category = '',
    this.impactScore = 0,
  });

  factory LeadershipNominationModel.fromJson(Map<String, dynamic> json) {
    return LeadershipNominationModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['peer_id'] ?? '').toString(),
      campaignId: (json['campaign_id'] ?? '').toString(),
      campaignName: (json['campaign_name'] ?? '').toString(),
      scopeId: (json['scope_id'] ?? '').toString(),
      scopeName: (json['scope_name'] ?? '').toString(),
      applicationNumber: (json['application_number'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      appliedRoleName: (json['applied_role_name'] ?? '').toString(),
      company: (json['company'] ?? json['company_name'] ?? '').toString(),
      designation: (json['designation'] ?? '').toString(),
      photoUrl: (json['photo_url'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      visionStatement: (json['vision_statement'] ?? '').toString(),
      status: (json['status'] ?? 'submitted').toString(),
      isApproved: json['is_approved'] == true ||
          json['is_winner'] == true ||
          const {'approved', 'shortlisted', 'winner'}
              .contains((json['status'] ?? '').toString().toLowerCase()),
      isMine: json['is_mine'] == true,
      hasVoted: json['has_voted'] == true,
      votesCount: int.tryParse((json['votes_count'] ?? 0).toString()) ?? 0,
      creativeUrl: ((json['creative_url'] ?? '').toString().isNotEmpty
              ? json['creative_url']
              : (json['winner_creative_url'] ?? ''))
          .toString(),
      creativeDownloadUrl: (json['creative_download_url'] ?? '').toString(),
      votingLink: (json['voting_link'] ?? '').toString(),
      form2Status: (json['form_2_status'] ?? '').toString(),
      form2Submitted: json['form_2_submitted'] == true,
      form2Link: (json['form_2_link'] ?? '').toString(),
      submittedAt: (json['submitted_at'] ?? '').toString(),
      rejectionReason: (json['rejection_reason'] ??
              json['reason'] ??
              json['admin_remarks'] ??
              json['remarks'] ??
              '')
          .toString(),
      shareMessage: (json['share_message'] ?? '').toString(),
      category: (json['category'] ?? json['industry'] ?? '').toString(),
      impactScore: int.tryParse((json['impact_score'] ?? json['life_impact_score'] ?? 0).toString()) ?? 0,
    );
  }

  LeadershipNominationModel copyWith({
    bool? hasVoted,
    int? votesCount,
    bool? form2Submitted,
  }) {
    return LeadershipNominationModel(
      id: id,
      campaignId: campaignId,
      campaignName: campaignName,
      scopeId: scopeId,
      scopeName: scopeName,
      applicationNumber: applicationNumber,
      fullName: fullName,
      appliedRoleName: appliedRoleName,
      company: company,
      designation: designation,
      photoUrl: photoUrl,
      bio: bio,
      visionStatement: visionStatement,
      status: status,
      isApproved: isApproved,
      isMine: isMine,
      hasVoted: hasVoted ?? this.hasVoted,
      votesCount: votesCount ?? this.votesCount,
      creativeUrl: creativeUrl,
      creativeDownloadUrl: creativeDownloadUrl,
      votingLink: votingLink,
      form2Status: form2Status,
      form2Submitted: form2Submitted ?? this.form2Submitted,
      form2Link: form2Link,
      submittedAt: submittedAt,
    );
  }
}

class LeadershipCampaignModel {
  final String id;
  final String name;
  final String description;
  final Map<String, dynamic> raw;

  const LeadershipCampaignModel({
    required this.id,
    required this.name,
    this.description = '',
    this.raw = const {},
  });

  factory LeadershipCampaignModel.fromJson(Map<String, dynamic> json) {
    return LeadershipCampaignModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? 'Leadership Selection').toString(),
      description: (json['description'] ?? '').toString(),
      raw: json,
    );
  }
}

class LeadershipFeedData {
  final String linkMode;
  final List<LeadershipNominationModel> myNominations;
  final List<LeadershipNominationModel> approvedNominations;
  final List<LeadershipCampaignModel> campaigns;

  const LeadershipFeedData({
    this.linkMode = 'website',
    this.myNominations = const [],
    this.approvedNominations = const [],
    this.campaigns = const [],
  });

  factory LeadershipFeedData.fromJson(Map<String, dynamic> json) {
    final myRaw = (json['my_nominations'] as List?) ?? const [];
    final approvedRaw = (json['approved_nominations'] as List?) ?? const [];
    final campaignsRaw = (json['campaigns'] as List?) ?? const [];
    return LeadershipFeedData(
      linkMode: (json['link_mode'] ?? 'website').toString(),
      myNominations: myRaw
          .whereType<Map>()
          .map((e) => LeadershipNominationModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      approvedNominations: approvedRaw
          .whereType<Map>()
          .map((e) => LeadershipNominationModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      campaigns: campaignsRaw
          .whereType<Map>()
          .map((e) => LeadershipCampaignModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class LeadershipVoterModel {
  final String voterUserId;
  final String voterName;
  final String voterEmail;
  final String voterCity;
  final String voterCompany;
  final String voterPhotoUrl;
  final String supportReason;
  final String votedAt;

  const LeadershipVoterModel({
    this.voterUserId = '',
    required this.voterName,
    this.voterEmail = '',
    this.voterCity = '',
    this.voterCompany = '',
    this.voterPhotoUrl = '',
    this.supportReason = '',
    this.votedAt = '',
  });

  factory LeadershipVoterModel.fromJson(Map<String, dynamic> json) {
    return LeadershipVoterModel(
      voterUserId: (json['voter_user_id'] ?? json['user_id'] ?? '').toString(),
      voterName: (json['voter_name'] ?? 'Member').toString(),
      voterEmail: (json['voter_email'] ?? '').toString(),
      voterCity: (json['voter_city'] ?? '').toString(),
      voterCompany: (json['voter_company'] ?? '').toString(),
      voterPhotoUrl: (json['voter_photo_url'] ?? json['photo_url'] ?? json['avatar_url'] ?? '').toString(),
      supportReason: (json['support_reason'] ?? '').toString(),
      votedAt: (json['voted_at'] ?? '').toString(),
    );
  }
}

class LeadershipTrackerData {
  final LeadershipNominationModel nomination;
  final int totalVotes;
  final List<LeadershipVoterModel> voters;

  const LeadershipTrackerData({
    required this.nomination,
    required this.totalVotes,
    required this.voters,
  });

  factory LeadershipTrackerData.fromJson(Map<String, dynamic> json) {
    final nomMap = json['nomination'] is Map
        ? Map<String, dynamic>.from(json['nomination'] as Map)
        : <String, dynamic>{};
    final votersRaw = (json['voters'] as List?) ?? const [];
    return LeadershipTrackerData(
      nomination: LeadershipNominationModel.fromJson(nomMap),
      totalVotes: int.tryParse((json['total_votes'] ?? 0).toString()) ?? 0,
      voters: votersRaw
          .whereType<Map>()
          .map((e) => LeadershipVoterModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class LeadershipVoteResult {
  final bool success;
  final bool alreadyVoted;
  final String message;
  final String? voteReference;

  const LeadershipVoteResult({
    required this.success,
    this.alreadyVoted = false,
    required this.message,
    this.voteReference,
  });
}

class LeadershipWinnerHistoryItem {
  final String nominationId;
  final String userId;
  final String applicationNumber;
  final String candidateName;
  final String profilePhotoUrl;
  final String businessName;
  final String designation;
  final String appliedRoleName;
  final String scopeName;
  final String campaignName;
  final int campaignYear;
  final int votesCount;
  final String creativeUrl;
  final String declaredAt;
  final String status;
  final String remarks;

  const LeadershipWinnerHistoryItem({
    required this.nominationId,
    this.userId = '',
    this.applicationNumber = '',
    required this.candidateName,
    this.profilePhotoUrl = '',
    this.businessName = '',
    this.designation = '',
    this.appliedRoleName = '',
    this.scopeName = '',
    this.campaignName = '',
    this.campaignYear = 0,
    this.votesCount = 0,
    this.creativeUrl = '',
    this.declaredAt = '',
    this.status = 'winner',
    this.remarks = '',
  });

  factory LeadershipWinnerHistoryItem.fromJson(Map<String, dynamic> json) {
    return LeadershipWinnerHistoryItem(
      nominationId: (json['nomination_id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      applicationNumber: (json['application_number'] ?? '').toString(),
      candidateName: (json['candidate_name'] ?? 'Leader').toString(),
      profilePhotoUrl: (json['profile_photo_url'] ?? '').toString(),
      businessName: (json['business_name'] ?? '').toString(),
      designation: (json['designation'] ?? '').toString(),
      appliedRoleName: (json['applied_role_name'] ?? '').toString(),
      scopeName: (json['scope_name'] ?? json['city'] ?? '').toString(),
      campaignName: (json['campaign_name'] ?? '').toString(),
      campaignYear: int.tryParse((json['campaign_year'] ?? 0).toString()) ?? 0,
      votesCount: int.tryParse((json['votes_count'] ?? 0).toString()) ?? 0,
      creativeUrl: (json['creative_url'] ?? '').toString(),
      declaredAt: (json['declared_at'] ?? '').toString(),
      status: (json['status'] ?? 'winner').toString(),
      remarks: (json['remarks'] ?? json['rejection_reason'] ?? json['reason'] ?? '').toString(),
    );
  }
}
