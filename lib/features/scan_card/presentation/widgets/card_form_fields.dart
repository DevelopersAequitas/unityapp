import 'package:flutter/material.dart';
import '../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../domain/entities/scanned_card.dart';
import '../utils/card_form_controllers.dart';
import 'card_text_field.dart';

/// The fields of a card, in the order they read on the card. Fields that were
/// read from a photo and may be wrong say "Please check"; fields with a
/// problem say what it is.
class CardFormFields extends StatelessWidget {
  final CardFormControllers c;
  final bool showNameError;
  final bool withNote;
  final String noteLabel;
  final Set<CardField> check;
  final Map<CardField, String> errors;

  const CardFormFields({
    super.key,
    required this.c,
    required this.showNameError,
    required this.withNote,
    this.noteLabel = 'Where you met, what to follow up',
    this.check = const {},
    this.errors = const {},
  });

  String? _error(CardField f) =>
      errors[f] ??
      (f == CardField.name && showNameError ? 'Enter a name' : null);

  String? _helper(CardField f) =>
      check.contains(f) && _error(f) == null ? 'Please check' : null;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PlannerSectionCard(
          title: 'Who',
          icon: Icons.badge_outlined,
          child: Column(
            children: [
              CardTextField(
                controller: c.name,
                label: 'Full name',
                icon: Icons.person_outline,
                capitalization: TextCapitalization.words,
                errorText: _error(CardField.name),
                helperText: _helper(CardField.name),
              ),
              CardTextField(
                controller: c.jobTitle,
                label: 'Job title',
                icon: Icons.work_outline,
                capitalization: TextCapitalization.words,
                helperText: _helper(CardField.jobTitle),
              ),
              CardTextField(
                controller: c.company,
                label: 'Company',
                icon: Icons.business_outlined,
                capitalization: TextCapitalization.words,
                helperText: _helper(CardField.company),
              ),
            ],
          ),
        ),
        PlannerSectionCard(
          title: 'How to reach',
          icon: Icons.contact_phone_outlined,
          child: Column(
            children: [
              CardTextField(
                controller: c.phone,
                label: 'Phone',
                icon: Icons.phone_outlined,
                keyboard: TextInputType.phone,
                errorText: _error(CardField.phone),
              ),
              CardTextField(
                controller: c.email,
                label: 'Email',
                icon: Icons.mail_outline,
                keyboard: TextInputType.emailAddress,
                errorText: _error(CardField.email),
              ),
              CardTextField(
                controller: c.website,
                label: 'Website',
                icon: Icons.language,
                keyboard: TextInputType.url,
              ),
              CardTextField(
                controller: c.address,
                label: 'Address',
                icon: Icons.place_outlined,
                maxLines: 2,
                capitalization: TextCapitalization.sentences,
                helperText: _helper(CardField.address),
              ),
            ],
          ),
        ),
        if (withNote)
          PlannerSectionCard(
            title: 'Note',
            icon: Icons.sticky_note_2_outlined,
            child: CardTextField(
              controller: c.note,
              label: noteLabel,
              icon: Icons.edit_note,
              maxLines: 3,
              capitalization: TextCapitalization.sentences,
            ),
          ),
      ],
    );
  }
}
