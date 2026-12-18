import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps shop-front photos in the app's own documents folder, so they survive
/// restarts and aren't lost if the user clears their camera roll.
class PhotoStore {
  Directory? _dir;

  /// Photos are only supported on mobile/desktop, not on web.
  bool get isAvailable => _dir != null;

  Future<void> init() async {
    if (kIsWeb) return;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/visit_photos');
    await dir.create(recursive: true);
    _dir = dir;
  }

  /// Copies the picked/taken photo into app storage and returns its file name.
  Future<String> save(String sourcePath, String visitId) async {
    final dir = _dir;
    if (dir == null) {
      throw StateError('Photo storage is not available on this platform');
    }
    final dot = sourcePath.lastIndexOf('.');
    final ext = dot >= 0 ? sourcePath.substring(dot) : '.jpg';
    final name = '$visitId$ext';
    await File(sourcePath).copy('${dir.path}/$name');
    return name;
  }

  /// Full path for a stored photo name, or null if it can't be shown.
  String? pathFor(String? fileName) {
    final dir = _dir;
    if (dir == null || fileName == null) return null;
    return '${dir.path}/$fileName';
  }
}
