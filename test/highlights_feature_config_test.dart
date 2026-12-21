import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/home/data/models/timeline_cards_config_model.dart';

void main() {
  const leadership = 'leadership_opportunities_enabled';
  const awards = 'award_opportunities_enabled';
  test('Highlights follows features even when timeline flags disagree', () {
    final config = TimelineCardsConfig.fromJson({
      'data': {
        'features': {
          leadership: true,
          awards: false,
          'events_spotlight_enabled': true,
        },
        'timeline_cards': {
          leadership: false,
          awards: true,
          'events_spotlight_enabled': false,
        },
      },
    });
    expect(config.leadershipOpportunitiesEnabled, isTrue);
    expect(config.awardOpportunitiesEnabled, isFalse);
    expect(config.eventsSpotlightEnabled, isFalse);
    expect(TimelineCardsConfig.fromJson(config.toJson()), config);
  });

  test('leadership alone triggers a config change', () {
    expect(
      const TimelineCardsConfig(leadershipOpportunitiesEnabled: true),
      isNot(const TimelineCardsConfig()),
    );
  });

  test('old timeline flags cannot enable Highlights entries', () {
    final config = TimelineCardsConfig.fromJson({
      'data': {
        'timeline_cards': {leadership: true, awards: true},
      },
    });
    expect(config.leadershipOpportunitiesEnabled, isFalse);
    expect(config.awardOpportunitiesEnabled, isFalse);
  });
}
