import 'dart:typed_data';

import 'message.dart';
import 'platform_services.dart';
import 'result.dart';

/// The files added from the device to a Bozza (#416): copied into the app's folder, so the Bozza keeps them offline and
/// after the original moves; a [ForwardedAttachment] without `sourceMessageId` names its copy.
abstract interface class DeviceAttachments() {
  /// Interfaccia: nessuno stato da costruire.
  this;

  /// Reads [file] and keeps a copy of it; never throws, a read or write error is an [UnexpectedFailure].
  Future<Result<ForwardedAttachment>> add(PickedFile file);

  /// The bytes of the copy [id]; an [UnexpectedFailure] once it is gone (never NotFound: that would drop the Bozza).
  Future<Result<Uint8List>> bytes(String id);

  /// Deletes the copy of [attachment], if it is a file from the device; a forwarded one has none. Never throws.
  Future<void> remove(ForwardedAttachment attachment);
}
