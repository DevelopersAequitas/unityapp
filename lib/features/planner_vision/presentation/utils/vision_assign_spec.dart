import 'vision_form_spec.dart';

/// The form for placing an idea into one of the four priority slots.
class VisionAssignSpec {
  const VisionAssignSpec._();

  static VisionFormSpec build({required bool later}) {
    return VisionFormSpec(
      title: 'Make a priority',
      intro: later
          ? 'This is a longer ambition. Define a first step for the next 12 months.'
          : 'Choose the slot. A filled slot is replaced, and its idea stays on the board.',
      saveLabel: 'Save priority',
      fields: [
        const VisionField(
          'slot',
          'Slot',
          type: VisionFieldType.choice,
          options: ['1', '2', '3', '4'],
          required: true,
        ),
        VisionField(
          'first_step',
          'First step in 12 months',
          hint: 'Reach ₹1 crore',
          required: later,
        ),
      ],
    );
  }
}
