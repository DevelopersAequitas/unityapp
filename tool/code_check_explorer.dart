// ignore_for_file: avoid_print, unused_local_variable
import 'dart:io';
import 'dart:convert';

class Issue {
  final String severity;
  final String message;
  final String filePath;
  final int line;
  final int column;
  final String errorCode;

  Issue({
    required this.severity,
    required this.message,
    required this.filePath,
    required this.line,
    required this.column,
    required this.errorCode,
  });

  @override
  String toString() {
    return '$severity • $message • $filePath:$line:$column • $errorCode';
  }
}

class TreeNode {
  final String name;
  final String relativePath;
  final bool isDirectory;
  final List<TreeNode> children = [];
  final List<Issue> issues = [];

  int errorCount = 0;
  int warningCount = 0;
  int infoCount = 0;

  TreeNode({
    required this.name,
    required this.relativePath,
    required this.isDirectory,
  });

  void addIssue(Issue issue) {
    issues.add(issue);
    _incrementCounts(issue.severity);
  }

  void _incrementCounts(String severity) {
    if (severity == 'error') {
      errorCount++;
    } else if (severity == 'warning') {
      warningCount++;
    } else if (severity == 'info') {
      infoCount++;
    }
  }

  void aggregateCounts() {
    for (var child in children) {
      child.aggregateCounts();
      errorCount += child.errorCount;
      warningCount += child.warningCount;
      infoCount += child.infoCount;
    }
  }

  String get statusIndicator {
    if (errorCount > 0) return '🔴';
    if (warningCount > 0) return '🟡';
    if (infoCount > 0) return '🔵';
    return '🟢';
  }

  String get countsSummary {
    final parts = <String>[];
    if (errorCount > 0) parts.add('$errorCount error${errorCount > 1 ? 's' : ''}');
    if (warningCount > 0) parts.add('$warningCount warning${warningCount > 1 ? 's' : ''}');
    if (infoCount > 0) parts.add('$infoCount lint${infoCount > 1 ? 's' : ''}');
    if (parts.isEmpty) return 'Clean';
    return parts.join(', ');
  }
}

void main(List<String> arguments) async {
  String? analyzeFilePath;
  bool useMarkdown = false;

  for (var arg in arguments) {
    if (arg == '--markdown' || arg == '-m') {
      useMarkdown = true;
    } else if (!arg.startsWith('-')) {
      analyzeFilePath = arg;
    }
  }

  List<String> lines = [];

  if (analyzeFilePath != null) {
    final file = File(analyzeFilePath);
    if (await file.exists()) {
      // Try UTF-16 first, fallback to UTF-8
      try {
        lines = await file.readAsLines(encoding: utf8);
      } catch (_) {
        lines = await file.readAsLines(encoding: systemEncoding);
      }
    } else {
      print('Error: Analysis file not found: $analyzeFilePath');
      exit(1);
    }
  } else {
    // Read from standard input
    print('Reading from stdin (paste flutter analyze output and press Ctrl+D / Ctrl+Z)...');
    final content = await utf8.decoder.bind(stdin).join();
    lines = const LineSplitter().convert(content);
  }

  final issues = parseIssues(lines);
  final root = buildDirectoryTree(Directory('lib'), issues);
  root.aggregateCounts();

  if (useMarkdown) {
    printMarkdownTree(root);
  } else {
    printTerminalTree(root);
  }

  printSummary(issues, useMarkdown);
}

List<Issue> parseIssues(List<String> lines) {
  final issues = <Issue>[];
  // Regex to match flutter analyze output:
  // [severity] • [message] • [file_path]:[line]:[column] • [error_code]
  // e.g., "  error • Expected to find ')' • lib/main.dart:10:5 • expected_token"
  // or "  error - Expected to find ')' - lib/main.dart:10:5 - expected_token"
  final regex = RegExp(r'^\s*([a-z]+)\s*[-•]\s*(.*?)\s*[-•]\s*(.*?):(\d+):(\d+)\s*[-•]\s*(.*)$');

  for (var line in lines) {
    final match = regex.firstMatch(line);
    if (match != null) {
      final severity = match.group(1)!.trim();
      final message = match.group(2)!.trim();
      final filePath = match.group(3)!.trim().replaceAll('\\', '/');
      final lineNum = int.parse(match.group(4)!);
      final colNum = int.parse(match.group(5)!);
      final errorCode = match.group(6)!.trim();

      issues.add(Issue(
        severity: severity,
        message: message,
        filePath: filePath,
        line: lineNum,
        column: colNum,
        errorCode: errorCode,
      ));
    }
  }
  return issues;
}

