import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/profile/data/models/profile_model.dart';

void main() {
  test('reads the saved industry from a nested user profile', () {
    final profile = ProfileModel.fromJson({
      'data': {
        'id': 'profile-1',
        'display_name': 'Peer',
        'main_business_category_id': null,
        'main_business_category': '',
        'user': {
          'main_business_category_id': 42,
          'main_business_category': {'id': 42, 'name': 'Manufacturing'},
        },
      },
    });

    expect(profile.mainBusinessCategoryId, 42);
    expect(profile.mainBusinessCategory, 'Manufacturing');
  });
}
