import 'package:enough_mail/enough_mail.dart' show MediaType;
import 'package:file/file.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../domain/device_attachments.dart';
import '../domain/file_name.dart';
import '../domain/message.dart';
import '../domain/platform_services.dart';
import '../domain/result.dart';
import 'attachment_cache.dart';
import 'attachment_crypto.dart';

/// The files added from the device (#416), one per copy in [AttachmentStorage.drafts] under a random name: the
/// attachment's id. Out of the cache: never evicted nor emptied with it, and the launch removes those no Bozza names.
// ponytail: the copies are plain files in the app's private folder, not encrypted like the cache: the original is on
// the device already; encrypt them with the cache key if backups of the app folder ever count.
@LazySingleton(as: DeviceAttachments)
class DeviceAttachmentFiles(final AttachmentStorage _storage) implements DeviceAttachments {
  static final _id = RegExp(r'^[0-9a-f]{32}$');

  @override
  Future<Result<ForwardedAttachment>> add(PickedFile file) async {
    try {
      final bytes = await file.read();
      final name = safeFileName(file.name);
      final id = hex(randomBytes(16));
      await _storage.drafts.childFile(id).writeAsBytes(bytes, flush: true);
      return Ok(
        ForwardedAttachment(
          null,
          Attachment(id: id, name: name, size: bytes.length, mimeType: MediaType.guessFromFileName(name).text),
        ),
      );
    } on Exception catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<Result<Uint8List>> bytes(String id) async {
    try {
      if (!_id.hasMatch(id)) return Err(UnexpectedFailure('not a device attachment: $id'));
      return Ok(await _storage.drafts.childFile(id).readAsBytes());
    } on Exception catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<void> remove(ForwardedAttachment attachment) async {
    final id = attachment.attachment.id;
    if (attachment.sourceMessageId != null || !_id.hasMatch(id)) return;
    try {
      await _storage.drafts.childFile(id).delete();
    } on FileSystemException catch (e) {
      // Gone already, or held open: the next launch removes what no Bozza names.
      debugPrint('[attachments] device copy left, $e');
    }
  }
}
