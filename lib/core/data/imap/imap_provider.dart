import 'dart:async';
import 'dart:io' show X509Certificate;

import 'package:enough_mail/enough_mail.dart' show ImapClient, Mailbox, ReturnOption;

import '../../domain/action_outcome.dart';
import '../../domain/draft_outcome.dart';
import '../../domain/mail_action.dart';
import '../../domain/mail_provider.dart';
import '../../domain/message.dart';
import '../../domain/platform_services.dart';
import '../../domain/provider_search_page.dart';
import '../../domain/result.dart';
import '../../domain/search_query.dart';
import '../../domain/sync_limit.dart';
import '../../domain/trash_purge.dart';
import '../message_id_of.dart';
import '../mime.dart';
import 'imap_actions.dart';
import 'imap_bodies.dart';
import 'imap_changes.dart';
import 'imap_conversations.dart';
import 'imap_cursor.dart';
import 'imap_drafts.dart';
import 'imap_failure.dart';
import 'imap_folder_create.dart';
import 'imap_folder_search.dart';
import 'imap_folder_sync.dart';
import 'imap_folders.dart';
import 'imap_idle.dart';
import 'imap_lookup.dart';
import 'imap_message_parser.dart';
import 'imap_moves.dart';
import 'imap_purge.dart';
import 'imap_search.dart';
import 'imap_sent.dart';
import 'imap_session.dart';
import 'imap_threads.dart';
import 'imap_trash.dart';
import 'password_credentials.dart';
import 'smtp_sender.dart';

