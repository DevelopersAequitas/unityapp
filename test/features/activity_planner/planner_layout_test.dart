import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/save_planner_task_params.dart';
import 'package:unity_app/features/activity_planner/domain/repositories/planner_repository.dart';
import 'package:unity_app/features/activity_planner/domain/usecases/create_planner_task_usecase.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_capture_cubit.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_capture_review.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_dashboard_row.dart';
import 'package:unity_app/features/home/presentation/widgets/home_tool_tile.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_entity.dart';
import 'package:unity_app/features/planner_notes/domain/entities/save_planner_note_params.dart';
import 'package:unity_app/features/planner_notes/domain/repositories/planner_notes_repository.dart';
import 'package:unity_app/features/planner_notes/domain/usecases/create_planner_note_usecase.dart';

class _NoTasks implements PlannerRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _NoNotes implements PlannerNotesRepository {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Tasks extends CreatePlannerTaskUseCase {
  _Tasks() : super(_NoTasks());
  @override
  Future<PlannerTaskEntity> call(SavePlannerTaskParams p) async =>
      PlannerTaskEntity(id: '1', title: p.title);
}

class _Notes extends CreatePlannerNoteUseCase {
  _Notes() : super(_NoNotes());
  @override
  Future<PlannerNoteEntity> call(SavePlannerNoteParams p) async =>
      PlannerNoteEntity(id: '1', title: p.title);
}

/// A narrow phone with the largest text, in light and dark, to catch overflow.
Future<void> _pump(WidgetTester tester, Widget child, {bool dark = false}) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: c!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';

    testWidgets('capture review fits a narrow screen ($mode)', (t) async {
      final cubit =
          PlannerCaptureCubit(createTask: _Tasks(), createNote: _Notes())
            ..textChanged(
              'Remind me to send the proposal to the client tomorrow at 3:30pm',
            );
      await _pump(
        t,
        BlocProvider.value(value: cubit, child: const PlannerCaptureReview()),
        dark: dark,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('dashboard rows fit with long text ($mode)', (t) async {
      await _pump(
        t,
        PlannerDashboardGroup(
          children: [
            PlannerDashboardRow(
              icon: Icons.flag_outlined,
              title: 'A very long milestone title that keeps going and going',
              detail:
                  'Tomorrow · Grow sales this quarter in every city · 3 of 9 tasks',
              isAlert: true,
              below: const LinearProgressIndicator(value: 0.4),
              onTap: () {},
            ),
          ],
        ),
        dark: dark,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('home tool tiles fit ($mode)', (t) async {
      await _pump(
        t,
        Column(
          children: [
            Row(
              children: [
                for (final title in [
                  'Scan Card',
                  'Record Meeting',
                  'To-do list',
                  'Near Me',
                ])
                  Expanded(
                    child: HomeToolTile(
                      icon: Icons.mic_none_outlined,
                      title: title,
                      tint: Colors.blue,
                      onTap: () {},
                    ),
                  ),
              ],
            ),
          ],
        ),
        dark: dark,
      );
      expect(t.takeException(), isNull);
    });
  }
}
