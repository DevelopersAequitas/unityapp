/// Finds the user's own industry among [industries], by id and then by name.
class GetSelectableIndustriesUseCase {
  const GetSelectableIndustriesUseCase();

  Map<String, String> call(
    Map<String, String> industries, {
    String? ownId,
    String? ownName,
  }) {
    if (industries[ownId] case final match?) return {ownId!: match};
    final name = ownName?.trim() ?? '';
    if (name.isNotEmpty) {
      for (final MapEntry(:key, :value) in industries.entries) {
        if (_normalize(value) == _normalize(name)) return {key: value};
      }
    }
    if (ownId == null || ownId.isEmpty) return const {};
    return {ownId: name.isEmpty ? 'My industry' : name};
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
}
