import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery, UpdateKind;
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
import 'attachment_key_store.dart';
import 'postino_database.dart';

/// The files added from the device (#416), one per copy in [AttachmentStorage.drafts] under a random name: the
/// attachment's id. Out of the cache: never evicted nor emptied with it. Encrypted as the cache, with its key.
@LazySingleton(as: DeviceAttachments)
class DeviceAttachmentFiles(final AttachmentStorage _storage, final AttachmentKeyStore _keys, final PostinoDatabase _db)
    implements DeviceAttachments {
  /// Marks an encrypted copy. Versions up to 1.7.0 left theirs in clear under the bare 32 digits: the name, saved in
  /// the Bozza, tells the two apart, so a damaged encrypted copy never passes for one in clear.
  static const _sealed = 'enc-';
  static final _id = RegExp('^($_sealed)?[0-9a-f]{32}\$');

  /// How many open compositions use each copy.
  final _held = <String, int>{};
  StreamSubscription<void>? _deletions;

  @override
  Future<Result<ForwardedAttachment>> add(PickedFile file) async {
    final id = '$_sealed${hex(randomBytes(16))}';
    // Before the copy exists: no cleanup finds it with neither a Bozza nor a composition.
    _held[id] = 1;
    try {
      final bytes = await file.read();
      final name = safeFileName(file.name);
      final sealed = (await cryptAttachment(encryptAttachment, bytes, await _keys.keys))!;
      await _storage.drafts.childFile(id).writeAsBytes(sealed, flush: true);
      return Ok(
        ForwardedAttachment(
          null,
          Attachment(id: id, name: name, size: bytes.length, mimeType: MediaType.guessFromFileName(name).text),
        ),
      );
    } on Exception catch (e, s) {
      _held.remove(id);
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<Result<Uint8List>> bytes(String id) async {
    try {
      if (!_id.hasMatch(id)) return Err(UnexpectedFailure('not a device attachment: $id'));
      final stored = await _storage.drafts.childFile(id).readAsBytes();
      if (!id.startsWith(_sealed)) return Ok(stored);
      final plain = await cryptAttachment(decryptAttachment, stored, await _keys.keys);
      return plain == null ? Err(UnexpectedFailure('damaged device attachment: $id')) : Ok(plain);
    } on Exception catch (e, s) {
      return Err(UnexpectedFailure(e, s));
    }
  }

  @override
  Future<void> remove(ForwardedAttachment attachment) async {
    final id = attachment.attachment.id;
    if (!attachment.fromDevice || !_id.hasMatch(id)) return;
    _held.remove(id);
    try {
      // Moved to another Bozza meanwhile (Annulla gives it a new Message-ID), or not saved without it.
      if ((await _db.draftsDao.deviceAttachmentIds()).contains(id)) return;
      await _delete(_storage.drafts.childFile(id));
    } on Object catch (e) {
      debugPrint('[attachments] device copy left, ${e.runtimeType}');
    }
  }

  @override
  void hold(Iterable<ForwardedAttachment> attachments) {
    for (final a in attachments.where((a) => a.fromDevice)) {
      _held.update(a.attachment.id, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  @override
  Future<void> release(Iterable<ForwardedAttachment> attachments) async {
    final device = [...attachments.where((a) => a.fromDevice)];
    for (final a in device) {
      final n = (_held[a.attachment.id] ?? 1) - 1;
      n > 0 ? _held[a.attachment.id] = n : _held.remove(a.attachment.id);
    }
    if (device.isNotEmpty) await _sweep();
  }

  /// Every way a Bozza goes ends in a delete on its table: sent, dropped elsewhere, its Account removed here or on
  /// another device. After the commit, so a Bozza that only moved still names its copies.
  @override
  void start() => _deletions ??= _db
      .tableUpdates(TableUpdateQuery.onTable(_db.drafts, limitUpdateKind: UpdateKind.delete))
      .listen((_) => unawaited(_sweep()));

  @override
  Future<void> stop() async {
    await _deletions?.cancel();
    _deletions = null;
  }

  /// Deletes the copies that neither a Bozza nor an open composition uses.
  // ponytail: a Bozza deleted elsewhere in the instant between its reading and [hold] opens without its files.
  Future<void> _sweep() async {
    try {
      // Before the Bozze are read: a composition closed meanwhile has just saved its own.
      final held = {..._held.keys};
      final files = await _storage.drafts.list().toList();
      final named = await _db.draftsDao.deviceAttachmentIds();
      for (final f in files) {
        final id = f.basename;
        if (held.contains(id) || _held.containsKey(id) || named.contains(id)) continue;
        await _delete(f);
      }
    } on Object catch (e) {
      debugPrint('[attachments] cleanup: ${e.runtimeType}');
    }
  }

  static Future<void> _delete(FileSystemEntity copy) async {
    try {
      await copy.delete();
    } on FileSystemException catch (e) {
      // Gone already, or held open: the next cleanup removes what no Bozza names.
      debugPrint('[attachments] device copy left, ${e.runtimeType}');
    }
  }
}
