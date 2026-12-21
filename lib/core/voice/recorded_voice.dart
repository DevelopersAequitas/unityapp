import 'package:equatable/equatable.dart';

/// A finished voice recording stored in a temporary file on the device.
class RecordedVoice extends Equatable {
  final String path;
  final int seconds;

  const RecordedVoice({required this.path, required this.seconds});

  @override
  List<Object?> get props => [path, seconds];
}
