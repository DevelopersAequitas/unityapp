import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/activity_limits_service.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/common_peer_selector_sheet.dart';
import '../../../../core/widgets/contact_picker_sheet.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/usecases/create_referral_usecase.dart';
import '../bloc/add_referral_bloc.dart';
import '../bloc/add_referral_event.dart';
import '../bloc/add_referral_state.dart';
import '../widgets/add_referral/contact_import_tile.dart';
import '../widgets/add_referral/hot_value_selector.dart';
import '../widgets/add_referral/referral_contact_inputs.dart';
import '../widgets/add_referral/referral_date_picker_field.dart';
import '../widgets/add_referral/referral_prospect_input.dart';
import '../widgets/add_referral/referral_remarks_input.dart';
import '../widgets/add_referral/referral_type_selector.dart';
import '../widgets/add_referral/selected_peer_card.dart';

class AddReferralScreen extends StatelessWidget {
  final PeerEntity? initialPeer;

  const AddReferralScreen({super.key, this.initialPeer});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) {
        final bloc = AddReferralBloc(
          createReferralUseCase: ctx.read<CreateReferralUseCase>(),
        );
        if (initialPeer != null) {
          bloc.add(AddReferralPeerSelected(initialPeer));
        }
        return bloc;
      },
      child: const _AddReferralView(),
    );
  }
}

class _AddReferralView extends StatefulWidget {
  const _AddReferralView();

  @override
  State<_AddReferralView> createState() => _AddReferralViewState();
}

class _AddReferralViewState extends State<_AddReferralView> {
  final TextEditingController _referralOfController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final isBlocked = ActivityLimitsService.instance.guardForm(
      this,
      'referral.give',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final currentPeer = context.read<AddReferralBloc>().state.selectedPeer;
        if (currentPeer == null && !isBlocked) _openPeerSelector(context);
      }
    });
  }

  @override
  void dispose() {
    _referralOfController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _openPeerSelector(BuildContext context) async {
    final selected = await CommonPeerSelectorSheet.show(
      context,
      title: 'Select Peer for Referral',
      actionName: 'give a referral to',
      requirePro: !ActivityLimitsService.instance.canChooseFreePeers(
        'referral',
      ),
    );
    if (selected != null && context.mounted) {
      context.read<AddReferralBloc>().add(AddReferralPeerSelected(selected));
    }
  }

  Future<void> _pickFromContacts() async {
    final result = await ContactPickerSheet.pickContact(context);
    if (result != null && mounted) {
      if (result.name.isNotEmpty && result.name != 'Unknown') {
        _referralOfController.text = result.name;
        context.read<AddReferralBloc>().add(AddReferralOfChanged(result.name));
      }
      if (result.company != null && result.company!.isNotEmpty) {
        _companyController.text = result.company!;
        context.read<AddReferralBloc>().add(
          AddReferralCompanyChanged(result.company!),
        );
      }
      if (result.phone.isNotEmpty) {
        _phoneController.text = result.phone;
        context.read<AddReferralBloc>().add(
          AddReferralPhoneChanged(result.phone),
        );
      }
      if (result.email != null && result.email!.isNotEmpty) {
        _emailController.text = result.email!;
        context.read<AddReferralBloc>().add(
          AddReferralEmailChanged(result.email!),
        );
      }
      if (result.address != null && result.address!.isNotEmpty) {
        _addressController.text = result.address!;
        context.read<AddReferralBloc>().add(
          AddReferralAddressChanged(result.address!),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColor.lightBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: AppColor.lightTextPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Give a Referral',
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 17,
                color: AppColor.lightTextPrimary,
              ),
            ),
            Text(
              'Share a business lead with a peer.',
              style: AppTypography.labelSmall.copyWith(
                fontSize: 11,
                color: AppColor.lightTextTertiary,
              ),
            ),
          ],
        ),
      ),
      body: BlocConsumer<AddReferralBloc, AddReferralState>(
        listener: (context, state) {
          if (state.status == AddReferralStatus.failure &&
              state.errorMessage != null) {
            AppSnackBar.showError(context, state.errorMessage!);
          } else if (state.status == AddReferralStatus.success) {
            final referral = state.createdReferral;
            final statusName =
                referral?.statusName.trim().toLowerCase() ?? 'pending';
            final isApproved =
                referral?.statusId == 3 ||
                referral?.statusId == 4 ||
                statusName.contains('got business') ||
                statusName.contains('got the business') ||
                statusName.contains('approved') ||
                statusName.contains('converted');

            Navigator.pop(context, {
              'success': true,
              'referral': referral,
              'coinsEarned': isApproved ? referral?.coinsEarned : null,
              'impactEarned': isApproved ? referral?.impactEarned : null,
              'isPending': !isApproved,
            });
          }
        },
        builder: (context, state) {
          final isSubmitting = state.status == AddReferralStatus.submitting;
          final bloc = context.read<AddReferralBloc>();

          return ResponsiveContainer(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectedPeerCard(
                    peer: state.selectedPeer,
                    onTapSelect: () => _openPeerSelector(context),
                    onClear: () =>
                        bloc.add(const AddReferralPeerSelected(null)),
                  ),
                  const SizedBox(height: 16),
                  ReferralTypeSelector(
                    selectedType: state.referralType,
                    onTypeChanged: (v) => bloc.add(AddReferralTypeChanged(v)),
                  ),
                  const SizedBox(height: 16),
                  HotValueSelector(
                    hotValue: state.hotValue,
                    onHotValueChanged: (v) =>
                        bloc.add(AddReferralHotValueChanged(v)),
                  ),
                  const SizedBox(height: 16),
                  ReferralDatePickerField(
                    referralDate: state.referralDate,
                    onDateSelected: (v) => bloc.add(AddReferralDateChanged(v)),
                  ),
                  const SizedBox(height: 16),
                  ContactImportTile(onTap: _pickFromContacts),
                  const SizedBox(height: 16),
                  ReferralProspectInput(
                    controller: _referralOfController,
                    companyController: _companyController,
                    onChanged: (v) => bloc.add(AddReferralOfChanged(v)),
                    onCompanyChanged: (v) =>
                        bloc.add(AddReferralCompanyChanged(v)),
                  ),
                  const SizedBox(height: 16),
                  ReferralContactInputs(
                    phoneController: _phoneController,
                    emailController: _emailController,
                    addressController: _addressController,
                    onPhoneChanged: (v) => bloc.add(AddReferralPhoneChanged(v)),
                    onEmailChanged: (v) => bloc.add(AddReferralEmailChanged(v)),
                    onAddressChanged: (v) =>
                        bloc.add(AddReferralAddressChanged(v)),
                    onPickContact: _pickFromContacts,
                  ),
                  const SizedBox(height: 16),
                  ReferralRemarksInput(
                    controller: _remarksController,
                    onChanged: (v) => bloc.add(AddReferralRemarksChanged(v)),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isSubmitting || !state.isValid
                          ? null
                          : () {
                              if (!PaywallGateHelper.checkPro(
                                context,
                                message: 'Upgrade to Pro to give referrals.',
                              )) {
                                return;
                              }
                              if (!OfflineGuard.check(
                                context,
                                actionName: 'give referrals',
                              )) {
                                return;
                              }
                              bloc.add(const AddReferralSubmitted());
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primaryBlue,
                        foregroundColor: AppColor.white,
                        disabledBackgroundColor: AppColor.primaryBlue
                            .withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColor.white,
                              ),
                            )
                          : const Text(
                              'Share Referral',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
