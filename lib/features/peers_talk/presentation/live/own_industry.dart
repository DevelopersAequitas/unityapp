part of '../live_rooms.dart';

extension _OwnIndustry on _LiveRoomsState {
  (String?, String?) currentIndustry(DiscussionRoomsState state) {
    if (state.isIndustryKnown) {
      return (state.industry?.id, state.industry?.name);
    }
    final profile = context.read<ProfileBloc>().state.profile;
    final profileIndustryId =
        profile?.mainBusinessCategoryId?.toString() ??
        profile?.businessCategoryId?.toString() ??
        profile?.categories
            .map((category) => category.circleId)
            .where((id) => id.isNotEmpty)
            .firstOrNull ??
        widget.ownIndustryId;
    final profileIndustryName =
        profile?.mainBusinessCategory?.trim().isNotEmpty == true
        ? profile!.mainBusinessCategory!.trim()
        : profile?.businessCategory?.trim().isNotEmpty == true
        ? profile!.businessCategory!.trim()
        : profile?.businessSubCategory?.trim().isNotEmpty == true
        ? profile!.businessSubCategory!.trim()
        : profile?.businessType?.trim().isNotEmpty == true
        ? profile!.businessType!.trim()
        : profile?.industryTags.isNotEmpty == true
        ? profile!.industryTags.first.trim()
        : profile?.categories
                  .map((category) => category.level1)
                  .whereType<String>()
                  .map((name) => name.trim())
                  .where((name) => name.isNotEmpty)
                  .firstOrNull ??
              widget.ownIndustryName;
    return (profileIndustryId, profileIndustryName);
  }
}
