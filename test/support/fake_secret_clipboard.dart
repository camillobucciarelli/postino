import 'package:postino/core/domain/secret_clipboard.dart';

/// Records every copy instead of touching the OS's clipboard.
class FakeSecretClipboard() implements SecretClipboard {
  /// What was copied, in order.
  final copied = <String>[];

  /// While set, a copy throws it: the OS refused.
  Object? failure;

  @override
  Future<void> copy(String text) async {
    if (failure case final f?) throw f;
    copied.add(text);
  }
}
