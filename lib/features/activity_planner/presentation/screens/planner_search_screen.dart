import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../bloc/planner_search_cubit.dart';
import '../utils/planner_palette.dart';
import '../utils/planner_surfaces.dart';
import '../widgets/planner_search_results.dart';

/// Search across tasks, notes, goals and milestones. Pops with true when
/// something was changed from here, so the planner reloads.
class PlannerSearchScreen extends StatelessWidget {
  const PlannerSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner;
    final p = PlannerPalette.of(context);
    var changed = false;
    return BlocProvider(
      create: (_) => PlannerSearchCubit(
        getTasks: deps.getTasks,
        getNotes: deps.notes.getNotes,
        getGoals: deps.goals.getGoals,
        getMilestones: deps.milestones.getMilestones,
      ),
      child: PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.pop(context, changed);
        },
        child: PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: 'Search', showBack: true),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: BlocBuilder<PlannerSearchCubit, PlannerSearchState>(
                builder: (context, s) => Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        onChanged: context
                            .read<PlannerSearchCubit>()
                            .queryChanged,
                        style: AppTypography.bodyMedium.copyWith(
                          color: p.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search tasks, notes, goals, milestones',
                          hintStyle: AppTypography.bodyMedium.copyWith(
                            color: p.textDisabled,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            size: 24,
                            color: p.textSecondary,
                          ),
                          filled: true,
                          fillColor: p.subtle,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: _body(context, s, () => changed = true, p)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    PlannerSearchState s,
    VoidCallback onChanged,
    PlannerPalette p,
  ) {
    if (s.isSearching) return const Center(child: CircularProgressIndicator());
    if (s.query.length < 2) {
      return _note('Type at least two letters.', p);
    }
    if (!s.hasResults) return _note('Nothing found for "${s.query}".', p);
    return PlannerSearchResults(state: s, onChanged: onChanged);
  }

  Widget _note(String text, PlannerPalette p) => Center(
    child: Text(
      text,
      style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
    ),
  );
}
