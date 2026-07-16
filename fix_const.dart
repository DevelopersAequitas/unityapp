import 'dart:io';

void main() async {
  final dir = Directory('lib');
  if (!dir.existsSync()) {
    print('Error: run this from the root of the project (where lib/ is).');
    return;
  }

  int filesChanged = 0;
  int constsRemoved = 0;

  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    String content = file.readAsStringSync();
    String originalContent = content;

    int index = 0;
    while (true) {
      index = content.indexOf('const ', index);
      if (index == -1) break;

      // Find the next parenthesis open after 'const '
      int openParen = content.indexOf('(', index);
      int nextSemicolon = content.indexOf(';', index);
      
      if (openParen == -1 || (nextSemicolon != -1 && nextSemicolon < openParen)) {
        index += 6;
        continue;
      }

      // Find the matching closing parenthesis
      int closeParen = _findMatchingParen(content, openParen);
      if (closeParen == -1) {
        index += 6;
        continue;
      }

      // Check if this const block contains AppColor
      String block = content.substring(index, closeParen + 1);
      if (block.contains('AppColor.')) {
        // Remove the 'const ' keyword
        content = content.substring(0, index) + content.substring(index + 6);
        constsRemoved++;
        // Do not increment index because we just removed 6 characters, so the next search can start from here
      } else {
        index += 6;
      }
    }

    if (content != originalContent) {
      file.writeAsStringSync(content);
      filesChanged++;
      print('Fixed: ${file.path}');
    }
  }

  print('\nDone! Removed $constsRemoved "const" keywords across $filesChanged files.');
}

int _findMatchingParen(String text, int openPos) {
  int count = 1;
  for (int i = openPos + 1; i < text.length; i++) {
    if (text[i] == '(') count++;
    else if (text[i] == ')') count--;
    
    if (count == 0) return i;
  }
  return -1;
}
