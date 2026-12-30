import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:crawford_school_app/core/services/firebase_initializer.dart';

class UploadedImageResult {
  final String url;
  final String path;
  final int sizeBytes;
  final String contentType;
  final String fileName;

  const UploadedImageResult({
    required this.url,
    required this.path,
    required this.sizeBytes,
    required this.contentType,
    this.fileName = '',
  });
}

class PickedAttachment {
  final String name;
  final Uint8List bytes;
  final String contentType;

  const PickedAttachment({
    required this.name,
    required this.bytes,
    required this.contentType,
  });
}

class StorageService {
  StorageService._();

  static final ImagePicker _picker = ImagePicker();
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB images
  static const int maxDocumentSizeBytes = 10 * 1024 * 1024; // 10 MB docs

  static Future<XFile?> pickImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    return _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 82,
    );
  }

  static Future<List<XFile>> pickMultipleImages() async {
    return _picker.pickMultiImage(
      maxWidth: 1400,
      maxHeight: 1400,
      imageQuality: 84,
    );
  }

  static Future<PickedAttachment?> pickDocumentOrImage() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Unable to read selected file bytes.');
    }
    if (bytes.lengthInBytes > maxDocumentSizeBytes) {
      throw Exception('Attachment size must be 10 MB or smaller.');
    }
    return PickedAttachment(
      name: file.name,
      bytes: bytes,
      contentType: _inferContentType(file.name),
    );
  }

  static String _inferContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static Future<UploadedImageResult> uploadImageFile({
    required XFile file,
    required String storageFolder,
    required String fileNamePrefix,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Selected image file is empty.');
    }
    if (bytes.lengthInBytes > maxFileSizeBytes) {
      throw Exception('Image size must be 5 MB or smaller.');
    }

    final lowerName = file.name.toLowerCase();
    String ext = 'jpg';
    String contentType = 'image/jpeg';
    if (lowerName.endsWith('.png')) {
      ext = 'png';
      contentType = 'image/png';
    } else if (lowerName.endsWith('.webp')) {
      ext = 'webp';
      contentType = 'image/webp';
    }

    final safePrefix = fileNamePrefix
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final fileName =
        '${safePrefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final path = '$storageFolder/$fileName';
    final ref = FirebaseInitializer.storage.ref(path);

    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    final url = await ref.getDownloadURL();
    return UploadedImageResult(
      url: url,
      path: path,
      sizeBytes: bytes.lengthInBytes,
      contentType: contentType,
      fileName: fileName,
    );
  }

  static Future<UploadedImageResult> uploadAttachmentBytes({
    required PickedAttachment attachment,
    required String storageFolder,
    required String fileNamePrefix,
  }) async {
    await FirebaseInitializer.ensureInitialized();
    if (attachment.bytes.isEmpty) {
      throw Exception('Selected attachment is empty.');
    }
    if (attachment.bytes.lengthInBytes > maxDocumentSizeBytes) {
      throw Exception('Attachment size must be 10 MB or smaller.');
    }

    final safeName = attachment.name
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final safePrefix = fileNamePrefix
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final fileName =
        '${safePrefix}_${DateTime.now().millisecondsSinceEpoch}_$safeName';
    final path = '$storageFolder/$fileName';
    final ref = FirebaseInitializer.storage.ref(path);

    await ref.putData(
      attachment.bytes,
      SettableMetadata(contentType: attachment.contentType),
    );
    final url = await ref.getDownloadURL();
    return UploadedImageResult(
      url: url,
      path: path,
      sizeBytes: attachment.bytes.lengthInBytes,
      contentType: attachment.contentType,
      fileName: attachment.name,
    );
  }
}
