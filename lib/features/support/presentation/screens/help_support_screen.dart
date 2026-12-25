import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../data/datasources/help_support_remote_datasource.dart';
import '../../data/repositories_impl/help_support_repository_impl.dart';
import '../../domain/usecases/get_help_support_usecase.dart';
import '../bloc/help_support_cubit.dart';
import '../widgets/help/help_contacts.dart';
import '../widgets/help/help_group.dart';
import '../widgets/help/help_header.dart';
import '../widgets/help/help_skeleton.dart';
import '../widgets/help/help_tile.dart';

/// Ways to reach the team. Texts, hours and contacts come from the admin panel.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocProvider(
      create: (_) => HelpSupportCubit(
        GetHelpSupportUseCase(
          HelpSupportRepositoryImpl(HelpSupportRemoteDataSource(DioClient())),
        ),
      )..load(),
      child: Scaffold(
        backgroundColor: isDark
            ? AppColor.darkBackground
            : AppColor.lightScaffoldBg,
        appBar: const AppCommonBar(title: 'Help & Support', showBack: true),
        body: SafeArea(
          child: BlocBuilder<HelpSupportCubit, HelpSupportState>(
            builder: (context, state) => RefreshIndicator(
              onRefresh: context.read<HelpSupportCubit>().load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width >= 600 ? 24 : 16,
                ),
                children: [
                  ..._details(context, state),
                  HelpGroup(
                    label: 'Tickets',
                    children: [
                      HelpTile(
                        icon: 'support_ticket_2d',
                        title: 'Raise a ticket',
                        caption: 'Tell us what went wrong',
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.submitTicket,
                        ),
                      ),
                      HelpTile(
                        icon: 'support_history_2d',
                        title: 'My tickets',
                        caption: 'See replies and progress',
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.ticketHistory,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context, HelpSupportState state) {
    final details = state.details;
    if (details == null) {
      return state.status == HelpSupportStatus.loading
          ? const [HelpSkeleton()]
          : [
              HelpGroup(
                children: [
                  HelpTile(
                    icon: 'support_retry_2d',
                    title: 'Contact details didn’t load',
                    caption: 'Tap to try again',
                    onTap: context.read<HelpSupportCubit>().load,
                  ),
                ],
              ),
            ];
    }
    return [
      HelpHeader(details),
      if (details.contacts.isNotEmpty) HelpContacts(details.contacts),
    ];
  }
}