/// IMAP adapter (ADR 0002) for iCloud and generic IMAP Accounts, one per Account, the password in the keychain.
/// Folders are Etichette ([LabelKind.cartella]); a message's id is `cartella/UIDVALIDITY/UID`.
class ImapProvider(
  final String _accountId,

  /// The Account's address: the user name, and the participant left out when threading.
  final String _address,
  final SecureStore _keychain,
  final Clock _clock, {
  final ImapConnector _connect = connectImap,
  final bool Function(X509Certificate)? _onBadCertificate,
  final ImapIdle _idle = imapIdle,
  SmtpConnector smtpConnect = connectSmtp,

  /// Whether a sent message is APPENDed to Inviati: false for a Provider that files its SMTP submissions itself.
  final bool appendToSent = true,

  /// The Message-ID of a message by its Provider id, from the app's cache: how an Azione finds a message whose UID
  /// is gone.
  final MessageIdOf? _messageIdOf,

  /// The Provider ids of the messages in the app's cache: those outside the sync window (a whole Conversazione
  /// opened) get their flags followed too (#185).
  final Future<Iterable<String>> Function()? _storedIds,

  /// The headers in the app's cache, for the replies a sync has no time to look up (#427).
  final StoredHeaders? _headers,

  /// How long the search of one folder may take (#208).
  final Duration _searchTimeout = const Duration(seconds: 6),
}) implements MailProvider {
  this
    : _session = ImapSession(_accountId, _address, _keychain, connect: _connect, onBadCertificate: _onBadCertificate),
      _smtp = SmtpSender(_accountId, _address, _keychain, connect: smtpConnect, onBadCertificate: _onBadCertificate);

  final ImapSession _session;
  final SmtpSender _smtp;
  late final _folders = ImapFolderSync(_session);
  late final _lookup = ImapLookup(_session);
  late final _changes = ImapChanges(_session, _folders, _lookup, _clock, _headers);
  late final _actions = ImapActions(
    _session,
    _lookup,
    ImapMoves(_session, (c, name) => ensureFolder(c, name, () => _boxes(c, _session))),
    ImapPurge(_session, _messageIdOf ?? (_) async => null),
    (c) => _list(c, _session),
    _messageIdOf ?? (_) async => null,
  );

  late final _search = ImapFolderSearch(
    _session,
    _clock,
    (found, related) => _thread(found, found, related),
    _related,
    timeout: _searchTimeout,
  );
  late final _fetched = ImapBodies(_session);
  late final _conversations = ImapConversations(_session, _address);
  late final _drafts = ImapDrafts(_session);
  late final _sent = ImapSent(_session, _smtp, _drafts, appendToSent: appendToSent);

  /// Logs out; the next call logs in again.
  Future<void> close() => _session.close();

  @override
  Future<Result<void>> refreshAuth() => imapGuard(() => _session.run((_) async {}));

  @override
  Future<Result<SyncBatch>> initialSync({SyncPage? onPage, bool resume = false}) => imapGuard(
    () => _session.run((c) async {
      final folders = await _list(c, _session);
      final since = _since;
      final all = <ImapParsed>[];
      final states = <String, FolderState>{};
      for (final f in folders) {
        final delta = await unlessGone(
          () => _folders.window(
            c,
            f,
            since,
            onPage: onPage == null ? null : (page) => onPage(_thread(page, [...all, ...page]), _bodies(page)),
          ),
        );
        if (delta == null) continue;
        all.addAll(delta.messages);
        states[f.path] = delta.state;
      }
      return SyncBatch(
        cursor: ImapCursor(states).encode(),
        labels: _labels(folders),
        messages: _thread(all, all, await _related(c, folders, all)),
        bodies: _bodies(all),
      );
    }),
  );

  /// Logs in first: a refused login wins over an unreadable [cursor], which is [NotFoundFailure].
  @override
  Future<Result<SyncBatch>> incrementalSync(String cursor, {SyncLimit? limit}) => imapGuard(
    () => _session.run((c) async {
      // One answer for every folder, with what tells an unchanged one (#427): only with QRESYNC a deletion shows too.
      final listed = _listed(await _boxes(c, _session, status: _session.listStatus && _session.qresync));
      final was = ImapCursor.decode(cursor) ?? (throw const ImapFailed(NotFoundFailure()));
      final stored = await _storedIds?.call() ?? const <String>[];
      final change = await _changes.read(c, listed, was, _since, stored: stored, limit: limit);
      return SyncBatch(
        cursor: change.cursor.encode(),
        labels: _labels([for (final l in listed) l.folder]),
        messages: [
          for (final m in _thread(change.messages, change.messages, change.related))
            if (change.settled[m.id] case final id?) withConversation(m, id) else m,
        ],
        removedMessageIds: change.removed,
        bodies: _bodies(change.messages),
        awaitingRetry: !change.whole,
      );
    }),
  );

  /// The id of the message with [messageId] in the first synced folder holding it, null if none does: the Azioni
  /// use it when a message's UID is gone (moved elsewhere, T5).
  Future<Result<String?>> findByMessageId(String messageId) =>
      imapGuard(() => _session.run((c) async => _lookup.byMessageId(c, await _list(c, _session), messageId)));

  @override
  Stream<ChangeSignal> get changes async* {
    final credentials = await PasswordCredentials.read(_keychain, _accountId);
    if (credentials == null) {
      yield ChangeSignal.down;
      return;
    }
    final s = credentials.servers.imap;
    yield* _idle(
      host: s.host,
      port: s.port,
      security: s.security,
      user: _address,
      password: () async => (await PasswordCredentials.read(_keychain, _accountId))?.password ?? credentials.password,
      onBadCertificate: _onBadCertificate,
      connect: _connect,
    );
  }

  /// [ImapFolderSearch] over the folders; the threading is the syncs'.
  @override
  Future<Result<ProviderSearchPage>> search(
    SearchQuery query, {
    String? pageToken,
    Set<String> stored = const {},
  }) async {
    if (imapSearchCriteria(query) == null) return const Ok(ProviderSearchPage());
    return imapGuard(() => _search.page((c) => _list(c, _session), query, pageToken, stored));
  }

  /// CREATE, idempotent on the name: a folder already there is returned.
  @override
  Future<Result<Label>> createLabel(String name) =>
      imapGuard(() => _session.run((c) async => _labelOf(await ensureFolder(c, name, () => _boxes(c, _session)))));

  @override
  Future<Result<MessageBody>> fetchBody(String messageId) => imapGuard(() => _fetched.body(messageId));

  @override
  Future<Result<List<Message>>> fetchConversation(String conversationId) =>
      imapGuard(() => _session.run((c) async => _conversations.fetch(c, await _list(c, _session), conversationId)));

  /// Conditional (ADR 0008): the message is read once, compared and written only if needed.
  @override
  Future<Result<ActionOutcome>> applyAction(
    String messageId,
    MailAction action, {
    Object? expected,
    Future<void> Function()? beforeWrite,
  }) => imapGuard(() => _session.run((c) => _actions.apply(c, messageId, action, expected, beforeWrite)));

  @override
  Future<Result<TrashedIds>> trash() => imapGuard(
    // Not on the connection of the syncs, which hold it for minutes: what comes to the Cestino meanwhile must stay.
    () => _session.apart((c, own) async => ImapTrash(own).list(c, await _list(c, own))),
  );

  @override
  int get purgeBatch => ImapTrash.batch;

  @override
  Future<TrashPurge> purgeTrash(
    Set<String> messageIds, {
    required Future<Set<String>> Function(Set<String> messageIds) confirm,
  }) async {
    final deleted = <String>{};
    final done = await imapGuard<void>(
      () => _session.run(
        (c) async => ImapTrash(_session).purge(c, await _list(c, _session), messageIds, confirm, deleted),
      ),
    );
    return TrashPurge(
      deleted: deleted,
      failure: switch (done) {
        Ok() => null,
        Err(:final failure) => failure,
      },
    );
  }

  @override
  Future<Result<AttachmentBytes>> fetchAttachment(
    String messageId,
    String attachmentId, {
    void Function(double done)? onProgress,
    Future<void>? cancel,
  }) => imapGuard(() => _fetched.attachment(messageId, attachmentId, onProgress: onProgress, cancel: cancel));

  /// [threadId] is not needed: on IMAP the Conversazione comes from `References`, already in [raw].
  @override
  Future<Result<String>> send(
    String messageId,
    String raw, {
    String? threadId,
    bool submitted = false,
    Future<void> Function()? onSubmitted,
  }) => imapGuard(() => _sent.send(messageId, raw, submitted: submitted, onSubmitted: onSubmitted));

  @override
  Future<Result<DraftOutcome>> saveDraft(OutgoingMessage draft, {required bool isNew, String? expected}) =>
      imapGuard(() async {
        final raw = switch (await renderMimeFetching(draft, _clock.now(), fetchAttachment)) {
          Ok(:final value) => value,
          // Never NotFound: the sync engine would drop the Bozza; it stays pending and is retried.
          Err(failure: NotFoundFailure()) => throw const ImapFailed(UnexpectedFailure('forwarded attachment gone')),
          Err(:final failure) => throw ImapFailed(failure),
        };
        return _drafts.save(draft, raw, isNew: isNew, expected: expected);
      });

  @override
  Future<Result<void>> deleteDraft(String messageId) => imapGuard(() => _drafts.delete(messageId));

  DateTime get _since => _clock.now().subtract(syncWindow);

  /// The synced folders (all of them), the inbox first: its page is the first the user sees.
  Future<List<ImapFolder>> _list(ImapClient c, ImapSession session) async => [
    for (final l in _listed(await _boxes(c, session))) l.folder,
  ];

  static List<ListedFolder> _listed(List<Mailbox> boxes) {
    final byPath = {for (final b in boxes) b.path: b};
    final folders = [for (final f in imapFolders(boxes)) (folder: f, status: byPath[f.path]!)];
    return [
      ...folders.where((l) => l.folder.role == FolderRole.inbox),
      ...folders.where((l) => l.folder.role != FolderRole.inbox),
    ];
  }

  /// Every folder, with `RETURN (SPECIAL-USE)` where announced: a plain LIST may leave the roles out (RFC 6154 §2).
  /// [status]: with what tells whether it changed, where LIST-STATUS is announced. [session]: the one of [c], whose login
  /// says what the server announces.
  Future<List<Mailbox>> _boxes(ImapClient c, ImapSession session, {bool status = false}) {
    final options = [
      if (session.specialUse) ReturnOption.specialUse(),
      if (status) ReturnOption.status(['UIDNEXT', 'UIDVALIDITY', 'HIGHESTMODSEQ']),
    ];
    return c.listMailboxes(recursive: true, returnOptions: options.isEmpty ? null : options);
  }

  static Label _labelOf(ImapFolder f) => f.label ?? Label(id: f.labelId, name: f.path, kind: LabelKind.cartella);

  static List<Label> _labels(List<ImapFolder> folders) => [for (final f in folders) ?f.label];

  /// [messages] threaded over [known] and the [related] headers looked up on the server.
  List<Message> _thread(List<ImapParsed> messages, List<ImapParsed> known, [List<ThreadInput> related = const []]) =>
      threadMessages(
        [for (final p in messages) threadInput(p)],
        known: [for (final p in known) threadInput(p), ...related],
        address: _address,
      );

  Future<List<ThreadInput>> _related(ImapClient c, List<ImapFolder> folders, List<ImapParsed> messages) {
    final inputs = [for (final p in messages) threadInput(p)];
    return _lookup.related(c, folders, inputs, inputs);
  }

  static Map<String, MessageBody> _bodies(List<ImapParsed> messages) => {
    for (final p in messages) p.message.id: ?p.body,
  };
}
