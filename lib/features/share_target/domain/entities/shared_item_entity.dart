import 'package:equatable/equatable.dart';

enum SharedItemKind { text, image, video, file }

/// What another app shared with Peers: words, a file, or a file with words.
class SharedItemEntity extends Equatable {
  const SharedItemEntity({required this.kind, this.text = '', this.path});

  final SharedItemKind kind;
  final String text;
  final String? path;

  /// Posts take photos and videos, not documents.
  bool get canPost => kind != SharedItemKind.file;

  @override
  List<Object?> get props => [kind, text, path];
}
