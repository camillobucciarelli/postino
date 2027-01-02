import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../../core/domain/device_attachments.dart';
import '../../../core/domain/file_name.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/platform_services.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/send_limit.dart';
import '../../../i18n/strings.g.dart';

/// The attachments of a composition (#37, #416): Allega file adds the files picked from the device while the estimate
/// stays within the Provider's limit, Rimuovi takes one away with its copy. Every change is in the Bozza before the
/// next step: a chip shown is saved, a copy is deleted only once no saved Bozza names it.
mixin ComposerAttachments<T extends StatefulWidget> on State<T> {
  final _files = GetIt.I<DeviceAttachments>();

  /// A forward's attachments (#37) and the files added from the device (#416), in order.
  List<ForwardedAttachment> attachments = const [];

  /// Set while Allega file runs (picker and copies): Invia would leave without the files still being copied, and a
  /// second Allega file would pass the limit check beside it.
  bool attaching = false;

  /// While the engine prepares the message the attachments are fixed.
  bool get sending;

  /// The biggest message the Account's Provider accepts ([sendLimitBytes]), null when no Account is chosen.
  int? get sendLimit;

  /// The HTML body as written, for the size estimate.
  String get body;

  /// Saves the Bozza as it stands; completes once it is written.
  Future<void> save();

  /// Shows why a file was left out.
  void showError(String message);

  /// Allega file: the files picked join the Bozza one by one; those that would go over [sendLimit], or cannot be
  /// read, are left out and the banner says so.
  Future<void> attach() async {
    if (sending || attaching) return;
    setState(() => attaching = true);
    try {
      await (copying = _attach());
    } finally {
      if (mounted) setState(() => attaching = false);
    }
  }

  /// The Bozza opened with [saved]: their copies stay while the composition is open.
  void openAttachments(List<ForwardedAttachment> saved) => _files.hold(attachments = saved);

  /// The composition closed and [lastSave] ended: the copies no Bozza names go.
  Future<void> closeAttachments(Future<void> lastSave) async {
    try {
      await lastSave;
    } finally {
      await _files.release(attachments);
    }
  }

  /// Runs [send] with the copies held: closing the composition meanwhile does not delete what it still reads.
  Future<R> sendingAttachments<R>(Future<R> Function() send) async {
    final sent = attachments;
    _files.hold(sent);
    try {
      return await send();
    } finally {
      await _files.release(sent);
    }
  }

  int _total(ForwardedAttachment added) => attachments.fold(added.attachment.size, (sum, a) => sum + a.attachment.size);

  /// The files being picked and copied into the Bozza: whoever takes the composition's place waits for them.
  Future<void> copying = Future.value();

  Future<void> _attach() async {
    final t = context.t.composizione;
    final List<PickedFile> picked;
    try {
      picked = await GetIt.I<FilePicker>().pick();
    } on Object catch (_) {
      if (mounted) showError(t.attachPickFailed);
      return;
    }
    if (!mounted || picked.isEmpty) return;
    await _copy(picked);
  }

  Future<void> _copy(List<PickedFile> picked) async {
    final t = context.t.composizione;
    final limit = sendLimit;
    final tooLarge = <String>[];
    String? failed;
    for (final file in picked) {
      final total = attachments.fold(file.size, (sum, a) => sum + a.attachment.size);
      if (limit != null && estimatedMimeBytes(total, body) > limit) {
        tooLarge.add(t.quotedName(name: safeFileName(file.name)));
        continue;
      }
      final added = await _files.add(file);
      // Closed meanwhile: no Bozza will name the copy.
      if (!mounted) {
        if (added case Ok(:final value)) await _files.release([value]);
        return;
      }
      switch (added) {
        case Ok(:final value) when limit != null && estimatedMimeBytes(_total(value), body) > limit:
          // It grew after the check: the copy goes, the file counts as over the limit.
          await _files.release([value]);
          tooLarge.add(t.quotedName(name: safeFileName(file.name)));
        case Ok(:final value):
          setState(() => attachments = [...attachments, value]);
          // Saved now: a composition closed during the next copy keeps the chips it showed. Refused, it is logged as for
          // any edit, and the files left go on: the next save has them all.
          await save().onError<Object>((e, s) => FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s)));
          if (!mounted) return;
        case Err():
          failed = t.attachFailed(name: safeFileName(file.name));
      }
    }
    final error = tooLarge.isEmpty
        ? failed
        : t.attachmentTooLarge(n: tooLarge.length, names: tooLarge.join(', '), mb: limit! ~/ (1024 * 1024));
    if (error != null) showError(error);
  }

  /// Rimuovi: the copy of a file from the device goes once the Bozza without it is saved, so no saved Bozza names a
  /// missing file.
  Future<void> removeAttachment(ForwardedAttachment a) async {
    if (sending) return;
    setState(() => attachments = [...attachments]..remove(a));
    await save();
    await _files.release([a]);
  }
}
