import '../../domain/entities/referral.dart';
import '../../domain/entities/referral_stats.dart';
import '../../domain/entities/referral_status_option.dart';
import '../../domain/repositories/referral_repository.dart';
import '../datasources/referral_remote_data_source.dart';

class ReferralRepositoryImpl implements ReferralRepository {
  final ReferralRemoteDataSource remoteDataSource;

  const ReferralRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<Referral>> getReferrals({required String filter}) async {
    return await remoteDataSource.getReferrals(filter: filter);
  }

  @override
  Future<ReferralStats> getReferralStats(String userId) async {
    return await remoteDataSource.getReferralStats(userId);
  }

  @override
  Future<List<ReferralStatusOption>> getReferralStatuses() async {
    return await remoteDataSource.getReferralStatuses();
  }

  @override
  Future<Map<String, dynamic>> submitReferral({
    required String toUserId,
    required String referralType,
    required String referralDate,
    required String referralOf,
    required String phone,
    String? email,
    String? address,
    required int hotValue,
    String? remarks,
  }) async {
    return await remoteDataSource.submitReferral(
      toUserId: toUserId,
      referralType: referralType,
      referralDate: referralDate,
      referralOf: referralOf,
      phone: phone,
      email: email,
      address: address,
      hotValue: hotValue,
      remarks: remarks,
    );
  }

  @override
  Future<void> updateReferralStatus({
    required String referralId,
    required int statusId,
  }) async {
    return await remoteDataSource.updateReferralStatus(
      referralId: referralId,
      statusId: statusId,
    );
  }
}
