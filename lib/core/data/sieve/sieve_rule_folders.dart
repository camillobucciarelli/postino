import 'package:enough_mail/enough_mail.dart' show ImapClient, Mailbox, ReturnOption;

import '../../domain/mail_action.dart';
import '../../domain/result.dart';
import '../../domain/rules/rule_content.dart';
import '../imap/imap_failure.dart';
import '../imap/imap_folder_create.dart';
import '../imap/imap_folders.dart';
import '../imap/imap_moves.dart';
import '../imap/imap_session.dart';

/// The folders of the Account as its Regole need them, over the IMAP connection of [_session].
class SieveRuleFolders(final ImapSession _session) {
  late final moves = ImapMoves(_session, (c, name) => ensureFolder(c, name, () => _boxes(c)));

  /// Every folder, with its role.
  Future<List<ImapFolder>> list(ImapClient c) async => imapFolders(await _boxes(c));

  /// The path of the folder where [content] puts a message, null when it stays. Archivio and the Cestino are created
  /// when the Account has none; the folder of an Etichetta deleted elsewhere is a [RejectedFailure].
  Future<String?> pathFor(ImapClient c, RuleContent content) async {
    if (content.labelId == null && !content.archive && !content.delete) return null;
    final folders = await list(c);
    if (content.labelId case final id?) {
      final folder = folders.where((f) => f.label?.id == id).firstOrNull;
      return folder?.path ?? (throw const ImapFailed(RejectedFailure('the folder of the Etichetta is gone')));
    }
    return (await moves.folderFor(c, folders, content.delete ? Placement.trash : Placement.archive)).path;
  }

  Future<List<Mailbox>> _boxes(ImapClient c) =>
      c.listMailboxes(recursive: true, returnOptions: _session.specialUse ? [ReturnOption.specialUse()] : null);
}