TreeNode buildDirectoryTree(Directory rootDir, List<Issue> issues) {
  final workspacePath = Directory.current.path.replaceAll('\\', '/');
  
  String getRelativePath(String absolutePath) {
    var rel = absolutePath.replaceAll('\\', '/');
    if (rel.startsWith(workspacePath)) {
      rel = rel.substring(workspacePath.length);
    }
    if (rel.startsWith('/')) {
      rel = rel.substring(1);
    }
    return rel;
  }

  final rootNode = TreeNode(
    name: 'lib',
    relativePath: 'lib',
    isDirectory: true,
  );



  // First, recursively build all directories and files in lib
  void traverse(Directory dir, TreeNode parentNode) {
    try {
      final entities = dir.listSync().toList()
        ..sort((a, b) {
          // Directories first, then files alphabetically
          if (a is Directory && b is! Directory) return -1;
          if (a is! Directory && b is Directory) return 1;
          return a.path.compareTo(b.path);
        });

      for (var entity in entities) {
        final name = entity.path.split(Platform.pathSeparator).last;
        final relPath = getRelativePath(entity.path);

        if (entity is Directory) {
          // Skip hidden directories
          if (name.startsWith('.')) continue;
          final dirNode = TreeNode(
            name: name,
            relativePath: relPath,
            isDirectory: true,
          );
          parentNode.children.add(dirNode);
          traverse(entity, dirNode);
        } else if (entity is File) {
          if (!name.endsWith('.dart')) continue;
          final fileNode = TreeNode(
            name: name,
            relativePath: relPath,
            isDirectory: false,
          );
          parentNode.children.add(fileNode);
        }
      }
    } catch (_) {}
  }

  traverse(rootDir, rootNode);

  // Map issues to file nodes
  void attachIssues(TreeNode node) {
    if (node.isDirectory) {
      for (var child in node.children) {
        attachIssues(child);
      }
    } else {
      // Find issues matching this file path
      final fileIssues = issues.where((i) => i.filePath == node.relativePath);
      for (var issue in fileIssues) {
        node.addIssue(issue);
      }
    }
  }

  attachIssues(rootNode);
  return rootNode;
}

void printTerminalTree(TreeNode node, [String prefix = '']) {
  final hasIssues = node.errorCount > 0 || node.warningCount > 0 || node.infoCount > 0;
  final colorReset = '\x1B[0m';
  String nodeColor = '';
  
  if (node.errorCount > 0) {
    nodeColor = '\x1B[31m'; // Red
  } else if (node.warningCount > 0) {
    nodeColor = '\x1B[33m'; // Yellow
  } else if (node.infoCount > 0) {
    nodeColor = '\x1B[34m'; // Blue
  } else {
    nodeColor = '\x1B[32m'; // Green
  }

  final icon = node.statusIndicator;
  final label = hasIssues ? '$nodeColor${node.name}$colorReset ($icon ${node.countsSummary})' : node.name;

  print('$prefix$label');

  if (node.isDirectory) {
    for (var i = 0; i < node.children.length; i++) {
      final child = node.children[i];
      final isLast = i == node.children.length - 1;
      final newPrefix = prefix + (isLast ? '    ' : '│   ');
      final branch = isLast ? '└── ' : '├── ';
      printTerminalTree(child, prefix + branch);
    }
  }
}

void printMarkdownTree(TreeNode node, [String prefix = '']) {
  final hasIssues = node.errorCount > 0 || node.warningCount > 0 || node.infoCount > 0;
  
  String decoration = '';
  if (node.errorCount > 0) {
    decoration = ' **(🔴 ${node.countsSummary})**';
  } else if (node.warningCount > 0) {
    decoration = ' *(🟡 ${node.countsSummary})*';
  } else if (node.infoCount > 0) {
    decoration = ' *(🔵 ${node.countsSummary})*';
  }

  final fileLink = '[${node.name}](file:///${Directory.current.absolute.path.replaceAll('\\', '/')}/${node.relativePath})';
  final label = node.isDirectory ? '**${node.name}/**' : fileLink;

  print('$prefix$label$decoration');

  if (node.isDirectory) {
    for (var i = 0; i < node.children.length; i++) {
      final child = node.children[i];
      final isLast = i == node.children.length - 1;
      final newPrefix = prefix + (isLast ? '    ' : '│   ');
      final branch = isLast ? '└── ' : '├── ';
      printMarkdownTree(child, prefix + branch);
    }
  }
}

void printSummary(List<Issue> issues, bool useMarkdown) {
  print('\n' + '=' * 60 + '\n');
  if (issues.isEmpty) {
    print('🎉 No issues found! Your codebase is clean.');
    return;
  }

  final errors = issues.where((i) => i.severity == 'error').toList();
  final warnings = issues.where((i) => i.severity == 'warning').toList();
  final lints = issues.where((i) => i.severity == 'info').toList();

  print('Analysis Summary:');
  print('🔴 Errors:   ${errors.length}');
  print('🟡 Warnings: ${warnings.length}');
  print('🔵 Lints:    ${lints.length}');
  print('Total:       ${issues.length} issue${issues.length > 1 ? 's' : ''}');
  print('\n' + '=' * 60 + '\n');

  // Group by file
  final grouped = <String, List<Issue>>{};
  for (var issue in issues) {
    grouped.putIfAbsent(issue.filePath, () => []).add(issue);
  }

  for (var file in grouped.keys) {
    print('${useMarkdown ? '**$file**' : file}:');
    for (var issue in grouped[file]!) {
      final icon = issue.severity == 'error' ? '🔴' : (issue.severity == 'warning' ? '🟡' : '🔵');
      final loc = '${issue.line}:${issue.column}';
      if (useMarkdown) {
        print('  * $icon [L$loc](file:///${Directory.current.absolute.path.replaceAll('\\', '/')}/$file#L${issue.line}) - `${issue.errorCode}`: ${issue.message}');
      } else {
        print('  $icon L$loc [${issue.errorCode}]: ${issue.message}');
      }
    }
    print('');
  }
}
