import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../domain/entities/business_card_entity.dart';
import '../../domain/entities/card_details.dart';
import '../bloc/card_editor_cubit.dart';
import '../utils/card_form_controllers.dart';
import '../utils/card_profile_prefill.dart';
import '../widgets/card_duplicate_dialog.dart';
import '../widgets/card_form_fields.dart';

/// Which card the form is for: the member's own (new or changed), or one from
/// someone else typed in by hand.
class CardEditorArgs {
  final bool isMine;
  final BusinessCardEntity? card;

  const CardEditorArgs({required this.isMine, this.card});
}

/// Pops with true when a card was saved.
class CardEditorScreen extends StatefulWidget {
  final CardEditorArgs args;

  const CardEditorScreen({super.key, required this.args});

  @override
  State<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends State<CardEditorScreen> {
  late final CardFormControllers _fields;
  final ValueNotifier<bool> _submitted = ValueNotifier(false);
  CardDetails? _prefilled;

  @override
  void initState() {
    super.initState();
    final card = widget.args.card;
    // A new card of the member's own starts filled in from their profile.
    _prefilled = widget.args.isMine && card == null ? _fromProfile() : null;
    _fields = CardFormControllers(
      card?.details ?? _prefilled,
      card?.note ?? '',
    );
  }

  CardDetails? _fromProfile() {
    final profile = context.read<ProfileBloc>().state.profile;
    final user = context.read<AuthBloc>().state.user;
    if (profile == null && user == null) return null;
    final details = CardProfilePrefill.build(
      displayName: profile?.displayName ?? user?.displayName ?? user?.name,
      firstName: profile?.firstName ?? user?.firstName,
      lastName: profile?.lastName ?? user?.lastName,
      designation: profile?.designation,
      company: profile?.companyName,
      phone: profile?.phone ?? user?.phone,
      email: profile?.email ?? user?.email,
      website: profile?.businessWebsite,
      addressParts: [
        profile?.address,
        profile?.city?.name,
        profile?.state,
        profile?.pincode,
        profile?.country,
      ],
    );
    return details.name.isEmpty && details.email.isEmpty ? null : details;
  }

  @override
  void dispose() {
    _fields.dispose();
    _submitted.dispose();
    super.dispose();
  }

  /// The card repeats one already saved: keep both, replace it, or cancel.
  Future<void> _askAboutDuplicate(
    BuildContext context,
    BusinessCardEntity existing,
  ) async {
    final cubit = context.read<CardEditorCubit>();
    final details = _fields.details;
    final note = _fields.note.text;
    final choice = await CardDuplicateDialog.show(context, existing);
    switch (choice) {
      case CardDuplicateChoice.keepBoth:
        cubit.submit(details, note: note, force: true);
      case CardDuplicateChoice.replace:
        cubit.replaceExisting(details, note: note);
      case null:
        cubit.dismissDuplicate();
    }
  }

  String get _title {
    if (!widget.args.isMine) return 'Add a card';
    return widget.args.card == null ? 'New card' : 'Edit card';
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().scanCard;
    return BlocProvider(
      create: (_) => CardEditorCubit(
        saveMine: deps.saveMyCard,
        saveManual: deps.saveManual,
        findDuplicate: deps.findDuplicate,
        deleteSaved: deps.deleteSaved,
        isMine: widget.args.isMine,
        id: widget.args.card?.id,
      ),
      child: BlocConsumer<CardEditorCubit, CardEditorState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, s) {
          if (s.status == CardEditorStatus.saved) Navigator.pop(context, true);
          if (s.status == CardEditorStatus.failed) {
            AppSnackBar.showError(context, s.error ?? 'Try again');
          }
          if (s.status == CardEditorStatus.duplicate) {
            _askAboutDuplicate(context, s.existing!);
          }
        },
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: _title, showBack: true),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
            floatingActionButton: PlannerFloatingSave(
              label: 'Save card',
              isLoading: s.status == CardEditorStatus.saving,
              onPressed: () {
                _submitted.value = true;
                context.read<CardEditorCubit>().submit(
                  _fields.details,
                  note: _fields.note.text,
                );
              },
            ),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ValueListenableBuilder<bool>(
                valueListenable: _submitted,
                builder: (context, submitted, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                  children: [
                    if (widget.args.isMine)
                      _PrivacyNote(filledFromProfile: _prefilled != null),
                    ListenableBuilder(
                      listenable: _fields.name,
                      builder: (context, _) => CardFormFields(
                        c: _fields,
                        showNameError:
                            submitted && _fields.name.text.trim().isEmpty,
                        withNote: !widget.args.isMine,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Said once, where the member writes the card.
class _PrivacyNote extends StatelessWidget {
  final bool filledFromProfile;

  const _PrivacyNote({required this.filledFromProfile});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        '${filledFromProfile ? 'Filled in from your Peers profile. Change '
                  'anything you like. ' : ''}'
        'Anyone with your QR code or link can see this card. Add only what '
        'you want to share.',
        style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
      ),
    );
  }
}
