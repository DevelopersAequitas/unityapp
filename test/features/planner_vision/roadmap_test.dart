import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_hub_tab.dart';
import 'package:unity_app/features/planner_vision/data/models/roadmap_model.dart';
import 'package:unity_app/features/planner_vision/domain/entities/roadmap_entities.dart';
import 'package:unity_app/features/planner_vision/domain/entities/vision_entities.dart';
import 'package:unity_app/features/planner_vision/presentation/utils/roadmap_question.dart';

Map<String, dynamic> _json({List<Map<String, dynamic>> goals = const []}) => {
  'content': {
    'pages': {
      'one_word': {
        'question': 'One word?',
        'hint': '',
        'ideas': ['Builder'],
      },
    },
    'rules': ['No mission, no momentum.'],
  },
  'answers': {
    'profile': {'one_word': 'Builder'},
    'proud': [
      {'id': 'l1', 'proud_moment': 'Wrote a book'},
    ],
    'regrets': [
      {'id': 'r1', 'regret': 'Not taking risks'},
    ],
    'ideas': [
      {'id': 'i1', 'title': 'Second office', 'year': '3'},
    ],
    'priorities': goals,
  },
  'steps': [
    {'key': 'about_me', 'status': 'done'},
    {'key': 'timeline', 'status': 'skipped'},
    {'key': 'made_up_later', 'status': 'done'},
  ],
  'next_step': 'proud',
  'finished_at': null,
  'review': {'frequency': 'quarterly', 'is_due': true},
};

const _goal = {
  'id': 'p1',
  'slot': 1,
  'idea': {'id': 'i1', 'title': 'Second office'},
  'purpose': {'why_now': 'Grow the team'},
};

void main() {
  test('goals is the first tab', () {
    expect(PlannerHubTab.values.first, PlannerHubTab.goals);
  });

  test('reads saved answers and leaves out steps it does not know', () {
    final roadmap = RoadmapModel(_json(goals: [_goal])).toEntity();
    expect(roadmap.profile['one_word'], 'Builder');
    expect(
      roadmap.of(VisionEntryKind.regret).single.field('regret'),
      'Not taking risks',
    );
    expect(roadmap.doneCount, 1);
    expect(roadmap.nextStep, RoadmapStep.proud);
    expect(roadmap.review, RoadmapReview.quarterly);
    expect(roadmap.isReviewDue, isTrue);
    expect(roadmap.priorityOf('i1')?.slot, 1);
  });

  test('asks about each goal, and only once there are goals', () {
    final without = RoadmapQuestion.all(RoadmapModel(_json()).toEntity());
    expect(without.where((q) => q.goal != null), isEmpty);
    // Opening such a step leads to picking goals first.
    expect(
      without[RoadmapQuestion.indexOf(without, RoadmapStep.why)].step,
      RoadmapStep.topGoals,
    );

    final roadmap = RoadmapModel(_json(goals: [_goal])).toEntity();
    final questions = RoadmapQuestion.all(roadmap);
    final why = questions[RoadmapQuestion.indexOf(questions, RoadmapStep.why)];
    expect(why.saved(roadmap), 'Grow the team');
    expect(questions.last.step, RoadmapStep.become);
  });

  test('sends only what changed', () {
    expect(
      RoadmapModel.change(const RoadmapChange(skipStep: RoadmapStep.topGoals)),
      {'skip_step': 'top4'},
    );
    expect(
      RoadmapModel.change(
        const RoadmapChange(review: RoadmapReview.off, isFinishing: true),
      ),
      {'review_frequency': 'off', 'finish': true},
    );
  });
}
