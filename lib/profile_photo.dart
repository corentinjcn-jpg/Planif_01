import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Choisit une photo dans la galerie (ou en prend une avec l'appareil photo) et la réduit en petit carré (≈ 8 Ko) pour le profil.
/// Retourne null si l'utilisateur annule ou si l'image est illisible.
Future<Uint8List?> pickProfilePhoto([ImageSource source = ImageSource.gallery]) async {
  final picked = await ImagePicker()
      .pickImage(source: source,
      preferredCameraDevice: CameraDevice.front, maxWidth: 800, maxHeight: 800, imageQuality: 80);
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final im = img.bakeOrientation(decoded);
  final side = im.width < im.height ? im.width : im.height;
  final square = img.copyCrop(im,
      x: (im.width - side) ~/ 2, y: (im.height - side) ~/ 2, width: side, height: side);
  final small = img.copyResize(square, width: 192, height: 192);
  return Uint8List.fromList(img.encodeJpg(small, quality: 72));
}
