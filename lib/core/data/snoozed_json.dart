import 'dart:convert';

import '../domain/snoozed.dart';
import '../domain/synced_settings.dart';

/// The key of the voce of a Conversazione posticipata in the Impostazioni di Postino.
String snoozeKey(String accountId, String conversationId) => '$snoozeSettingPrefix$accountId/$conversationId';

/// The voce: `{"until":<ms>}`, and once back `{"until":<ms>,"returnedAt":<ms>}`, with
/// `"moved":true` when the Provider has it back; ms since epoch, UTC.
String encodeSnoozed(Snoozed s) => jsonEncode({
  'until': s.until.millisecondsSinceEpoch,
  if (s.returnedAt case final back?) 'returnedAt': back.millisecondsSinceEpoch,
  if (s.moved) 'moved': true,
});

/// The voce [json]; null when missing or malformed. Unknown fields are ignored, for voci of a newer version.
Snoozed? decodeSnoozed(String? json) {
  if (json == null) return null;
  try {
    final fields = jsonDecode(json);
    return switch (fields) {
      {'until': final int until, 'returnedAt': final int back} => Snoozed(
        until: _at(until),
        returnedAt: _at(back),
        moved: fields['moved'] == true,
      ),
      {'until': final int until} => Snoozed(until: _at(until)),
      _ => null,
    };
  } on FormatException {
    return null;
  } on ArgumentError {
    // A number no date has.
    return null;
  }
}

DateTime _at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
