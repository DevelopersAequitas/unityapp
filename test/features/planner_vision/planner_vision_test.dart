import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_vision/domain/entities/vision_entities.dart';
import 'package:unity_app/features/planner_vision/presentation/bloc/vision_form_bloc.dart';
import 'package:unity_app/features/planner_vision/presentation/utils/vision_form_specs.dart';

void main() {
  group('board', () {
    test('finds the priority in a slot', () {
      const board = VisionBoardEntity(
        priorities: [
          VisionPriorityEntity(
            id: 'p1',
            slot: 2,
            ideaId: 'i1',
            ideaTitle: 'Grow',
          ),
        ],
      );
      expect(board.inSlot(2)?.ideaTitle, 'Grow');
      expect(board.inSlot(1), isNull);
    });

    test('a section counts only when something was answered', () {
      const p = VisionPriorityEntity(
        id: 'p1',
        slot: 1,
        ideaId: 'i1',
        ideaTitle: 'Grow',
        sections: {
          'smart': {'specific': '  '},
          'purpose': {'why_now': 'Hire'},
        },
      );
      expect(p.hasSection('smart'), isFalse);
      expect(p.hasSection('purpose'), isTrue);
      expect(p.hasSection('obstacles'), isFalse);
    });
  });

  group('VisionFormBloc', () {
    test('blocks saving while a required answer is missing', () async {
      var saved = 0;
      final bloc = VisionFormBloc(
        spec: VisionFormSpecs.idea,
        save: (_) async => saved++,
      );
      bloc.add(const VisionFormSubmitted());
      await Future<void>.delayed(Duration.zero);
      expect(saved, 0);
      expect(bloc.state.showErrors, isTrue);
      await bloc.close();
    });

    test('saves once the required answers are in', () async {
      Map<String, String>? got;
      final bloc = VisionFormBloc(
        spec: VisionFormSpecs.idea,
        save: (v) async => got = v,
      );
      bloc
        ..add(const VisionFieldChanged('title', 'Grow local sales'))
        ..add(const VisionFieldChanged('year', '3'))
        ..add(const VisionFormSubmitted());
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<VisionFormState>((s) => s.status == VisionFormStatus.saved),
        ),
      );
      expect(got?['title'], 'Grow local sales');
      await bloc.close();
    });

    test('shows the error and stays editable when saving fails', () async {
      final bloc = VisionFormBloc(
        spec: VisionFormSpecs.profile,
        save: (_) async => throw Exception('offline'),
      );
      bloc.add(const VisionFormSubmitted());
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<VisionFormState>(
            (s) => s.status == VisionFormStatus.failure,
          ),
        ),
      );
      await bloc.close();
    });
  });
}
