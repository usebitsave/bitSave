import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../app/app.locator.dart';
import '../core/data/models/media_model.dart';
import '../core/data/models/user_model.dart';
import '../core/utils/local_store_dir.dart';
import '../core/utils/local_stotage.dart';
import '../state.dart';

/// Picks, stores and exposes the user's profile picture.
///
/// The Rust backend has no avatar/media upload endpoint yet, so for now the
/// picked image is copied into the app documents directory and its path is
/// kept in local storage (`LocalStorageDir.lastImage`) and on the global
/// [profile] user (`picture.url`). Avatars display it via `ProfilePicture`.
/// TODO(backend): upload to the future media endpoint and store the
/// returned URL in `picture.url` instead of the local path.
class ProfilePictureService {
  final ImagePicker _picker = ImagePicker();
  final LocalStorage _storage = locator<LocalStorage>();

  static const String _fileName = 'profile_picture.jpg';

  /// Lets the user pick an image from the gallery, saves a copy locally and
  /// applies it to [profile]. Returns the saved path, or null if the picker
  /// was cancelled.
  Future<String?> pickAndSaveProfilePicture() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final documents = await getApplicationDocumentsDirectory();
    final destination = File('${documents.path}/$_fileName');
    await File(picked.path).copy(destination.path);

    await _storage.save(LocalStorageDir.lastImage, destination.path);
    _applyPicture(destination.path);
    return destination.path;
  }

  /// Re-applies a previously saved picture, if its file still exists.
  /// Safe to call on every startup.
  Future<void> loadSavedProfilePicture() async {
    try {
      final saved = await _storage.fetch(LocalStorageDir.lastImage);
      final path = saved as String?;
      if (path != null && path.isNotEmpty && File(path).existsSync()) {
        _applyPicture(path);
      }
    } catch (e) {
      debugPrint('Could not load saved profile picture: $e');
    }
  }

  /// Removes the saved picture file, its stored path and [profile] picture.
  Future<void> clearProfilePicture() async {
    try {
      final saved = await _storage.fetch(LocalStorageDir.lastImage);
      final path = saved as String?;
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    } catch (e) {
      debugPrint('Could not delete profile picture file: $e');
    }
    await _storage.delete(LocalStorageDir.lastImage);
    _applyPicture(null);
  }

  void _applyPicture(String? path) {
    // User has no copyWith; round-trip through JSON so the ValueNotifier
    // publishes a new instance and listeners rebuild.
    final updated = User.fromJson(profile.value.toJson());
    updated.picture = path == null ? null : Picture(url: path);
    profile.value = updated;
  }
}
