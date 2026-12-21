enum VisionFieldType { text, multiline, choice, year, dateTime }

class VisionField {
  final String key;
  final String label;
  final String hint;
  final VisionFieldType type;
  final List<String> options;
  final bool required;

  const VisionField(
    this.key,
    this.label, {
    this.hint = '',
    this.type = VisionFieldType.text,
    this.options = const [],
    this.required = false,
  });
}

/// A titled list of questions. One spec drives every guided-plan form.
class VisionFormSpec {
  final String title;
  final String intro;
  final String saveLabel;
  final List<VisionField> fields;

  const VisionFormSpec({
    required this.title,
    required this.fields,
    this.intro = '',
    this.saveLabel = 'Save',
  });
}
