import 'dart:io';

import 'package:flutter/foundation.dart';

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    debugPrint('No lib directory');
    return;
  }

  final allFiles = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.path.replaceAll('\\', '/'))
      .toList();

  final fileContents = <String, String>{};
  for (final file in allFiles) {
    fileContents[file] = File(file).readAsStringSync();
  }

  final unusedFiles = <String>[];
  
  for (final file in allFiles) {
    if (file.endsWith('main.dart')) continue;
    
    final fileName = file.split('/').last;
    
    bool isImported = false;
    for (final entry in fileContents.entries) {
      if (entry.key == file) continue;
      
      final content = entry.value;
      if (content.contains(fileName)) {
        isImported = true;
        break;
      }
    }
    
    if (!isImported) {
      unusedFiles.add(file);
    }
  }

  debugPrint('Potentially unused files (${unusedFiles.length}):');
  for (final file in unusedFiles) {
    debugPrint(file);
  }
}
