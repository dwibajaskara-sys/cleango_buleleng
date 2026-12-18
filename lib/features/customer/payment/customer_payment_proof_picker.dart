import 'package:image_picker/image_picker.dart';

abstract interface class CustomerPaymentProofPicker {
  Future<String?> pickImage(ImageSource source);
}

class ImagePickerCustomerPaymentProofPicker
    implements CustomerPaymentProofPicker {
  ImagePickerCustomerPaymentProofPicker({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<String?> pickImage(ImageSource source) async {
    final image = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    return image?.path;
  }
}
