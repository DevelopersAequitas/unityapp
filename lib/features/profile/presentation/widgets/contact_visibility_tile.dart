import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/contact_visibility.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_edit_bloc.dart';
import '../bloc/profile_edit_event.dart';
import '../bloc/profile_edit_state.dart';
import 'profile_section_tile.dart';

class ContactVisibilityTile extends StatefulWidget {
  const ContactVisibilityTile({super.key});

  @override
  State<ContactVisibilityTile> createState() => _ContactVisibilityTileState();
}

class _ContactVisibilityTileState extends State<ContactVisibilityTile> {
  ContactVisibility? _pending;

  Future<void> _choose(ContactVisibility current) async {
    final choice = await showModalBottomSheet<ContactVisibility>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheet) {
        final dark = Theme.of(sheet).brightness == Brightness.dark;
        final textPrimary = dark
            ? AppColor.darkTextPrimary
            : AppColor.lightTextPrimary;
        final textSecondary = dark
            ? AppColor.darkTextSecondary
            : AppColor.lightTextSecondary;
        final border = dark ? AppColor.darkBorder : AppColor.lightBorder;
        final surface = dark ? AppColor.darkSurface : AppColor.lightSurface;

        return SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColor.primaryBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.visibility_outlined,
                          color: AppColor.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Contact Visibility',
                              style: AppTypography.titleMedium.copyWith(
                                color: textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Choose who can see your phone and email.',
                              style: AppTypography.bodySmall.copyWith(
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(sheet),
                        icon: Icon(Icons.close_rounded, color: textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  for (final option in ContactVisibility.values)
                    _visibilityOption(
                      option: option,
                      selected: option == current,
                      dark: dark,
                      border: border,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      onTap: () => Navigator.pop(sheet, option),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'Your choice is saved as soon as you select it.',
                    style: AppTypography.labelSmall.copyWith(
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    setState(() => _pending = choice);
    context.read<ProfileEditBloc>().add(
      ProfileSaveSectionRequested(
        sectionName: 'Contact Visibility',
        updateData: {'contact_visibility': choice.value},
      ),
    );
  }

  Widget _visibilityOption({
    required ContactVisibility option,
    required bool selected,
    required bool dark,
    required Color border,
    required Color textPrimary,
    required Color textSecondary,
    required VoidCallback onTap,
  }) {
    final icon = switch (option) {
      ContactVisibility.everyone => Icons.people_alt_outlined,
      ContactVisibility.connected => Icons.handshake_outlined,
      ContactVisibility.hidden => Icons.lock_outline_rounded,
    };
    final cardBorder = selected ? AppColor.primaryBlue : border;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: selected
                  ? AppColor.primaryBlue.withValues(alpha: dark ? 0.14 : 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: cardBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: selected ? AppColor.primaryBlue : textSecondary,
                  size: 21,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.label,
                        style: AppTypography.labelLarge.copyWith(
                          color: textPrimary,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        option.description,
                        style: AppTypography.bodySmall.copyWith(
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? AppColor.primaryBlue : textSecondary,
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.select((ProfileBloc bloc) => bloc.state.profile);
    if (profile == null) return const SizedBox.shrink();
    final current = ContactVisibility.parse(profile.contactVisibility);
    return BlocConsumer<ProfileEditBloc, ProfileEditState>(
      listenWhen: (_, state) =>
          _pending != null &&
          (state.status == ProfileEditStatus.saved ||
              state.status == ProfileEditStatus.failure),
      listener: (context, state) {
        final value = state.updatedProfile?.contactVisibility;
        final saved =
            state.status == ProfileEditStatus.saved &&
            value != null &&
            ContactVisibility.parse(value) == _pending;
        setState(() => _pending = null);
        if (saved) {
          AppSnackBar.showSuccess(context, 'Contact visibility saved.');
        } else {
          AppSnackBar.showError(
            context,
            'Could not confirm contact visibility. Please try again.',
          );
        }
      },
      builder: (context, state) => ProfileSectionTile(
        icon: Icons.visibility_outlined,
        title: 'Contact Visibility',
        subtitle: 'Currently: ${(_pending ?? current).label}',
        completionPercentage: profile.contactVisibility?.trim().isNotEmpty == true
            ? 100
            : 0,
        accentColor: AppColor.primaryBlue,
        trailing: _pending == null
            ? null
            : const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
        onTap: _pending != null || state.status == ProfileEditStatus.saving
            ? null
            : () => _choose(current),
      ),
    );
  }
}
