import 'dart:io';

import 'package:flutter/material.dart';

void main() {
  final files = [
    r'lib\screen\referrals_screen.dart',
    r'lib\services\profile_service.dart',
    r'lib\screen\deal_form_screen.dart',
    r'lib\screen\add_impect_screen.dart',
    r'lib\features\testimonials\presentation\widgets\testimonial_card.dart',
    r'lib\features\p2p_meetings\presentation\widgets\p2p_meeting_card.dart',
    r'lib\features\testimonials\data\models\testimonial_dto.dart',
    r'lib\features\requirements\presentation\widgets\my_requirement_card.dart',
    r'lib\features\requirements\presentation\widgets\requirement_attachments.dart',
  ];

  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) continue;
    String content = file.readAsStringSync();
    
    // Check if it contains the url
    if (content.contains('https://peersunity.com/api/v1')) {
      // Replace
      if (path.contains('profile_service.dart')) {
         content = content.replaceAll(
           "'https://peersunity.com/api/v1'", 
           "ApiEndpoints.baseUrl"
         );
      } else {
         content = content.replaceAll(
           "'https://peersunity.com/api/v1", 
           "'\${ApiEndpoints.baseUrl}"
         );
      }
      
      // Add import if missing
      if (!content.contains('api_endpoints.dart')) {
        // find first import and insert before it
        final importIdx = content.indexOf('import ');
        if (importIdx != -1) {
          content = "${content.substring(0, importIdx)}import 'package:unity/core/constants/api_endpoints.dart';\n${content.substring(importIdx)}";
        } else {
          content = "import 'package:unity/core/constants/api_endpoints.dart';\n$content";
        }
      }
      
      file.writeAsStringSync(content);
      debugPrint('Updated $path');
    }
  }
}
