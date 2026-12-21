import 'vision_form_spec.dart';

/// The questions from the guided plan pages, in the order the design shows.
class VisionFormSpecs {
  const VisionFormSpecs._();

  static const profile = VisionFormSpec(
    title: 'About me',
    intro: 'Only you can see this. Skip any question and come back later.',
    saveLabel: 'Save privately',
    fields: [
      VisionField('one_word', 'One word', hint: 'Builder'),
      VisionField(
        'mission',
        'My mission',
        hint: 'Help small firms grow locally',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'next_chapter',
        'My next chapter',
        hint: 'Become a better mentor',
        type: VisionFieldType.multiline,
      ),
    ],
  );

  static const timeline = VisionFormSpec(
    title: 'Timeline entry',
    intro: 'A turning point in your journey. Everything here is private.',
    saveLabel: 'Save timeline entry',
    fields: [
      VisionField('period', 'Period', hint: '2022–2025', required: true),
      VisionField('milestone', 'Milestone', hint: 'Opened my first office'),
      VisionField(
        'achievement',
        'Achievement',
        hint: 'Trained three new team leads',
      ),
      VisionField('obstacle', 'Obstacle', hint: 'Delayed important decisions'),
      VisionField('influence', 'Who influenced me?', hint: 'A former manager'),
      VisionField(
        'energy',
        'Energy',
        type: VisionFieldType.choice,
        options: ['Low', 'Medium', 'High', 'Very high'],
      ),
    ],
  );

  static const lesson = VisionFormSpec(
    title: 'Lesson',
    intro: 'Name something you are proud of and what it taught you.',
    saveLabel: 'Save lesson',
    fields: [
      VisionField(
        'proud_moment',
        'Proud moment',
        hint: 'My team led its first launch',
        type: VisionFieldType.multiline,
        required: true,
      ),
      VisionField(
        'lesson',
        'Lesson',
        hint: 'I waited too long to delegate',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'would_change',
        'What would I change?',
        hint: 'Give each launch a clear owner',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'next_step',
        'Optional next step',
        hint: 'Draft a mentoring goal',
      ),
    ],
  );

  static const idea = VisionFormSpec(
    title: 'Vision idea',
    intro:
        'Give each idea a year from 1 to 10. A longer ambition can have a smaller first-year goal.',
    saveLabel: 'Save idea',
    fields: [
      VisionField('title', 'Idea', hint: 'Grow local sales', required: true),
      VisionField('outcome', 'Outcome', hint: '₹1 crore in business received'),
      VisionField('year', 'Year', type: VisionFieldType.year, required: true),
    ],
  );

  static const smart = VisionFormSpec(
    title: 'SMART review',
    intro: 'Turn the annual ambition into a target you can review.',
    saveLabel: 'Save review',
    fields: [
      VisionField(
        'specific',
        'Specific: what result will I own?',
        type: VisionFieldType.multiline,
        required: true,
      ),
      VisionField(
        'measurable',
        'Measurable: which records count?',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'achievable',
        'Achievable: what makes this realistic?',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'relevant',
        'Relevant: why does this matter?',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'time_bound',
        'Time-bound: when will I review the result?',
        type: VisionFieldType.multiline,
      ),
    ],
  );

  static const purpose = VisionFormSpec(
    title: 'Purpose',
    intro: 'Why this priority, and who do you want to be while doing it?',
    saveLabel: 'Save purpose',
    fields: [
      VisionField(
        'why_now',
        'Why now?',
        hint: 'Fund the next team hire',
        type: VisionFieldType.multiline,
      ),
      VisionField(
        'knowledge_gap',
        'Knowledge gap',
        hint: 'Which leads are ready to buy?',
      ),
      VisionField('skill', 'Skill to practise', hint: 'Qualifying prospects'),
      VisionField(
        'person_to_be',
        'Person I want to be',
        hint: 'A consistent coach',
      ),
      VisionField(
        'behaviour',
        'Behaviour',
        hint: 'Review two sales calls weekly',
      ),
    ],
  );

  static const obstacles = VisionFormSpec(
    title: 'Obstacles',
    intro: 'Name the biggest constraint and how you will answer it.',
    saveLabel: 'Save obstacles',
    fields: [
      VisionField(
        'internal',
        'Internal obstacle',
        hint: 'I delay handing off proposals',
      ),
      VisionField(
        'external',
        'External obstacle',
        hint: 'Client approvals take time',
      ),
      VisionField(
        'main_constraint',
        'Main constraint',
        hint: 'Only I can approve pricing',
        required: true,
      ),
      VisionField(
        'countermeasure',
        'Countermeasure',
        hint: 'Draft pricing guidelines',
      ),
      VisionField('support', 'Support', hint: 'Ask a team lead to test them'),
      VisionField(
        'private_note',
        'Keep private: my reasons and self-assessment',
        type: VisionFieldType.multiline,
      ),
    ],
  );

  static const nextAction = VisionFormSpec(
    title: 'Next action',
    intro: 'A practical step you can schedule.',
    saveLabel: 'Save next action',
    fields: [
      VisionField(
        'task_title',
        'Task',
        hint: 'Draft pricing guidelines',
        required: true,
      ),
      VisionField('due_at', 'Due', type: VisionFieldType.dateTime),
      VisionField(
        'milestone',
        'Milestone',
        hint: 'Team lead approves first quote',
      ),
      VisionField(
        'repeat_practice',
        'Repeat practice',
        hint: 'Review calls every Friday',
      ),
      VisionField(
        'progress_rule',
        'Progress rule',
        hint: 'Only deals affect the sales total',
      ),
    ],
  );
}
