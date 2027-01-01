import 'dart:convert';

/// Where a synced folder's next delta round starts: its Etichetta id and its `@odata.deltaLink`.
typedef FolderLink = ({String label, String link});

/// The sync cursor of a Microsoft Account, opaque to the core: the `@odata.deltaLink` of the folder delta
/// ([folders]: folders new, renamed or deleted) and, by Graph folder id, the message delta of each synced folder.
/// [relist]: the synced folders are to be listed again, changed or not.
class const GraphCursor(final String folders, final Map<String, FolderLink> messages, {final bool relist = false}) {
  /// 2: Posta indesiderata is synced (#413). An older cursor starts over with the initial sync, which notifies
  /// nothing: taken in by an incremental one, its old junk would all be new mail.
  /// 3: the Cestino is synced (#318). A cursor of version 2 goes on, with [relist]: the Cestino, which never notifies,
  /// starts as a new folder, and nothing else is downloaded again.
  static const _version = 3;
  static const _withoutTrash = 2;

  String encode() => jsonEncode({
    'version': _version,
    'folders': folders,
    'messages': {
      for (final MapEntry(:key, :value) in messages.entries) key: {'label': value.label, 'link': value.link},
    },
  });

  /// Null for a cursor that is not one (another Provider's, corrupted, or of an older version): the caller redoes the initial sync.
  static GraphCursor? decode(String cursor) {
    try {
      final j = jsonDecode(cursor) as Map<String, dynamic>;
      final version = j['version'];
      if (version != _version && version != _withoutTrash) return null;
      return GraphCursor(j['folders'] as String, {
        for (final MapEntry(:key, :value) in (j['messages'] as Map<String, dynamic>).entries)
          key: (label: (value as Map<String, dynamic>)['label'] as String, link: value['link'] as String),
      }, relist: version == _withoutTrash);
    } on Object catch (_) {
      return null;
    }
  }
}
