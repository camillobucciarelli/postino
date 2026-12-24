import 'dart:typed_data';

import 'message.dart';
import 'platform_services.dart';
import 'result.dart';

/// The files added from the device to a Bozza (#416): copied, encrypted, into the app's folder, so the Bozza keeps them offline and
/// after the original moves; a [ForwardedAttachment] without `sourceMessageId` names its copy.
abstract interface class DeviceAttachments() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Reads [file] and keeps a copy of it; never throws, a read or write error is an [UnexpectedFailure].
  Future<Result<ForwardedAttachment>> add(PickedFile file);

  /// The bytes of the copy [id]; an [UnexpectedFailure] once it is gone (never NotFound: that would drop the Bozza).
  Future<Result<Uint8List>> bytes(String id);

  /// Deletes the copy of [attachment] unless a saved Bozza or an open composition uses it, if it is a file from the device; a forwarded one
  /// has none. Never throws.
  Future<void> remove(ForwardedAttachment attachment);

  /// An open composition uses these copies: they stay even if their Bozza goes, as the next edit saves it again. [add]
  /// holds its own.
  void hold(Iterable<ForwardedAttachment> attachments);

  /// The composition closed or gave these up, its last save written: deletes the copies nothing uses any more. Never
  /// throws.
  Future<void> release(Iterable<ForwardedAttachment> attachments);

  /// From here a copy goes as soon as no Bozza names it. In the app only: a background isolate does not see the open
  /// compositions, and what it leaves goes with the app's next cleanup.
  void start();

  /// Ends what [start] began.
  Future<void> stop();
}
