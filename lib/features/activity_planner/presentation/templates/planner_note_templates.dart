import 'package:flutter/material.dart';
import 'planner_template.dart';

/// Note layouts to fill in during or after a conversation.
const plannerNoteTemplates = <PlannerTemplate>[
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: 'Meeting minutes',
    chip: 'Meeting minutes',
    hint: 'Agenda, decisions and next steps',
    icon: Icons.groups_outlined,
    isMeeting: true,
    body:
        'Date and attendees:\n\nAgenda:\n- \n\nDecisions:\n- \n\n'
        'Next steps (who, by when):\n- ',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: 'Client discovery call',
    chip: 'Discovery call',
    hint: 'Understand the need before you pitch',
    icon: Icons.support_agent_outlined,
    body:
        'Client and business:\n\nWhat they need:\n\nBudget and timeline:\n\n'
        'Who decides:\n\nObjections:\n\nNext step:',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: 'One-to-one prep',
    chip: 'One-to-one prep',
    hint: 'Get ready to meet a peer',
    icon: Icons.people_outline,
    body:
        'Who I am meeting:\n\nWhat their business does:\n\n'
        'How I can help them:\n\nWhat I will ask for:\n\n'
        'A referral I would welcome:',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: '60-second pitch',
    chip: '60-second pitch',
    hint: 'Who you help, how, and the ask',
    icon: Icons.record_voice_over_outlined,
    body:
        'I help (who):\n\nWith (problem):\n\nBy (how):\n\n'
        'A good referral for me is:',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: 'Weekly review',
    chip: 'Weekly review',
    hint: 'Wins, lessons and priorities',
    icon: Icons.rate_review_outlined,
    body:
        'Wins this week:\n- \n\nWhat slipped and why:\n- \n\n'
        'Top three priorities next week:\n1. \n2. \n3. ',
  ),
  PlannerTemplate(
    kind: PlannerTemplateKind.note,
    title: 'Networking event notes',
    chip: 'Event notes',
    hint: 'Who you met and what to do next',
    icon: Icons.badge_outlined,
    body:
        'Event and date:\n\nPeople I met (name, business):\n- \n\n'
        'Follow-ups to send:\n- \n\nIdeas to try:\n- ',
  ),
];
