import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:mime/mime.dart';
import 'package:bhumilestari_mobile/services/api_exception.dart';

class ReviewPhoto {
  ReviewPhoto._(this.name, this.bytes, this.mimeType);
  final String name;
  final Uint8List bytes;
  final String mimeType;
  static const maxCount = 3;
  static const maxBytes = 2 * 1024 * 1024;

  static Future<ReviewPhoto> fromFile(XFile file) async {
    if (await file.length() > maxBytes) {
      throw const ApiException(message: 'Ukuran tiap foto maksimal 2 MB.');
    }
    return fromBytes(file.name, await file.readAsBytes());
  }

  static Future<ReviewPhoto> fromBytes(String name, Uint8List bytes) async {
    if (bytes.length > maxBytes) {
      throw const ApiException(message: 'Ukuran tiap foto maksimal 2 MB.');
    }
    final mime = lookupMimeType('', headerBytes: bytes);
    if (!{'image/jpeg', 'image/png', 'image/webp'}.contains(mime)) {
      throw const ApiException(
        message: 'Format foto harus JPG, PNG, atau WEBP.',
      );
    }
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 256);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
    } on Object {
      throw const ApiException(message: 'Foto rusak atau tidak dapat dibaca.');
    }
    return ReviewPhoto._(name, bytes, mime!);
  }
}

typedef ReviewPhotoPicker = Future<List<XFile>> Function();
typedef ReviewPhotoLoader = Future<ReviewPhoto> Function(XFile file);

Future<List<XFile>> pickReviewPhotos() => openFiles(
  acceptedTypeGroups: const [
    XTypeGroup(
      label: 'Foto ulasan',
      extensions: ['jpg', 'jpeg', 'png', 'webp'],
      mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
      uniformTypeIdentifiers: [
        'public.jpeg',
        'public.png',
        'org.webmproject.webp',
      ],
    ),
  ],
);
