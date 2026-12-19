import 'package:image_picker/image_picker.dart';

abstract interface class ProfileAvatarPicker {
  Future<XFile?> pickImage(ImageSource source);
}

class ImagePickerProfileAvatarPicker implements ProfileAvatarPicker {
  ImagePickerProfileAvatarPicker({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<XFile?> pickImage(ImageSource source) =>
      _imagePicker.pickImage(source: source, requestFullMetadata: false);
}
