part of '../peers_talk.dart';

const _people = [
  ('Asha', 'Export consultant', 'Ahmedabad'),
  ('Amit', 'Industrial design', 'Pune'),
  ('Neha', 'Sustainable packaging', 'Surat'),
  ('Dev', 'Freight logistics', 'Mumbai'),
  ('Riya', 'Retail partnerships', 'Delhi'),
  ('Jay', 'Product engineering', 'Vadodara'),
  ('Mira', 'Business finance', 'Rajkot'),
  ('You', 'Preview profile', 'Peers Global'),
];
const _me = 7;
const _topics = ['Networking', 'Manufacturing', 'Startups', 'Finance'];
const _scopes = ['Public', 'Circle', 'Chapter', 'Private'];

enum _Role { listener, speaker, moderator, host }

class _Room {
  _Room(
    this.name,
    this.topic,
    this.scope,
    this.category, {
    this.date,
    this.mine = false,
    this.global = false,
    this.handAllowed = true,
    this.chatAllowed = true,
    Set<int>? speakers,
    Set<int>? mods,
    Set<int>? guests,
  }) : stage = {if (!mine) 0, if (!mine) 1, ...?speakers, ...?mods},
       moderators = {...?mods},
       invited = {...?guests},
       host = mine ? _me : 0;
  final String name, topic, scope, category;
  final bool mine, global, handAllowed, chatAllowed;
  DateTime? date;
  bool reminder = false, ended = false;
  int host;
  final Set<int> stage, moderators, invited;
  final hands = <int>{}, muted = <int>{}, removed = <int>{};
  final messages = <(int, String)>[];
  String reaction = '';
  int get count => (mine ? invited.union(stage).length : 7) - removed.length;
  _Role role(int i) => i == host
      ? _Role.host
      : moderators.contains(i)
      ? _Role.moderator
      : stage.contains(i)
      ? _Role.speaker
      : _Role.listener;
}

String _when(BuildContext context, DateTime d) =>
    '${MaterialLocalizations.of(context).formatMediumDate(d)} · ${TimeOfDay.fromDateTime(d).format(context)}';
void _notice(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
