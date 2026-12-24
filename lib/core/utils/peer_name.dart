/// Accounts without a name arrive from the server blank, or get one of these
/// stand-in words in our models. Lists of peers leave them out.
const Set<String> _placeholderNames = {
  '',
  'null',
  'unknown',
  'peer',
  'member',
  'peer member',
  'peers member',
  'peers global member',
  'fellow peer',
};

/// True when [name] is a person's own name, not a stand-in.
bool hasRealPeerName(String? name) {
  final clean = (name ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  return !_placeholderNames.contains(clean.toLowerCase());
}
