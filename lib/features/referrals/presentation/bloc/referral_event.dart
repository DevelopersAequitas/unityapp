abstract class ReferralEvent {
  const ReferralEvent();
}

class FetchReferralsEvent extends ReferralEvent {
  final bool forceRefresh;
  const FetchReferralsEvent({this.forceRefresh = false});
}

class FetchGivenReferralsEvent extends ReferralEvent {
  const FetchGivenReferralsEvent();
}

class FetchReceivedReferralsEvent extends ReferralEvent {
  const FetchReceivedReferralsEvent();
}

class SubmitReferralFormEvent extends ReferralEvent {
  final String toUserId;
  final String referralType;
  final String referralDate;
  final String referralOf;
  final String phone;
  final String? email;
  final String? address;
  final int hotValue;
  final String? remarks;

  const SubmitReferralFormEvent({
    required this.toUserId,
    required this.referralType,
    required this.referralDate,
    required this.referralOf,
    required this.phone,
    this.email,
    this.address,
    required this.hotValue,
    this.remarks,
  });
}

class UpdateReferralStatusEvent extends ReferralEvent {
  final String referralId;
  final int statusId;

  const UpdateReferralStatusEvent({
    required this.referralId,
    required this.statusId,
  });
}

class FetchReferralStatusesEvent extends ReferralEvent {
  const FetchReferralStatusesEvent();
}

class ResetReferralFormStateEvent extends ReferralEvent {
  const ResetReferralFormStateEvent();
}
