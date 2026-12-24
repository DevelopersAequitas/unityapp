import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../bloc/my_cards_cubit.dart';
import '../bloc/saved_cards_cubit.dart';
import '../bloc/smart_connect_cubit.dart';
import '../utils/card_flow.dart';
import '../widgets/cards_scan_tab.dart';
import '../widgets/cards_tab_effects.dart';
import '../widgets/my_cards_tab.dart';
import '../widgets/saved_cards_tab.dart';

/// Where Connect with People opens: a tab, and for the Scan tab which scanner.
class ScanCardArgs {
  static const int scan = 0;
  static const int saved = 1;
  static const int mine = 2;

  final int tab;
  final SmartConnectMode mode;

  const ScanCardArgs({this.tab = scan, this.mode = SmartConnectMode.card});
}

/// Everything about meeting people, in three tabs: Scan (a Peers QR code or a
/// business card), Saved (the people already collected) and My cards (the
/// member's Peers Global card first, then their own). The app bar holds a back
/// button, the tabs, and search for the saved cards.
class ScanCardScreen extends StatefulWidget {
  final ScanCardArgs args;

  const ScanCardScreen({super.key, this.args = const ScanCardArgs()});

  @override
  State<ScanCardScreen> createState() => _ScanCardScreenState();
}

class _ScanCardScreenState extends State<ScanCardScreen> {
  final ValueNotifier<bool> _searching = ValueNotifier(false);
  final TextEditingController _query = TextEditingController();
  late SmartConnectMode _scanMode;

  @override
  void initState() {
    super.initState();
    _scanMode = widget.args.mode;
  }

  @override
  void dispose() {
    _searching.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().scanCard;
    final p = PlannerPalette.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SavedCardsCubit(
            getSavedCards: deps.getSavedCards,
            deleteSaved: deps.deleteSaved,
          )..load(),
        ),
        BlocProvider(
          create: (_) => MyCardsCubit(
            getMyCards: deps.getMyCards,
            deleteMyCard: deps.deleteMyCard,
          )..load(),
        ),
      ],
      child: DefaultTabController(
        length: 3,
        initialIndex: widget.args.tab.clamp(0, 2),
        child: Builder(
          builder: (context) {
            final tabs = DefaultTabController.of(context);
            final saved = context.read<SavedCardsCubit>();
            // The bar changes with the open tab and with search.
            return ListenableBuilder(
              listenable: Listenable.merge([tabs, _searching]),
              builder: (context, _) => PlannerBackdrop(
                child: Scaffold(
                  backgroundColor: AppColor.transparent,
                  appBar: _searching.value
                      ? AppCommonBar(
                          isSearching: true,
                          searchController: _query,
                          searchHint: 'Search name, company or phone',
                          onSearchChanged: saved.queryChanged,
                          onSearchClose: () {
                            _query.clear();
                            saved.queryChanged('');
                            _searching.value = false;
                          },
                        )
                      : AppCommonBar(
                          title: 'Connect with People',
                          showBack: true,
                          // Search looks through the saved cards only.
                          showSearch: tabs.index == ScanCardArgs.saved,
                          onSearchTap: () => _searching.value = true,
                          bottom: TabBar(
                            indicatorColor: p.accent,
                            labelColor: p.accent,
                            unselectedLabelColor: p.textSecondary,
                            labelStyle: AppTypography.bodyLarge,
                            dividerColor: AppColor.transparent,
                            tabs: const [
                              Tab(text: 'Scan'),
                              Tab(text: 'Saved'),
                              Tab(text: 'My cards'),
                            ],
                          ),
                        ),
                  body: CardsTabEffects(
                    index: ScanCardArgs.saved,
                    // A card saved from a scan or a link shows up here.
                    onOpened: () => saved.load(query: ''),
                    child: ResponsiveContainer(
                      maxWidth: 640,
                      child: TabBarView(
                        children: [
                          CardsScanTab(
                            key: ValueKey(_scanMode),
                            mode: _scanMode,
                            onSaved: () {
                              saved.load(query: '');
                              tabs.animateTo(ScanCardArgs.saved);
                            },
                          ),
                          SavedCardsTab(
                            onScanCard: () {
                              setState(() => _scanMode = SmartConnectMode.card);
                              tabs.animateTo(ScanCardArgs.scan);
                            },
                          ),
                          const MyCardsTab(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
