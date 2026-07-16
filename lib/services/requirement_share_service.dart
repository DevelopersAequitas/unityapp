import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:unity/features/requirements/domain/entities/requirement.dart';
import 'package:unity/core/constants/app_environment.dart';

class RequirementShareService {
  RequirementShareService._();
  static final RequirementShareService instance = RequirementShareService._();

  Future<Uint8List> generateImageBytes(GlobalKey key) async {
    // Wait for the widget to be rendered
    await Future.delayed(const Duration(milliseconds: 300));

    final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) throw Exception('Could not find share card boundary');

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) throw Exception('Could not generate image data');

    return byteData.buffer.asUint8List();
  }

  Future<void> shareRequirement({
    required GlobalKey key,
    required Requirement requirement,
    required String shareText,
  }) async {
    final imageBytes = await generateImageBytes(key);
    final tempDir = await getTemporaryDirectory();
    final fileName = 'requirement_${requirement.subject.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
    final file = await File('${tempDir.path}/$fileName').create();
    await file.writeAsBytes(imageBytes);

    final shareUrl = 'https://${AppEnvironment.appDomain}/share?type=requirement&id=${requirement.id}';
    await SharePlus.instance.share(
      ShareParams(
        text: '$shareText\n\nView details: $shareUrl',
        files: [XFile(file.path)],
      ),
    );
  }

  Future<void> saveRequirementImage({
    required GlobalKey key,
    required Requirement requirement,
  }) async {
    final imageBytes = await generateImageBytes(key);
    final fileName = 'requirement_${requirement.subject.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';
    
    await FileSaver.instance.saveAs(
      name: fileName,
      bytes: imageBytes,
      fileExtension: 'png',
      mimeType: MimeType.png,
    );
  }
}
