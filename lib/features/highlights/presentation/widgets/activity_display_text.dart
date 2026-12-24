final _speedActivity = RegExp(
  r'speed[_\s-]*(?:collaboration|networking)',
  caseSensitive: false,
);

String activityDisplayText(String text) =>
    text.replaceAll(_speedActivity, 'Speed Networking');
