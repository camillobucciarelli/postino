// Microsoft Graph as seen over HTTP: the token endpoint and a simulated Outlook.com mailbox (folders, messages,
// delta queries), shaped like the responses of test/fixtures/graph.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart' show contains, expect, lessThanOrEqualTo;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/message_id_of.dart';
import 'package:postino/core/data/microsoft/graph_delta.dart';
import 'package:postino/core/data/microsoft/microsoft_provider.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/mailbox.dart';
import 'package:postino/core/domain/message.dart';

import '../core/domain/mail_provider_contract.dart';
import 'fake_platform.dart';
import 'graph_mime.dart';
import 'graph_recorded.dart';
import 'graph_search_eval.dart';

typedef _Folder = ({String name, String? parent, String? wellKnown});

/// [hasArchive]: whether the mailbox has Graph's `archive` folder, which appears (as Outlook.com's does) with the first move.
/// [filterCap]: the most messages its delta answers with `$filter` (Graph's is [GraphDelta.filterCap]).
class GraphHarness({
  String access = 'EwB.initial',
  final bool hasArchive = true,
  final int filterCap = GraphDelta.filterCap,
  final MessageIdOf? messageIdOf,
}) extends ContractHarness {
  this : keychain = graphKeychain(access: access);

  final FakeSecureStore keychain;
  final requests = <http.Request>[];

  /// The waits the adapter asked for (throttling, a send looked for in Posta inviata), none really slept.
  final sleeps = <Duration>[];

  /// How many searches of Posta inviata must pass before a message `sendMail` accepted shows there: Graph files it
  /// asynchronously.
  int sentVisibleAfter = 0;

  /// The next `sendMail` is processed and then its answer is lost (the connection drops).
  bool loseNextSendAnswer = false;

  /// What `sendMail` answers instead of 202; the message is not sent.
  http.Response? sendRefusal;

  /// Messages accepted by `sendMail` and not yet in Posta inviata, with the searches they still wait.
  final _inFlight = <(Message, String, int)>[];
  var _created = 0;

  /// Whether `permanentDelete` exists: without it Graph answers 405.
  bool purgeSupported = true;

  /// The bodies of every `$batch`, and how many messages each page of Posta eliminata gives ([_page] by default).
  final batches = <Map<String, dynamic>>[];
  int trashPage = _page;

  /// What a request of a `$batch` answers instead of being served, by its url; null: served.
  Map<String, Object?>? Function(String url)? batchAnswer;

  /// How many times `sendMail` was called.
  int get sendMailCalls => requests.where((r) => graphPath(r) == 'sendMail').length;

  final _accepted = {'EwB.initial', 'EwB.refreshed'};
  var _authBroken = false;
  var _offline = false;

  /// The folders by Graph id; the display names are the Italian ones of an Outlook.com mailbox.
  final _folders = <String, _Folder>{
    'f-inbox': (name: 'Posta in arrivo', parent: null, wellKnown: 'inbox'),
    'f-sent': (name: 'Posta inviata', parent: null, wellKnown: 'sentitems'),
    'f-drafts': (name: 'Bozze', parent: null, wellKnown: 'drafts'),
    'f-deleted': (name: 'Posta eliminata', parent: null, wellKnown: 'deleteditems'),
    'f-junk': (name: 'Posta indesiderata', parent: null, wellKnown: 'junkemail'),
    'f-outbox': (name: 'Posta in uscita', parent: null, wellKnown: 'outbox'),
    'f-viaggi': (name: 'Viaggi', parent: null, wellKnown: null),
  };

  /// The folder of each system Etichetta; any other Etichetta id is a folder id.
  static const _system = {
    inboxLabelId: 'f-inbox',
    sentLabelId: 'f-sent',
    draftLabelId: 'f-drafts',
    trashLabelId: 'f-deleted',
    spamLabelId: 'f-junk',
  };

  /// Each message and the folder it is in.
  final _mailbox = <String, (Message, String)>{};

  /// The search by category answers 400.
  bool categoriesRefused = false;

  /// While set, the search by category answers only once it completes.
  Future<void>? categoriesGate;

  /// The Outlook categories of the messages that have some, by id.
  final categories = <String, List<String>>{};

  /// How many times each message changed: its `@odata.etag`.
  final _versions = <String, int>{};

  /// Every change, in order: (sequence number, folder id, message id); a folder change has no message id.
  final _log = <(int, String, String?)>[];
  var _seq = 0;

  /// Bumped by [expireCursors]: every link of an older epoch is a 410.
  var _epoch = 0;

  /// The adapter's clock: the messages of the contract (January 2026) are inside its 90 days.
  static final now = DateTime.utc(2026, 3);

  /// Tiny pages exercise `@odata.nextLink`.
  static const _page = 2;

  @override
  late final MailProvider provider = MicrosoftProvider(
    graphAccount,
    keychain,
    MockClient(_handle),
    FakeClock(now),
    client: graphTestClient,
    sleep: (d) async => sleeps.add(d),
    filterCap: filterCap,
    messageIdOf: messageIdOf,
  );

  @override
  String get viaggiId => 'f-viaggi';

  @override
  LabelKind get createdKind => LabelKind.cartella;

  @override
  bool get labelsAreFolders => true;

  @override
  bool get trashesUnknownDraft => true;

  @override
  String folderUnderTrash() {
    createFolderElsewhere('f-vecchi', 'Vecchi', parent: 'f-deleted');
    return 'f-vecchi';
  }

  /// The folder [m] goes to: the first of its `labelIds` with one, else the inbox.
  String _folderOf(Message m) =>
      m.labelIds.map((l) => _system[l] ?? (_folders.containsKey(l) ? l : null)).nonNulls.firstOrNull ?? 'f-inbox';

  /// Delivered again (same id), the message changes: its flags, or its folder, keeping its immutable id.
  @override
  void deliver(Message m) {
    final folder = _folderOf(m);
    final was = _mailbox[m.id]?.$2;
    _mailbox[m.id] = (m, folder);
    _versions[m.id] = (_versions[m.id] ?? 0) + 1;
    _seq++;
    if (was != null && was != folder) _log.add((_seq, was, m.id));
    _log.add((_seq, folder, m.id));
  }

  @override
  void removeRemotely(String id) {
    if (_mailbox.remove(id) case (_, final folder)) _log.add((++_seq, folder, id));
  }

  /// A folder created by another client.
  void createFolderElsewhere(String id, String name, {String? parent}) {
    _folders[id] = (name: name, parent: parent, wellKnown: null);
    _log.add((++_seq, id, null));
  }

  /// A search folder of another client (unread mail, say): it shows the messages of every folder, ids unchanged.
  void createSearchFolderElsewhere(String id, String name) {
    _search.add(id);
    createFolderElsewhere(id, name);
  }

  final _search = <String>{};

  /// A folder deleted by another client: Outlook moves it, with its messages, into Posta eliminata.
  void deleteFolderElsewhere(String id) {
    final f = _folders[id]!;
    _folders[id] = (name: f.name, parent: 'f-deleted', wellKnown: null);
    _log.add((++_seq, id, null));
  }

  @override
  void expireCursors() => _epoch++;

  @override
  void goOffline() => _offline = true;

  @override
  void breakAuth() {
    _authBroken = true;
    _accepted.clear();
  }

  /// The HTML body of the messages written through the API or delivered as Bozze, by id.
  final _html = <String, String>{};

  @override
  void deliverDraft(OutgoingMessage d) {
    final id = 'draft-${++_created}';
    deliver(
      Message(
        id: id,
        messageId: d.messageId,
        conversationId: 't-$id',
        labelIds: const [draftLabelId],
        isRead: true,
        isStarred: false,
        from: d.from,
        to: d.to,
        cc: d.cc,
        bcc: d.bcc,
        subject: d.subject,
        snippet: '',
        date: now,
      ),
    );
    _html[id] = d.body;
  }

  /// The Bozze in the mailbox: their Message-IDs.
  List<String> get draftMessageIds => [
    for (final (m, folder) in _mailbox.values)
      if (folder == 'f-drafts') m.messageId,
  ];

  /// A message in the folder with the well-known name [name] (`sentitems`, `drafts`).
  List<Message> inFolder(String name) {
    final id = _folders.entries.singleWhere((f) => f.value.wellKnown == name).key;
    return [
      for (final (m, folder) in _mailbox.values)
        if (folder == id) m,
    ];
  }

  /// `sendMail` (MIME as base64): 202, the copy in Posta inviata now or after [sentVisibleAfter] searches.
  http.Response _sendMail(http.Request r) {
    if (sendRefusal case final refusal?) return refusal;
    final (m, html) = graphMessageFromMime(graphMimeText(r.body), 'sent-${++_created}', sentLabelId, now);
    if (sentVisibleAfter == 0) {
      deliver(m);
      _html[m.id] = html;
    } else {
      _inFlight.add((m, html, sentVisibleAfter));
    }
    if (loseNextSendAnswer) {
      loseNextSendAnswer = false;
      throw http.ClientException('Connection closed before the answer');
    }
    return http.Response('', 202);
  }

  /// `POST /me/messages` (MIME as base64): a new Bozza.
  http.Response _createDraft(http.Request r) {
    final (m, html) = graphMessageFromMime(graphMimeText(r.body), 'draft-${++_created}', draftLabelId, now);
    deliver(m);
    _html[m.id] = html;
    return graphJson(_item(m, 'f-drafts', '', false), 201);
  }

  /// `DELETE /me/messages/{id}`: into Posta eliminata, the id kept; from there, into the recoverable items, out
  /// of sight.
  http.Response _trash(String id) {
    final (m, from) = _mailbox[id] ?? (null, '');
    if (m == null) return graphFixture('not_found');
    if (from == 'f-deleted') {
      removeRemotely(id);
      return http.Response('', 204);
    }
    deliver(_changed(m, isRead: m.isRead, starred: m.isStarred, folder: 'f-deleted'));
    return http.Response('', 204);
  }

  /// `POST /me/messages/{id}/permanentDelete`: gone, not into Posta eliminata.
  http.Response _purge(String id) {
    if (!purgeSupported) return http.Response('', 405);
    if (!_mailbox.containsKey(id)) return graphFixture('not_found');
    removeRemotely(id);
    return http.Response('', 204);
  }

  /// `POST /$batch`: each request answered on its own, the answers in no order, as Graph does. The `Prefer` of the batch
  /// does not reach them.
  http.Response _batch(http.Request r) {
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    batches.add(body);
    final asked = (body['requests'] as List).cast<Map<String, dynamic>>();
    expect(asked.length, lessThanOrEqualTo(20), reason: 'the most Graph takes');
    Map<String, Object?> answer(Map<String, dynamic> one) {
      expect((one['headers'] as Map<String, dynamic>)['Prefer'], contains('IdType="ImmutableId"'));
      final url = one['url'] as String;
      if (batchAnswer?.call(url) case final given?) return {'id': one['id'], ...given};
      final served = one['method'] == 'DELETE'
          ? _trash(RegExp(r'^/me/messages/([^/]+)$').firstMatch(url)![1]!)
          : _purge(RegExp(r'^/me/messages/(.+)/permanentDelete$').firstMatch(url)![1]!);
      return {
        'id': one['id'],
        'status': served.statusCode,
        if (served.body.isNotEmpty) 'body': jsonDecode(served.body),
      };
    }

    return graphJson({
      'responses': [for (final one in asked.reversed) answer(one)],
    });
  }

  /// `GET mailFolders/deleteditems/messages`: the messages of that folder alone, in pages of [trashPage].
  http.Response _listTrash(Map<String, String> q) {
    expect(q[r'$select'], 'id');
    final all = [
      for (final MapEntry(:key, :value) in _mailbox.entries)
        if (value.$2 == 'f-deleted') key,
    ];
    final offset = int.tryParse(q[r'$skiptoken'] ?? '') ?? 0;
    return graphJson({
      'value': [
        for (final id in all.skip(offset).take(trashPage)) {'id': id},
      ],
      if (offset + trashPage < all.length)
        '@odata.nextLink': Uri.https('graph.microsoft.com', '${graphApi}mailFolders/deleteditems/messages', {
          ...q,
          r'$skiptoken': '${offset + trashPage}',
        }).toString(),
    });
  }

  /// The file attachments of each message, in order: (id, name, bytes).
  final _attachments = <String, List<(String, String, List<int>)>>{};

  @override
  void attach(String messageId, String name, List<int> bytes) =>
      (_attachments[messageId] ??= []).add(('att-${(_attachments[messageId]?.length ?? 0) + 1}', name, bytes));

  /// Sees every request before it is answered: a change "elsewhere" can land in the middle of a sync.
  void Function(http.Request r)? onRequest;

  /// While set, every request waits for it: the slots are taken.
  Completer<void>? hold;

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    onRequest?.call(r);
    await hold?.future;
    if ((r.url.queryParameters[r'$filter'] ?? '').startsWith('categories/any')) await categoriesGate;
    if (_offline) throw http.ClientException('Failed host lookup');
    if (r.url.host == tokenHost) return graphFixture(_authBroken ? 'token_invalid_grant' : 'token_refresh');
    if (!_accepted.contains(r.headers['authorization']?.substring('Bearer '.length))) {
      return graphFixture('unauthorized');
    }
    final q = r.url.queryParameters;
    if (r.url.path == r'/v1.0/$batch') return _batch(r);
    return switch (graphPath(r).split('/')) {
      ['mailFolders'] when r.method == 'POST' => _create((jsonDecode(r.body) as Map<String, dynamic>)['displayName']),
      ['mailFolders'] => _children(null),
      ['mailFolders', 'delta'] => _folderDelta(q),
      ['mailFolders', final id, 'childFolders'] => _children(id),
      ['mailFolders', final id, 'messages', 'delta'] => _messageDelta(id, q),
      ['sendMail'] => _sendMail(r),
      ['messages'] when r.method == 'POST' => _createDraft(r),
      ['messages'] when (q[r'$filter'] ?? '').startsWith('categories/any') => _categorized(q[r'$filter']!),
      ['messages'] when q.containsKey(r'$search') || _stateFilter(q) => _searchAll(q),
      ['messages'] => _find(q),
      ['mailFolders', final id, 'messages'] when (q[r'$filter'] ?? '').startsWith('receivedDateTime') => _listWindow(
        id,
        q,
      ),
      ['mailFolders', 'deleteditems', 'messages'] when !q.containsKey(r'$filter') => _listTrash(q),
      ['mailFolders', final name, 'messages'] => _find(q, wellKnown: name),
      ['messages', final id, 'permanentDelete'] => _purge(id),
      ['messages', final id] when r.method == 'PATCH' => _patch(id, r),
      ['messages', final id] when r.method == 'DELETE' => _trash(id),
      ['messages', final id, 'move'] => _move(id, (jsonDecode(r.body) as Map<String, dynamic>)['destinationId']),
      ['messages', final id, 'attachments'] => _attachmentList(id),
      ['messages', final id, 'attachments', final att, r'$value'] => switch (_file(id, att)) {
        (_, _, final bytes)? => http.Response.bytes(bytes, 200),
        null => graphFixture('not_found'),
      },
      ['messages', final id] => switch (_mailbox[id]) {
        (final m, final folder) => graphJson(
          _item(m, folder, r.url.queryParameters[r'$select'] ?? '', _attachments[m.id] != null),
        ),
        null => graphFixture('not_found'),
      },
      ['mailFolders', final name] => switch ([
        for (final MapEntry(:key, :value) in _folders.entries)
          if (value.wellKnown == name) key,
      ]) {
        [final id] => graphJson({'id': id}),
        _ => graphFixture('not_found'),
      },
      final path => throw StateError('unexpected Graph request $path'),
    };
  }

  (String, String, List<int>)? _file(String message, String id) =>
      _attachments[message]?.where((a) => a.$1 == id).firstOrNull;

  http.Response _attachmentList(String id) => _mailbox.containsKey(id)
      ? graphJson({
          'value': [
            for (final (att, name, bytes) in _attachments[id] ?? const <(String, String, List<int>)>[])
              {
                '@odata.type': '#microsoft.graph.fileAttachment',
                'id': att,
                'name': name,
                'contentType': 'application/octet-stream',
                'size': bytes.length,
                'isInline': false,
              },
          ],
        })
      : graphFixture('not_found');

  /// A write of `isRead` or `flag`, honouring `If-Match`: another etag is a 412, nothing written.
  http.Response _patch(String id, http.Request r) {
    final (m, folder) = _mailbox[id] ?? (null, '');
    if (m == null) return graphFixture('not_found');
    if (r.headers['if-match'] case final etag? when etag != _etag(id)) return graphFixture('precondition_failed');
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    if (body['categories'] case final List<dynamic> all) categories[id] = all.cast();
    final starred = body['flag'] == null ? m.isStarred : (body['flag'] as Map)['flagStatus'] == 'flagged';
    deliver(_changed(m, isRead: body['isRead'] as bool? ?? m.isRead, starred: starred, folder: folder));
    return graphJson(_item(_mailbox[id]!.$1, folder, '', false));
  }

  /// The messages of any folder with the category of `categories/any(c:c eq '<name>')`.
  http.Response _categorized(String filter) {
    if (categoriesRefused) {
      return graphJson({
        'error': {'code': 'ErrorInvalidUrlQueryFilter'},
      }, 400);
    }
    final name = RegExp("eq '(.*)'").firstMatch(filter)![1];
    return graphJson({
      'value': [
        for (final (m, folder) in _mailbox.values)
          if (categories[m.id]?.contains(name) ?? false)
            {..._item(m, folder, '', false), 'categories': categories[m.id]},
      ],
    });
  }

  /// A move to a folder id or a well-known name (`archive` appears with its first use); the id stays.
  http.Response _move(String id, Object? destination) {
    final (m, _) = _mailbox[id] ?? (null, '');
    if (m == null) return graphFixture('not_found');
    if (destination == 'archive' && hasArchive && !_folders.containsKey('f-archive')) {
      _folders['f-archive'] = (name: 'Archivio', parent: null, wellKnown: 'archive');
      _log.add((++_seq, 'f-archive', null));
    }
    final to = _folders.entries.where((f) => f.key == destination || f.value.wellKnown == destination).firstOrNull;
    if (to == null) return graphFixture('not_found');
    deliver(_changed(m, isRead: m.isRead, starred: m.isStarred, folder: to.key));
    return graphJson(_item(_mailbox[id]!.$1, to.key, '', false), 201);
  }

  String _etag(String id) => 'W/"change-key-${_versions[id]}"';

  /// [m] with new flags, in [folder]: the Etichette are its folder's and the Stella.
  Message _changed(Message m, {required bool isRead, required bool starred, required String folder}) {
    final label = _system.entries.where((e) => e.value == folder).map((e) => e.key).firstOrNull ?? folder;
    return Message(
      id: m.id,
      messageId: m.messageId,
      conversationId: m.conversationId,
      labelIds: [label, if (starred) starredLabelId],
      isRead: isRead,
      isStarred: starred,
      from: m.from,
      fromName: m.fromName,
      to: m.to,
      cc: m.cc,
      bcc: m.bcc,
      subject: m.subject,
      snippet: m.snippet,
      date: m.date,
    );
  }

  /// `conversationId eq '<id>'` or `internetMessageId eq '<id>'` over every folder, in pages of [_page].
  http.Response _find(Map<String, String> q, {String? wellKnown}) {
    if (wellKnown == 'sentitems') _fileSent();
    final filter = RegExp(r"^(conversationId|internetMessageId) eq '(.*)'$").firstMatch(q[r'$filter'] ?? '')!;
    final id = filter[2]!.replaceAll("''", "'");
    final all = [
      for (final MapEntry(:value) in _mailbox.entries)
        if ((filter[1] == 'conversationId' ? value.$1.conversationId : value.$1.messageId) == id &&
            (wellKnown == null || _folders[value.$2]?.wellKnown == wellKnown))
          value,
    ];
    final offset = int.tryParse(q[r'$skiptoken'] ?? '') ?? 0;
    return graphJson({
      'value': [
        for (final (m, folder) in all.skip(offset).take(_page)) _item(m, folder, '', _attachments[m.id] != null),
      ],
      if (offset + _page < all.length)
        '@odata.nextLink': Uri.https('graph.microsoft.com', '${graphApi}messages', {
          ...q,
          r'$skiptoken': '${offset + _page}',
        }).toString(),
    });
  }

  /// A `$filter` on unread or Stella alone, without `$search`.
  static bool _stateFilter(Map<String, String> q) => RegExp('^(isRead|flag/)').hasMatch(q[r'$filter'] ?? '');

  /// `$search` (or the `$filter` of [_stateFilter]) over every folder, Spam and Cestino too as Graph does, newest
  /// first, in pages of `$top` (the contract reads one page: [_page] would end it at the Spam message the adapter
  /// drops).
  http.Response _searchAll(Map<String, String> q) {
    final page = int.parse(q[r'$top']!);
    bool matches(Message m) => switch (q[r'$search']) {
      final search? => graphSearchMatches(m, search, attached: _attachments[m.id] != null),
      null => graphFilterMatches(m, q[r'$filter']!),
    };
    final all = [
      for (final (m, folder) in _mailbox.values)
        if (matches(m)) (m, folder),
    ]..sort((a, b) => b.$1.date.compareTo(a.$1.date));
    final offset = int.tryParse(q[r'$skip'] ?? '') ?? 0;
    return graphJson({
      'value': [
        for (final (m, folder) in all.skip(offset).take(page)) _item(m, folder, '', _attachments[m.id] != null),
      ],
      if (offset + page < all.length)
        '@odata.nextLink': Uri.https('graph.microsoft.com', '${graphApi}messages', {
          ...q,
          r'$skip': '${offset + page}',
        }).toString(),
    });
  }

  /// A search of Posta inviata: what Graph was still filing comes one search closer.
  void _fileSent() {
    final waiting = <(Message, String, int)>[];
    for (final (m, html, left) in _inFlight) {
      if (left > 1) {
        waiting.add((m, html, left - 1));
      } else {
        deliver(m);
        _html[m.id] = html;
      }
    }
    _inFlight
      ..clear()
      ..addAll(waiting);
  }

  Map<String, Object?> _folderJson(String id) {
    final f = _folders[id]!;
    return {
      'id': id,
      'displayName': f.name,
      'parentFolderId': f.parent ?? 'f-root',
      'childFolderCount': _folders.values.where((c) => c.parent == id).length,
      if (_search.contains(id)) '@odata.type': '#microsoft.graph.mailSearchFolder',
    };
  }

  http.Response _children(String? parent) => graphJson({
    'value': [
      for (final MapEntry(:key, :value) in _folders.entries)
        if (value.parent == parent) _folderJson(key),
    ],
  });

  /// `ErrorFolderExists` for a name already at the top, ignoring case.
  http.Response _create(Object? name) {
    final taken = _folders.values.any((f) => f.parent == null && f.name.toLowerCase() == '$name'.toLowerCase());
    if (taken) return graphFixture('folder_exists');
    final id = 'f-${'$name'.toLowerCase()}';
    createFolderElsewhere(id, '$name');
    return graphJson(_folderJson(id), 201);
  }

  /// A delta link: `<epoch>.<sequence>` of the last change it saw.
  String _link(String path, String token, [Map<String, String> keep = const {}]) =>
      Uri.https('graph.microsoft.com', '$graphApi$path', {...keep, r'$deltatoken': token}).toString();

  /// The `<epoch>.<sequence>[.<offset>]` of a delta or skip token; null for a first round.
  List<int>? _token(String? token) => token?.split('.').map(int.parse).toList();

  http.Response _folderDelta(Map<String, String> q) {
    final token = _token(q[r'$deltatoken']);
    if (token != null && token[0] != _epoch) return graphFixture('delta_expired');
    final changed = token == null
        ? _folders.keys
        : {
            for (final (seq, folder, message) in _log)
              if (seq > token[1] && message == null) folder,
          };
    return graphJson({
      'value': [for (final id in changed) _folderJson(id)],
      '@odata.deltaLink': _link('mailFolders/delta', '$_epoch.$_seq'),
    });
  }

  /// A first round lists the folder, newest first; a later one gives each message changed in it since the token,
  /// in its last state, or `@removed` when it is no longer there.
  http.Response _messageDelta(String folder, Map<String, String> q) {
    final skip = _token(q[r'$skiptoken']);
    final token = skip ?? _token(q[r'$deltatoken']);
    if (token != null && token[0] != _epoch) return graphFixture('delta_expired');
    // The sequence the round starts after; -1 for a first round.
    final from = token?[1] ?? -1;
    final offset = skip?[2] ?? 0;
    // The window of the first round, `receivedDateTime ge <date>`, as Graph applies it.
    final window = q[r'$filter'];
    final since = window == null ? null : DateTime.parse(window.split(' ').last);
    var ids = from < 0
        ? ([
            for (final MapEntry(:key, :value) in _mailbox.entries)
              if ((value.$2 == folder || _search.contains(folder)) && !(since != null && value.$1.date.isBefore(since)))
                (key, value.$1.date),
          ]..sort((a, b) => b.$2.compareTo(a.$2))).map((e) => e.$1).toList()
        : <String>{
            for (final (seq, f, message) in _log)
              if (seq > from && f == folder && message != null) message,
          }.toList();
    // Graph stops a filtered first round at its cap, the newest messages.
    if (from < 0 && since != null) ids = ids.take(filterCap).toList();
    final path = 'mailFolders/$folder/messages/delta';
    final keep = {r'$select': q[r'$select'] ?? '', r'$filter': ?window};
    final more = offset + _page < ids.length;
    return graphJson({
      'value': [
        for (final id in ids.skip(offset).take(_page))
          if (_mailbox[id] case (final m, final f) when f == folder)
            _item(m, folder, keep[r'$select']!, _attachments[m.id] != null)
          else
            {
              'id': id,
              '@removed': {'reason': 'deleted'},
            },
      ],
      if (more)
        '@odata.nextLink': Uri.https('graph.microsoft.com', '$graphApi$path', {
          ...keep,
          r'$skiptoken': '$_epoch.$from.${offset + _page}',
        }).toString()
      else
        '@odata.deltaLink': _link(path, '$_epoch.$_seq', keep),
    });
  }

  /// `GET mailFolders/{id}/messages` with `receivedDateTime ge <a> and receivedDateTime le <b>` and the same property
  /// first in `$orderby` (else Graph answers `InefficientFilter`): newest first, no cap, `@odata.nextLink` pages.
  http.Response _listWindow(String folder, Map<String, String> q) {
    final filter = RegExp(r'^receivedDateTime ge (\S+) and receivedDateTime le (\S+)$').firstMatch(q[r'$filter']!)!;
    expect(q[r'$orderby'], 'receivedDateTime desc', reason: 'InefficientFilter');
    final from = DateTime.parse(filter[1]!);
    final to = DateTime.parse(filter[2]!);
    final all = [
      for (final (m, f) in _mailbox.values)
        if (f == folder && !m.date.isBefore(from) && !m.date.isAfter(to)) m,
    ]..sort((a, b) => b.date.compareTo(a.date));
    final offset = int.tryParse(q[r'$skiptoken'] ?? '') ?? 0;
    return graphJson({
      'value': [for (final m in all.skip(offset).take(_page)) _item(m, folder, q[r'$select'] ?? '', false)],
      if (offset + _page < all.length)
        '@odata.nextLink': Uri.https('graph.microsoft.com', '${graphApi}mailFolders/$folder/messages', {
          ...q,
          r'$skiptoken': '${offset + _page}',
        }).toString(),
    });
  }

  Map<String, Object?> _item(Message m, String folder, String select, bool attached) => {
    '@odata.etag': _etag(m.id),
    'id': m.id,
    'internetMessageId': m.messageId,
    'conversationId': m.conversationId,
    'parentFolderId': folder,
    'isRead': m.isRead,
    'flag': {'flagStatus': m.isStarred ? 'flagged' : 'notFlagged'},
    'from': _recipient(formatMailbox((name: m.fromName, address: m.from))),
    'toRecipients': m.to.map(_recipient).toList(),
    'ccRecipients': m.cc.map(_recipient).toList(),
    'bccRecipients': m.bcc.map(_recipient).toList(),
    'replyTo': [],
    'subject': m.subject,
    'bodyPreview': m.snippet,
    'receivedDateTime': m.date.toIso8601String(),
    'hasAttachments': attached,
    if (select.split(',').contains('body')) 'body': {'contentType': 'html', 'content': _html[m.id] ?? '<p>Ciao</p>'},
  };

  /// Outlook gives the address as the name when there is none.
  static Map<String, Object?> _recipient(String formatted) {
    final m = parseMailbox(formatted);
    return {
      'emailAddress': {'name': m.name ?? m.address, 'address': m.address},
    };
  }
}
