import 'package:image_picker/image_picker.dart';

import '../models/picked_media.dart';

/// Thin wrapper over image_picker so the blocs depend on an interface that the
/// tests can fake.
class MediaPickerService {
  MediaPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<PickedMedia?> pickImage() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
      maxWidth: 2400,
    );
    if (file == null) return null;
    return PickedMedia.fromPath(file.path);
  }

  Future<PickedMedia?> pickVideo() async {
    final XFile? file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return null;
    return PickedMedia.fromPath(file.path);
  }
}
