// Gmail adapter on recorded HTTP responses (test/fixtures/gmail): no network.
import 'dart:async';
import 'dart:convert';
import 'dart:math' show max;

import 'package:enough_mail/enough_mail.dart' show MimeMessage;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:postino/core/data/gmail/gmail_http.dart' show sendTimeout;
import 'package:postino/core/data/gmail/gmail_message_parser.dart';
import 'package:postino/core/data/gmail/gmail_provider.dart';
import 'package:postino/core/data/imap/imap_session.dart' show connectImap;
import 'package:postino/core/data/json_objects.dart';
import 'package:postino/core/data/mime.dart';
import 'package:postino/core/domain/device_attachments.dart';
import 'package:postino/core/domain/draft_content.dart';
import 'package:postino/core/domain/draft_outcome.dart';
import 'package:postino/core/domain/mail_provider.dart';
import 'package:postino/core/domain/mail_servers.dart';
import 'package:postino/core/domain/mailbox.dart';
import 'package:postino/core/domain/message.dart';
import 'package:postino/core/domain/result.dart';
import 'package:postino/core/domain/send_limit.dart';

import '../../../support/fake_mail_provider.dart' show copyOf;
import '../../../support/fake_platform.dart';
import '../../../support/gmail_query_eval.dart';
import '../../../support/gmail_recorded.dart';
import '../../domain/mail_provider_contract.dart';
import '../../domain/mail_provider_search_contract.dart';
import '../../domain/mail_provider_trash_contract.dart';

/// Google as seen over HTTP: the token endpoint and a simulated Gmail API mailbox,
/// shaped like the recorded responses.
class GmailHarness({String access = 'ya29.initial', Duration validFor = const Duration(hours: 1)})
    extends ContractHarness {
  this : keychain = gmailKeychain(access: access, validFor: validFor);

  final FakeSecureStore keychain;
  final requests = <http.Request>[];

  /// Gmail Bozze by draft id (`r-<n>`): the Message-ID and the id of the message it currently holds.
  final _drafts = <String, ({String messageId, String id})>{};
  final _draftBodies = <String, String>{};
  var _draftSeq = 0;

  /// What Gmail does with a `raw` MIME: the Bozza is a DRAFT message whose id changes on every update.
  Map<String, Object> _putDraft(String? draftId, OutgoingMessage d) {
    final id = draftId ?? 'r-${++_draftSeq}';
    if (_drafts[id] case final old?) removeRemotely(old.id);
    final messageId = 'm-${++_draftSeq}';
    _drafts[id] = (messageId: d.messageId, id: messageId);
    _draftBodies[messageId] = d.body;
    deliver(
      Message(
        id: messageId,
        messageId: d.messageId,
        conversationId: 'th-$id',
        labelIds: const ['DRAFT'],
        isRead: true,
        isStarred: false,
        from: d.from,
        to: d.to,
        cc: d.cc,
        bcc: d.bcc,
        subject: d.subject,
        snippet: '',
        date: gmailNow,
      ),
    );
    return {
      'id': id,
      'message': {
        'id': messageId,
        'threadId': 'th-$id',
        'labelIds': ['DRAFT'],
      },
    };
  }

  http.Response _deleteDraft(String id) {
    final d = _drafts.remove(id);
    if (d == null) return gmailFixture('not_found');
    removeRemotely(d.id);
    return http.Response('', 204);
  }

  http.Response _draftRaw(String? draftId, Map<String, dynamic> body) {
    if (draftId != null && !_drafts.containsKey(draftId)) {
      return gmailFixture('not_found');
    }
    return gmailJson(_putDraft(draftId, _parseRaw((body['message'] as Map<String, dynamic>)['raw'] as String)));
  }

  /// The base64url `raw` of a draft or a send, back to an [OutgoingMessage].
  static OutgoingMessage _parseRaw(String raw) {
    final mime = MimeMessage.parseFromText(utf8.decode(base64Url.decode(base64Url.normalize(raw))));
    List<String> addresses(String h) => [
      for (final m in parseMailboxes(mime.getHeaderValue(h) ?? '')) formatMailbox(m),
    ];
    return OutgoingMessage(
      messageId: mime.getHeaderValue('message-id')!,
      from: parseMailbox(mime.getHeaderValue('from')!).address,
      to: addresses('to'),
      cc: addresses('cc'),
      bcc: addresses('bcc'),
      subject: mime.decodeSubject() ?? '',
      body: mime.decodeTextHtmlPart() ?? '',
    );
  }

  /// What Gmail does with `messages.send`: a SENT message, its Bozza (if any) still there.
  http.Response _send(String raw) {
    final d = _parseRaw(raw);
    final id = 'm-${++_draftSeq}';
    deliver(
      Message(
        id: id,
        messageId: d.messageId,
        conversationId: 'th-$id',
        labelIds: const [sentLabelId],
        isRead: true,
        isStarred: false,
        from: d.from,
        to: d.to,
        cc: d.cc,
        bcc: d.bcc,
        subject: d.subject,
        snippet: '',
        date: gmailNow,
      ),
    );
    _draftBodies[id] = d.body;
    return gmailJson({
      'id': id,
      'threadId': 'th-$id',
      'labelIds': [sentLabelId],
    });
  }

  @override
  void deliverDraft(OutgoingMessage d) => _putDraft(
    [
      for (final e in _drafts.entries)
        if (e.value.messageId == d.messageId) e.key,
    ].firstOrNull,
    d,
  );
  final _accepted = {'ya29.initial', 'ya29.refreshed'};
  bool _authBroken = false;
  bool _offline = false;

  final _mailbox = <String, Message>{};

  /// By message id: (name, bytes) of each attachment.
  final _attached = <String, List<(String, List<int>)>>{};

  /// Gmail hands out a new attachmentId on every fetch of the message: the old ones keep working.
  var _fetches = 0;
  final _history = <(int, String, String)>[]; // (historyId, kind, message id)
  var _historyId = 4000;
  var _oldest = 0;

  /// Gmail may return fewer results than maxResults: tiny pages exercise pagination.
  static const _page = 2;

  @override
  late final MailProvider provider = GmailProvider(
    gmailAccount,
    keychain,
    MockClient(_handle),
    FakeClock(gmailNow),
    client: gmailTestClient,
    sleep: (_) async {},
  );

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    if (_offline) throw http.ClientException('Failed host lookup');
    if (r.url.host == 'oauth2.googleapis.com') {
      return gmailFixture(_authBroken ? 'token_invalid_grant' : 'token_refresh');
    }
    final bearer = r.headers['authorization']?.substring('Bearer '.length);
    if (!_accepted.contains(bearer)) return gmailFixture('unauthorized');
    final q = r.url.queryParameters;
    // ponytail: the 90-day `after:` window is not simulated; the recorded-response test checks the query.
    return switch (r.url.path.substring(gmailApi.length).split('/')) {
      ['profile'] => gmailJson({'emailAddress': 'ada@gmail.com', 'historyId': '$_historyId'}),
      ['labels'] when r.method == 'POST' => _createLabel(
        (jsonDecode(r.body) as Map<String, dynamic>)['name'] as String,
      ),
      ['labels'] => gmailJson({
        'labels': [
          ...jsonObjects((jsonDecode(gmailFixture('labels').body) as Map<String, dynamic>)['labels']),
          ..._created,
        ],
      }),
      ['messages', final id, 'modify'] => _modifyOne(id, jsonDecode(r.body) as Map<String, dynamic>),
      // Gmail's trash: TRASH in, INBOX out.
      ['messages', final id, 'trash'] => _modifyOne(id, {
        'addLabelIds': ['TRASH'],
        'removeLabelIds': ['INBOX'],
      }),
      // Gmail deletes whatever it is given, wherever it is, and says nothing of what is not there.
      ['messages', 'batchDelete'] => () {
        for (final id in ((jsonDecode(r.body) as Map<String, dynamic>)['ids'] as List).cast<String>()) {
          if (_mailbox.containsKey(id)) removeRemotely(id);
        }
        return http.Response('', 204);
      }(),
      // Gone for good, no Cestino.
      ['messages', final id] when r.method == 'DELETE' && _mailbox.containsKey(id) => () {
        removeRemotely(id);
        return http.Response('', 204);
      }(),
      ['messages'] => _paged('messages', [
        for (final m in _mailbox.values)
          if ((q['labelIds'] == null || _labels(m).contains(q['labelIds'])) &&
              (!(q['q'] ?? '').startsWith('rfc822msgid:') ||
                  'rfc822msgid:${m.messageId.replaceAll(RegExp('[<>]'), '')}' == q['q']) &&
              (!_isSearch(q['q']) || _searchMatches(m, q['q']!)))
            {'id': m.id, 'threadId': m.conversationId},
      ], q),
      ['messages', 'send'] => _send((jsonDecode(r.body) as Map<String, dynamic>)['raw'] as String),
      ['drafts'] when r.method == 'GET' => gmailJson({
        'drafts': [
          for (final MapEntry(:key, :value) in _drafts.entries)
            if ('rfc822msgid:${value.messageId.replaceAll(RegExp('[<>]'), '')}' == q['q'])
              {
                'id': key,
                'message': {'id': value.id},
              },
        ],
        'resultSizeEstimate': _drafts.length,
      }),
      ['drafts'] => _draftRaw(null, jsonDecode(r.body) as Map<String, dynamic>),
      ['drafts', final id] when r.method == 'PUT' => _draftRaw(id, jsonDecode(r.body) as Map<String, dynamic>),
      ['drafts', final id] when r.method == 'DELETE' => _deleteDraft(id),
      ['messages', 'batchModify'] => _modify(jsonDecode(r.body) as Map<String, dynamic>),
      ['threads', final id] => switch ([
        for (final m in _mailbox.values)
          if (m.conversationId == id) _resource(m, full: false),
      ]) {
        [] => gmailFixture('not_found'),
        final messages => gmailJson({'id': id, 'messages': messages}),
      },
      ['messages', final id, 'attachments', final aid] => switch (_attached[id]?.elementAtOrNull(
        int.parse(aid.substring(aid.indexOf('_') + 1)),
      )) {
        null => gmailFixture('not_found'),
        (_, final bytes) => gmailJson({'size': bytes.length, 'data': base64Url.encode(bytes)}),
      },
      ['messages', final id] => switch (_mailbox[id]) {
        null => gmailFixture('not_found'),
        final m => gmailJson(_resource(m, full: q['format'] == 'full')),
      },
      ['history'] when int.parse(q['startHistoryId']!) < _oldest => gmailFixture('not_found'),
      ['history'] => _paged(
        'history',
        [
          for (final (hid, kind, id) in _history)
            if (hid > int.parse(q['startHistoryId']!))
              {
                'id': '$hid',
                kind: [
                  {
                    'message': {'id': id},
                  },
                ],
              },
        ],
        q,
        {'historyId': '$_historyId'},
      ),
      _ => gmailFixture('not_found'),
    };
  }

  /// A search of the user (#207), not the sync's window nor a Message-ID lookup.
  static bool _isSearch(String? q) => q != null && !q.startsWith('rfc822msgid:') && !RegExp(r'^after:\d+$').hasMatch(q);

  /// What Gmail's search finds, newest first as Gmail lists it; never Spam nor Cestino (`includeSpamTrash` false).
  bool _searchMatches(Message m, String q) =>
      !m.labelIds.contains(spamLabelId) &&
      !m.labelIds.contains(trashLabelId) &&
      gmailQueryMatches(m, q, attached: _attached.containsKey(m.id));

  http.Response _paged(String key, List<Object> all, Map<String, String> q, [Map<String, Object> extra = const {}]) {
    final from = int.parse(q['pageToken'] ?? '0');
    final page = all.skip(from).take(_page).toList();
    return gmailJson({
      ...extra,
      if (page.isNotEmpty) key: page,
      if (from + _page < all.length) 'nextPageToken': '${from + _page}',
      if (key == 'messages') 'resultSizeEstimate': all.length,
    });
  }

  /// batchModify of the UNREAD label only, as the adapter uses it.
  http.Response _modify(Map<String, dynamic> body) {
    final read = (body['removeLabelIds'] as List?)?.contains('UNREAD') ?? false;
    for (final id in body['ids'] as List) {
      if (_mailbox[id] case final m?) {
        _mailbox[id as String] = copyOf(m, isRead: read);
        _history.add((++_historyId, 'labelsRemoved', id));
      }
    }
    return http.Response('', 204);
  }

  /// Etichette created through the API, as Gmail lists them.
  final _created = <Map<String, Object>>[];

  /// What Gmail does with `labels.create`: a new user label.
  http.Response _createLabel(String name) {
    final label = {'id': 'Label_${100 + _created.length}', 'name': name, 'type': 'user'};
    _created.add(label);
    return gmailJson(label);
  }

  /// What Gmail does with `messages.modify`: the labels change, the history records it.
  http.Response _modifyOne(String id, Map<String, dynamic> body) {
    final m = _mailbox[id];
    if (m == null) return gmailFixture('not_found');
    final add = [for (final l in body['addLabelIds'] as List? ?? const []) l as String];
    final remove = [for (final l in body['removeLabelIds'] as List? ?? const []) l as String];
    // UNREAD and STARRED are the message's read and Stella fields, as [_labels] shows them.
    const fields = {'UNREAD', 'STARRED'};
    _mailbox[id] = copyOf(
      m,
      labelIds: {...m.labelIds.where((l) => !remove.contains(l)), ...add.where((l) => !fields.contains(l))}.toList(),
      isRead: add.contains('UNREAD') ? false : (remove.contains('UNREAD') ? true : m.isRead),
      isStarred: add.contains('STARRED') ? true : (remove.contains('STARRED') ? false : m.isStarred),
    );
    _history.add((++_historyId, add.isEmpty ? 'labelsRemoved' : 'labelsAdded', id));
    return gmailJson(_resource(_mailbox[id]!, full: false));
  }

  static List<String> _labels(Message m) => [...m.labelIds, if (!m.isRead) 'UNREAD', if (m.isStarred) 'STARRED'];

  String _html(Message m) => _draftBodies[m.id] ?? '<p>Corpo di ${m.id}</p>';

  Map<String, Object> _resource(Message m, {required bool full}) => {
    'id': m.id,
    'threadId': m.conversationId,
    'labelIds': _labels(m),
    'snippet': m.snippet,
    'internalDate': '${m.date.millisecondsSinceEpoch}',
    'payload': {
      'mimeType': 'text/html',
      'headers': [
        {'name': 'From', 'value': m.fromName == null ? m.from : '"${m.fromName}" <${m.from}>'},
        {'name': 'To', 'value': m.to.join(', ')},
        if (m.cc.isNotEmpty) {'name': 'Cc', 'value': m.cc.join(', ')},
        if (m.bcc.isNotEmpty) {'name': 'Bcc', 'value': m.bcc.join(', ')},
        {'name': 'Subject', 'value': m.subject},
        {'name': 'Message-Id', 'value': m.messageId},
      ],
      if (full && _attached[m.id] == null) 'body': {'data': base64Url.encode(utf8.encode(_html(m)))},
      if (_attached[m.id] case final attached? when full)
        'parts': [
          {
            'partId': '0',
            'mimeType': 'text/html',
            'filename': '',
            'body': {'data': base64Url.encode(utf8.encode('<p>Corpo di ${m.id}</p>'))},
          },
          for (final (i, (name, bytes)) in attached.indexed)
            {
              'partId': '${i + 1}',
              'mimeType': 'application/octet-stream',
              'filename': name,
              'headers': [
                {'name': 'Content-Disposition', 'value': 'attachment; filename="$name"'},
              ],
              'body': {'attachmentId': 'ANG${++_fetches}_$i', 'size': bytes.length},
            },
        ],
    },
  };

  @override
  void attach(String messageId, String name, List<int> bytes) => (_attached[messageId] ??= []).add((name, bytes));

  @override
  void deliver(Message m) {
    final kind = _mailbox.containsKey(m.id) ? 'labelsAdded' : 'messagesAdded';
    _mailbox[m.id] = m;
    _history.add((++_historyId, kind, m.id));
  }

  @override
  void removeRemotely(String id) {
    _drafts.removeWhere((_, d) => d.id == id);
    _mailbox.remove(id);
    _history.add((++_historyId, 'messagesDeleted', id));
  }

  @override
  void expireCursors() => _oldest = _historyId + 1;

  @override
  void goOffline() => _offline = true;

  @override
  void breakAuth() {
    _authBroken = true;
    _accepted.clear();
  }
}

Map<String, (String, BodyKind)> _contents(Map<String, MessageBody> bodies) => {
  for (final MapEntry(:key, :value) in bodies.entries) key: (value.content, value.kind),
};

const _f1 = '18f3a2b4c5d6e7f1';
const _f2 = '18f3a2b4c5d6e7f2';
const _f3 = '18f3a2b4c5d6e7f3';
const _f4 = '18f3a2b4c5d6e7f4';

void main() {
  mailProviderAuthContract('GmailProvider', GmailHarness.new);
  mailProviderSyncContract('GmailProvider', GmailHarness.new);
  mailProviderAttachmentContract('GmailProvider', GmailHarness.new);
  mailProviderDraftContract(
    'GmailProvider',
    GmailHarness.new,
    pending: const {
      'draftAttachments':
          'the simulated server keeps no parts of an uploaded Bozza: checked on the uploaded MIME in this file (#416)',
    },
  );
  mailProviderSendContract('GmailProvider', GmailHarness.new);
  mailProviderLabelContract('GmailProvider', GmailHarness.new);
  mailProviderActionContract('GmailProvider', GmailHarness.new);
  mailProviderTrashContract('GmailProvider', GmailHarness.new);
  mailProviderSearchContract('GmailProvider', GmailHarness.new);

  test('a 401 from Gmail refreshes the token once and retries', () async {
    final h = GmailHarness(access: 'ya29.stale');
    expect(await h.provider.initialSync(), isA<Ok<Object?>>());
    expect(
      [for (final r in h.requests.take(3)) r.headers['authorization'] ?? r.url.path],
      ['Bearer ya29.stale', '/token', 'Bearer ya29.refreshed'],
    );
  });

  test('a 403 for insufficient scope is an AuthFailure, so the Account is Da ricollegare', () async {
    final p = GmailProvider(
      gmailAccount,
      gmailKeychain(),
      MockClient((_) async => gmailFixture('insufficient_scope')),
      FakeClock(gmailNow),
      client: gmailTestClient,
    );
    expect(await p.initialSync(), isErr<AuthFailure>());
  });

  group('recorded responses', () {
    String initialRoute(http.Request r, String path) => switch (path) {
      'profile' => 'profile',
      'labels' => 'labels',
      'messages' when r.url.queryParameters['labelIds'] == inboxLabelId => 'messages_inbox',
      'messages' when r.url.queryParameters['pageToken'] == null => 'messages_page1',
      'messages' => 'messages_page2',
      'messages/$_f1' => 'message_f1',
      'messages/$_f2' => 'message_f2',
      'messages/$_f3' => 'message_f3',
      _ => fail('unexpected $path'),
    };

    test(
      'initial sync: 90 days of headers over every page, with Etichette, Conversazioni and the inbox bodies',
      () async {
        final g = RecordedGmail(initialRoute);
        final batch = okValue(await g.provider.initialSync());

        expect(batch.cursor, '4242');
        expect(batch.labels!.map((l) => (l.id, l.name)), [
          ('Label_12', 'Viaggi'),
        ], reason: 'user labels only: INBOX and the other system ones are not Etichette');
        final after = gmailNow.subtract(syncWindow).millisecondsSinceEpoch ~/ 1000;
        final lists = g.urls.where((u) => u.path.endsWith('/messages'));
        expect(lists.map((u) => u.queryParameters['q']).toSet(), {'after:$after'});
        expect(lists.map((u) => u.queryParameters['pageToken']), [
          null,
          '08765432109876543210',
          null,
        ], reason: 'second page, then the inbox list');

        final byId = {for (final m in batch.messages) m.id: m};
        expect(byId.keys, unorderedEquals([_f1, _f2, _f3]));
        final f1 = byId[_f1]!;
        expect((f1.from, f1.fromName), ('bruno@example.com', 'Bruno Verdi'));
        expect(f1.to, ['ada@gmail.com', 'carla@example.org']);
        expect(f1.cc, [
          '"Rossi, Carla" <carla.rossi@example.org>',
          'Nicolò Neri <nicolo@example.com>',
        ], reason: 'a quoted name keeps its comma; an RFC 2047 one is decoded');
        expect(f1.labelIds, contains('IMPORTANT'));
        expect(f1.subject, 'Cena di venerdì');
        expect(f1.messageId, '<CAF1x7Yk2b@mail.example.com>');
        expect(f1.conversationId, _f1);
        expect(f1.snippet, endsWith('Porto io il vino & il dolce.'));
        expect(f1.date, DateTime.utc(2026, 10, 26, 8, 15, 2));
        expect((f1.isRead, f1.isStarred), (false, false));
        final f2 = byId[_f2]!;
        expect(f2.conversationId, _f1, reason: 'same Conversazione');
        expect((f2.isRead, f2.isStarred), (true, true));
        expect(f2.labelIds, contains('Label_12'));
        expect(f2.snippet, contains("c'è"));
        expect((f2.from, f2.fromName), ('ada@gmail.com', 'Ada Rossi – Studio'));
        expect(f2.replyTo, 'Studio <studio@example.com>');
        expect(f2.references, [
          '<CAF0@mail.example.com>',
          '<CAF1x7Yk2b@mail.example.com>',
        ], reason: 'folded References, one id per token');
        expect(f1.replyTo, isNull);
        expect(f1.references, isEmpty);
        expect(byId[_f3]!.labelIds, ['SENT']);

        expect(_contents(batch.bodies), {
          _f1: ('<div dir="ltr">Ciao Ada,<br>ci vediamo alle 20 da Mario?</div>\r\n', BodyKind.html),
          _f2: ("Perfetto, a venerdì!\r\nIl 31 c'è anche Carla.\r\n", BodyKind.testo),
        });
        String format(String id) => g.urls.singleWhere((u) => u.path.endsWith(id)).queryParameters['format']!;
        expect([format(_f1), format(_f2), format(_f3)], ['full', 'full', 'metadata']);
      },
    );

    test('initial sync: Posticipati comes whole, older than the window too (#443)', () async {
      final lists = <Map<String, String>>[];
      final p = GmailProvider(
        gmailAccount,
        gmailKeychain(),
        MockClient((r) async {
          final path = r.url.path.substring(gmailApi.length);
          if (path == 'labels') {
            return gmailJson({
              'labels': [
                {'id': 'Label_9', 'name': 'Posticipati', 'type': 'user'},
              ],
            });
          }
          if (path == 'messages') {
            lists.add(r.url.queryParameters);
            return r.url.queryParameters['labelIds'] == 'Label_9'
                ? gmailJson({
                    'messages': [
                      {'id': _f1, 'threadId': _f1},
                    ],
                  })
                : gmailFixture('messages_empty');
          }
          return gmailFixture(path == 'profile' ? 'profile' : 'message_f1');
        }),
        FakeClock(gmailNow),
        client: gmailTestClient,
      );
      expect(okValue(await p.initialSync()).messages.map((m) => m.id), [_f1]);
      expect(lists.singleWhere((q) => q['labelIds'] == 'Label_9'), isNot(contains('q')));
    });

    test('initial sync of an empty mailbox: no messages, still a cursor', () async {
      final g = RecordedGmail(
        (r, path) => switch (path) {
          'messages' => 'messages_empty',
          _ => initialRoute(r, path),
        },
      );
      final batch = okValue(await g.provider.initialSync());
      expect(batch.messages, isEmpty);
      expect(batch.bodies, isEmpty);
      expect(batch.cursor, '4242');
    });

    test('incremental sync from historyId: new, read and starred, deleted', () async {
      final g = RecordedGmail(
        (r, path) => switch (path) {
          'history' => 'history',
          'labels' => 'labels',
          'messages/$_f1' => 'message_f1_read',
          'messages/$_f4' => 'message_f4',
          _ => fail('unexpected $path'),
        },
      );
      final batch = okValue(await g.provider.incrementalSync('4242'));

      expect(g.urls.first.queryParameters['startHistoryId'], '4242');
      expect(batch.cursor, '4301');
      final byId = {for (final m in batch.messages) m.id: m};
      expect(byId.keys, unorderedEquals([_f1, _f4]));
      expect((byId[_f1]!.isRead, byId[_f1]!.isStarred), (true, true));
      expect(byId[_f4]!.subject, 'Il tuo biglietto per Bologna');
      expect(batch.removedMessageIds, [_f3]);
      expect(batch.bodies.keys, unorderedEquals([_f1, _f4]));
      expect(batch.labels!.map((l) => (l.id, l.name)), [('Label_12', 'Viaggi')], reason: 'the Etichette, every sync');
    });

    test('incremental sync with nothing new keeps the cursor moving', () async {
      final g = RecordedGmail((r, path) => 'history_empty');
      final batch = okValue(await g.provider.incrementalSync('4200'));
      expect(batch.messages, isEmpty);
      expect(batch.removedMessageIds, isEmpty);
      expect(batch.cursor, '4242');
    });

    test('a 404 on history (expired historyId) is NotFound', () async {
      final g = RecordedGmail((r, path) => 'not_found');
      expect(await g.provider.incrementalSync('1'), isErr<NotFoundFailure>());
    });

    test('a message gone before it could be fetched counts as removed', () async {
      final g = RecordedGmail(
        (r, path) => switch (path) {
          'history' => 'history',
          'labels' => 'labels',
          _ => 'not_found',
        },
      );
      final batch = okValue(await g.provider.incrementalSync('4242'));
      expect(batch.messages, isEmpty);
      expect(batch.removedMessageIds, unorderedEquals([_f1, _f3, _f4]));
    });

    group('a text part referenced by attachmentId', () {
      const f5 = '18f3a2b4c5d6e7f5';
      const text = 'Ciao Bruno,\r\nti scrivo il resoconto lungo della riunione di giovedì: il budget è approvato.\r\n';
      String route(http.Request r, String path) => switch (path) {
        'profile' => 'profile',
        'labels' => 'labels',
        'messages' => 'messages_f5',
        'messages/$f5' => 'message_f5_attachment_body',
        'messages/$f5/attachments/ANGjdJ9kX2mQ7vL4pR1sT8wYzB3nC6' => 'attachment_f5_body',
        _ => fail('unexpected $path'),
      };

      test('is fetched when syncing the inbox', () async {
        final batch = okValue(await RecordedGmail(route).provider.initialSync());
        expect(_contents(batch.bodies), {f5: (text, BodyKind.testo)});
      });

      test('is fetched by fetchBody', () async {
        final g = RecordedGmail(route);
        final body = okValue(await g.provider.fetchBody(f5));
        expect((body.content, body.kind), (text, BodyKind.testo));
      });
    });

    group('an HTML attachment next to a plain text body', () {
      const f6 = '18f3a2b4c5d6e7f6';
      const text = 'Ciao Bruno,\r\nil verbale della riunione è in allegato.\r\n';
      String route(http.Request r, String path) => switch (path) {
        'profile' => 'profile',
        'labels' => 'labels',
        'messages' => 'messages_f6',
        'messages/$f6' => 'message_f6_html_attachment',
        _ => fail('unexpected $path'),
      };

      test('is not the body when syncing the inbox', () async {
        final batch = okValue(await RecordedGmail(route).provider.initialSync());
        expect(_contents(batch.bodies), {f6: (text, BodyKind.testo)});
      });

      test('is not the body from fetchBody', () async {
        expect(okValue(await RecordedGmail(route).provider.fetchBody(f6)).content, text);
      });
    });

    group('a PDF attachment beside an inline logo', () {
      const f7 = '18f3a2b4c5d6e7f7';
      const pdf = '%PDF-1.4\n% preventivo sintetico per i test\n%%EOF\n';
      String route(http.Request r, String path) => switch (path) {
        'messages/$f7' => 'message_f7_attachments',
        'messages/$f7/attachments/ANGjdJ9kX2mQ7vL4pR1sT8wYzB3nP7' => 'attachment_f7_pdf',
        _ => fail('unexpected $path'),
      };

      test('fetchBody lists the PDF and the nameless part, not the logo the HTML shows by cid:', () async {
        final body = okValue(await RecordedGmail(route).provider.fetchBody(f7));
        expect(body.content, startsWith('Ciao Bruno,'));
        expect(body.attachments!.map((a) => (a.id, a.name, a.size, a.mimeType)), [
          ('1', 'Preventivo 2027.pdf', 49, 'application/pdf'),
          // `Content-Disposition: attachment` without a filename: listed, nameless, with its type.
          ('2', '', 3, 'text/plain'),
          // An empty file: listed all the same.
          ('3', 'vuoto.txt', 0, 'text/plain'),
        ]);
      });

      test('fetchAttachment finds the part, then downloads its data', () async {
        final g = RecordedGmail(route);
        final progress = <double>[];
        final bytes = okValue(await g.provider.fetchAttachment(f7, '1', onProgress: progress.add));
        expect(utf8.decode(bytes), pdf);
        expect(g.urls.map((u) => u.path), [
          '${gmailApi}messages/$f7',
          '${gmailApi}messages/$f7/attachments/ANGjdJ9kX2mQ7vL4pR1sT8wYzB3nP7',
        ]);
        expect(g.urls.first.queryParameters['format'], 'full');
        expect(progress.last, 1);
      });

      test('Annulla aborts the download in flight', () async {
        final started = Completer<void>();
        final cancel = Completer<void>();
        final provider = GmailProvider(
          gmailAccount,
          gmailKeychain(),
          _Hanging((path) => path.contains('/attachments/') ? null : gmailFixture('message_f7_attachments'), started),
          FakeClock(gmailNow),
          client: gmailTestClient,
        );
        final r = provider.fetchAttachment(f7, '1', cancel: cancel.future);
        await started.future;
        cancel.complete();
        expect(await r, isErr<CancelledFailure>());
      });

      test('a nameless attachment with inline data downloads without a second request', () async {
        final g = RecordedGmail(route);
        expect(utf8.decode(okValue(await g.provider.fetchAttachment(f7, '2'))), 'abc');
        expect(g.urls, hasLength(1));
      });

      test('an empty file downloads as no bytes, without a second request', () async {
        final g = RecordedGmail(route);
        expect(okValue(await g.provider.fetchAttachment(f7, '3')), isEmpty);
        expect(g.urls, hasLength(1));
      });

      test('the inline logo is not an attachment to download', () async {
        expect(await RecordedGmail(route).provider.fetchAttachment(f7, '0.1'), isErr<NotFoundFailure>());
      });
    });

    test('fetchBody: the HTML part, saying it is HTML', () async {
      final g = RecordedGmail((r, path) => 'message_f1');
      final body = okValue(await g.provider.fetchBody(_f1));
      expect(body.kind, BodyKind.html);
      expect(body.content, startsWith('<div dir="ltr">Ciao Ada,'));
      expect(g.urls.single.path, '${gmailApi}messages/$_f1');
      expect(g.urls.single.queryParameters['format'], 'full');
    });

    test('threads.get: the whole Conversazione, with the Sent message older than 90 days', () async {
      final g = RecordedGmail((r, path) => 'thread_f1');
      final messages = okValue(await g.provider.fetchConversation(_f1));

      final url = g.urls.single;
      expect(url.path, '${gmailApi}threads/$_f1');
      expect(url.queryParameters['format'], 'metadata');
      expect(url.queryParametersAll['metadataHeaders'], [
        'From',
        'To',
        'Cc',
        'Bcc',
        'Reply-To',
        'References',
        'Subject',
        'Message-ID',
      ]);
      expect(messages.map((m) => m.id), ['18f3a2b4c5d6e7f0', _f1, _f2]);
      expect(messages.map((m) => m.conversationId).toSet(), {_f1});
      final sent = messages.first;
      expect(sent.labelIds, ['SENT']);
      expect((sent.from, sent.fromName), ('ada@gmail.com', 'Ada Rossi'));
      expect(sent.subject, 'Cena di venerdì');
      expect(sent.date.isBefore(gmailNow.subtract(syncWindow)), isTrue);
      expect(messages[1].isRead, isFalse);
    });

    test('a 404 on threads.get is NotFound', () async {
      final g = RecordedGmail((r, path) => 'not_found');
      expect(await g.provider.fetchConversation(_f1), isErr<NotFoundFailure>());
    });

    group('Bozze', () {
      const draftId = 'r-4410200000000000001';
      const draft = OutgoingMessage(
        messageId: '<c1d2e3f4@postino.example.com>',
        from: 'Ada Lovelace <ada@gmail.com>',
        to: ['Bruno <bruno@example.com>'],
        cc: ['carla@example.com'],
        bcc: ['dario@example.com'],
        subject: 'Caffè è più buono',
        body: '<p>Ciao <b>Bruno</b>, è tutto più semplice.</p>',
      );

      String route(http.Request r, String path) => switch ((r.method, path)) {
        ('POST', 'drafts') => 'draft_create',
        ('GET', 'drafts') => r.url.queryParameters['q']!.contains('nope') ? 'drafts_empty' : 'drafts_list',
        ('PUT', 'drafts/$draftId') => 'draft_update',
        ('DELETE', 'drafts/$draftId') => 'draft_delete',
        _ => 'not_found',
      };

      /// As [route], but no draft holds the Message-ID yet.
      String routeEmpty(http.Request r, String path) =>
          r.method == 'GET' && path == 'drafts' ? 'drafts_empty' : route(r, path);

      String raw(http.Request r) => utf8.decode(
        base64Url.decode(
          base64Url.normalize(
            ((jsonDecode(r.body) as Map<String, dynamic>)['message'] as Map<String, dynamic>)['raw'] as String,
          ),
        ),
      );

      test('a new Bozza is searched by Message-ID, then one POST of the raw MIME: Message-ID as given, headers, text and HTML parts', () async {
        final g = RecordedGmail(routeEmpty);
        okValue(await g.provider.saveDraft(draft, isNew: true));

        expect(g.requests.first.method, 'GET');
        final r = g.requests.last;
        expect([r.method, r.url.path], ['POST', '${gmailApi}drafts']);
        expect((jsonDecode(r.body) as Map).keys, ['message']);
        final mime = raw(r);
        final unfolded = mime.replaceAll(RegExp(r'\r?\n[ \t]'), ' ');
        expect(mime, contains('Message-Id: <c1d2e3f4@postino.example.com>'));
        expect(unfolded, contains('ada@gmail.com'));
        expect(unfolded, contains('bruno@example.com'));
        expect(unfolded, contains('carla@example.com'));
        expect(unfolded, contains('dario@example.com'));
        expect(mime, contains('Date: '));
        final parsed = MimeMessage.parseFromText(mime);
        expect(parsed.decodeSubject(), 'Caffè è più buono');
        expect(parsed.getHeaderValue('bcc'), contains('dario@example.com'));
        expect(parsed.decodeTextPlainPart(), contains('Ciao Bruno, è tutto più semplice.'));
        expect(parsed.decodeTextPlainPart(), isNot(contains('<b>')));
        expect(parsed.decodeTextHtmlPart()?.trim(), draft.body);
      });

      test('a reply (#37): In-Reply-To and References headers, threadId beside the raw', () async {
        final g = RecordedGmail(routeEmpty);
        final reply = OutgoingMessage(
          messageId: draft.messageId,
          from: draft.from,
          to: draft.to,
          subject: 'Re: Caffè',
          body: '<p>Sì</p>',
          inReplyTo: '<orig@example.com>',
          references: const ['<first@example.com>', '<orig@example.com>'],
          conversationId: 'thread-7',
        );
        okValue(await g.provider.saveDraft(reply, isNew: true));

        final body = jsonDecode(g.requests.last.body) as Map;
        expect((body['message'] as Map)['threadId'], 'thread-7');
        final parsed = MimeMessage.parseFromText(raw(g.requests.last));
        expect(parsed.getHeaderValue('in-reply-to'), '<orig@example.com>');
        expect(parsed.getHeaderValue('references'), '<first@example.com> <orig@example.com>');
      });

      test('a plain Bozza carries no threadId and no threading headers', () async {
        final g = RecordedGmail(routeEmpty);
        okValue(await g.provider.saveDraft(draft, isNew: true));
        final body = jsonDecode(g.requests.last.body) as Map;
        expect((body['message'] as Map).containsKey('threadId'), isFalse);
        final parsed = MimeMessage.parseFromText(raw(g.requests.last));
        expect(parsed.getHeaderValue('in-reply-to'), isNull);
        expect(parsed.getHeaderValue('references'), isNull);
      });

      test('a forward (#37) fetches each attachment and adds it as a part beside the text and HTML', () async {
        const f7 = '18f3a2b4c5d6e7f7';
        final g = RecordedGmail(
          (r, path) => switch (path) {
            'messages/$f7' => 'message_f7_attachments',
            'messages/$f7/attachments/ANGjdJ9kX2mQ7vL4pR1sT8wYzB3nP7' => 'attachment_f7_pdf',
            _ => routeEmpty(r, path),
          },
        );
        final forward = OutgoingMessage(
          messageId: draft.messageId,
          from: draft.from,
          to: draft.to,
          subject: 'Fwd: Caffè',
          body: '<p>Guarda</p>',
          attachments: const [
            ForwardedAttachment(
              f7,
              Attachment(id: '1', name: 'Preventivo 2027.pdf', size: 49, mimeType: 'application/pdf'),
            ),
          ],
        );
        okValue(await g.provider.saveDraft(forward, isNew: true));

        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          [
            'GET ${gmailApi}messages/$f7',
            'GET ${gmailApi}messages/$f7/attachments/ANGjdJ9kX2mQ7vL4pR1sT8wYzB3nP7',
            'GET ${gmailApi}drafts',
            'POST ${gmailApi}drafts',
          ],
        );
        final parsed = MimeMessage.parseFromText(raw(g.requests.last));
        expect(parsed.mediaType.text, 'multipart/mixed');
        expect(parsed.decodeTextPlainPart(), contains('Guarda'));
        expect(parsed.decodeTextHtmlPart()?.trim(), '<p>Guarda</p>');
        final part = parsed.findContentInfo().single;
        expect(part.fileName, 'Preventivo 2027.pdf');
        expect(part.mediaType?.text, 'application/pdf');
        expect(
          utf8.decode(parsed.getPart(part.fetchId)!.decodeContentBinary()!),
          '%PDF-1.4\n% preventivo sintetico per i test\n%%EOF\n',
        );
      });

      test(
        'a file from the device (#416) is read off the disk, never fetched from Gmail, and goes as a part',
        () async {
          GetIt.I.registerSingleton<DeviceAttachments>(FakeDeviceAttachments({'f1': utf8.encode('dal disco')}));
          addTearDown(() => GetIt.I.unregister<DeviceAttachments>());
          final g = RecordedGmail(routeEmpty);
          final withFile = OutgoingMessage(
            messageId: draft.messageId,
            from: draft.from,
            to: draft.to,
            subject: 'File',
            body: '<p>Ecco</p>',
            attachments: const [
              ForwardedAttachment(null, Attachment(id: 'f1', name: 'nota.txt', size: 9, mimeType: 'text/plain')),
            ],
          );
          okValue(await g.provider.saveDraft(withFile, isNew: true));

          expect(
            [for (final r in g.requests) '${r.method} ${r.url.path}'],
            ['GET ${gmailApi}drafts', 'POST ${gmailApi}drafts'],
          );
          final parsed = MimeMessage.parseFromText(raw(g.requests.last));
          final part = parsed.findContentInfo().single;
          expect(part.fileName, 'nota.txt');
          expect(utf8.decode(parsed.getPart(part.fetchId)!.decodeContentBinary()!), 'dal disco');
        },
      );

      test('a forward whose attachment is gone fails as Unexpected (never NotFound: the Bozza is kept), nothing is written', () async {
        final g = RecordedGmail((r, path) => path.startsWith('messages/') ? 'not_found' : routeEmpty(r, path));
        final forward = OutgoingMessage(
          messageId: draft.messageId,
          from: draft.from,
          to: draft.to,
          subject: 'Fwd: Caffè',
          body: '<p>Guarda</p>',
          attachments: const [ForwardedAttachment('gone', Attachment(id: '1', name: 'a', size: 1))],
        );
        expect(await g.provider.saveDraft(forward, isNew: true), isErr<UnexpectedFailure>());
        expect(g.requests.map((r) => r.method), isNot(contains('POST')));
      });

      test('updating after the create reuses the remembered id: one PUT, no search', () async {
        final g = RecordedGmail(routeEmpty);
        okValue(await g.provider.saveDraft(draft, isNew: true));
        okValue(await g.provider.saveDraft(draft, isNew: false));

        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          ['GET ${gmailApi}drafts', 'POST ${gmailApi}drafts', 'PUT ${gmailApi}drafts/$draftId'],
        );
        final put = jsonDecode(g.requests.last.body) as Map;
        expect(put['id'], draftId);
        expect((put['message'] as Map)['raw'], isA<String>());
      });

      test('updating with nothing remembered searches by Message-ID without angle brackets, then PUTs', () async {
        final g = RecordedGmail(route);
        okValue(await g.provider.saveDraft(draft, isNew: false));

        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          ['GET ${gmailApi}drafts', 'PUT ${gmailApi}drafts/$draftId'],
        );
        expect(g.requests.first.url.queryParameters['q'], 'rfc822msgid:c1d2e3f4@postino.example.com');
      });

      test('no draft found by the search is NotFound, nothing is written', () async {
        final g = RecordedGmail(route);
        const d = OutgoingMessage(
          messageId: '<nope@example.com>',
          from: 'ada@gmail.com',
          to: ['bruno@example.com'],
          subject: 's',
          body: '<p>x</p>',
        );
        expect(await g.provider.saveDraft(d, isNew: false), isErr<NotFoundFailure>());
        expect(g.requests.map((r) => r.method), ['GET']);
      });

      test('a 404 on the PUT is NotFound', () async {
        final g = RecordedGmail((r, path) => r.method == 'PUT' ? 'not_found' : route(r, path));
        expect(await g.provider.saveDraft(draft, isNew: false), isErr<NotFoundFailure>());
      });

      test('deleting searches the draft, then DELETEs it', () async {
        final g = RecordedGmail(route);
        okValue(await g.provider.deleteDraft(draft.messageId));

        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          ['GET ${gmailApi}drafts', 'DELETE ${gmailApi}drafts/$draftId'],
        );
      });

      test('deleting an unknown draft is NotFound', () async {
        final g = RecordedGmail(route);
        expect(await g.provider.deleteDraft('<nope@example.com>'), isErr<NotFoundFailure>());
      });

      test('a creation after a restart finds the Bozza the lost reply left, and updates it', () async {
        final g = RecordedGmail(route);
        okValue(await g.provider.saveDraft(draft, isNew: true));
        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          ['GET ${gmailApi}drafts', 'PUT ${gmailApi}drafts/$draftId'],
        );
      });

      test('a draft without a Message-ID is never searched: NotFound', () async {
        final g = RecordedGmail(route);
        const d = OutgoingMessage(
          messageId: '',
          from: 'ada@gmail.com',
          to: ['bruno@example.com'],
          subject: 's',
          body: '<p>x</p>',
        );
        expect(await g.provider.saveDraft(d, isNew: false), isErr<NotFoundFailure>());
        expect(g.requests, isEmpty);
      });

      group('with the expected impronta (#149)', () {
        final expected = DraftContent.of(draft).fingerprint;
        const edit = OutgoingMessage(
          messageId: '<c1d2e3f4@postino.example.com>',
          from: 'Ada Lovelace <ada@gmail.com>',
          to: ['Bruno <bruno@example.com>'],
          subject: 'Caffè è più buono',
          body: '<p>Ciao Bruno, modificata qui.</p>',
        );

        /// [route], the Bozza on Gmail being the recorded [get].
        String Function(http.Request, String) holding(String get) =>
            (r, path) => r.method == 'GET' && path == 'drafts/$draftId' ? get : route(r, path);

        test('the Bozza as uploaded (its MIME re-encoded): read, then written', () async {
          final g = RecordedGmail(holding('draft_get'));
          expect(okValue(await g.provider.saveDraft(edit, isNew: false, expected: expected)), isA<DraftSaved>());
          expect(
            [for (final r in g.requests) '${r.method} ${r.url.path}'],
            ['GET ${gmailApi}drafts', 'GET ${gmailApi}drafts/$draftId', 'PUT ${gmailApi}drafts/$draftId'],
          );
          expect(g.requests[1].url.queryParameters['format'], 'full');
        });

        test('edited in Gmail elsewhere: a Conflitto with the Provider\'s version, nothing written', () async {
          final g = RecordedGmail(holding('draft_get_edited'));
          expect(
            okValue(await g.provider.saveDraft(edit, isNew: false, expected: expected)),
            isA<DraftDiverged>().having(
              (d) => d.provider,
              'provider',
              const DraftContent(
                to: ['Bruno <bruno@example.com>'],
                cc: ['carla@example.com'],
                bcc: ['dario@example.com'],
                subject: 'Caffè domani?',
                body: '<div dir="ltr">Ciao Bruno, ci vediamo domani per il caffè?</div>\r\n',
              ),
            ),
          );
          expect(g.requests.map((r) => r.method), isNot(contains('PUT')));
        });

        test('sent or deleted elsewhere (a 404 on drafts.get): NotFound, nothing written', () async {
          final g = RecordedGmail(holding('not_found'));
          expect(await g.provider.saveDraft(edit, isNew: false, expected: expected), isErr<NotFoundFailure>());
          expect(g.requests.map((r) => r.method), isNot(contains('PUT')));
        });

        test('already the wanted version elsewhere: written, no Conflitto', () async {
          final g = RecordedGmail(holding('draft_get'));
          expect(okValue(await g.provider.saveDraft(draft, isNew: false, expected: 'other')), isA<DraftSaved>());
          expect(g.requests.last.method, 'PUT');
        });

        test('the Bozza read back exactly as rendered here has the impronta it was uploaded with', () async {
          final parsed = MimeMessage.parseFromText(renderMime(draft, gmailNow));
          String data(String? s) => base64Url.encode(utf8.encode(s!));
          final Map<String, dynamic> message = {
            'id': 'm1',
            'threadId': 't1',
            'labelIds': ['DRAFT'],
            'internalDate': '0',
            'payload': {
              'mimeType': 'multipart/alternative',
              'headers': [
                for (final h in ['From', 'To', 'Cc', 'Bcc', 'Subject', 'Message-Id'])
                  {'name': h, 'value': parsed.getHeaderValue(h)!},
              ],
              'parts': [
                {
                  'partId': '0',
                  'mimeType': 'text/plain',
                  'body': {'data': data(parsed.decodeTextPlainPart())},
                },
                {
                  'partId': '1',
                  'mimeType': 'text/html',
                  'body': {'data': data(parsed.decodeTextHtmlPart())},
                },
              ],
            },
          };
          // What the parser gets back from Gmail for this MIME: the headers as written, the parts decoded.
          final payload = message['payload']! as Map<String, dynamic>;
          final html = (payload['parts'] as List)[1] as Map<String, dynamic>;
          final content = gmailDraftContent(message, gmailBody(payload, html, (html['body'] as Map)['data'] as String));
          expect(content.fingerprint, expected);
        });
      });

      test('offline is an OfflineFailure', () async {
        final h = GmailHarness()..goOffline();
        expect(await h.provider.saveDraft(draft, isNew: true), isErr<OfflineFailure>());
        expect(await h.provider.deleteDraft(draft.messageId), isErr<OfflineFailure>());
      });
    });

    group('Invio', () {
      const messageId = '<c1d2e3f4@postino.example.com>';
      final raw = renderMime(
        const OutgoingMessage(
          messageId: messageId,
          from: 'ada@gmail.com',
          to: ['bruno@example.com'],
          subject: 'Caffè',
          body: '<p>Ciao <b>Bruno</b></p>',
        ),
        gmailNow,
      );

      /// Inviati does not hold the Message-ID; the send succeeds; no Bozza holds it either.
      String route(http.Request r, String path) => switch ((r.method, path)) {
        ('GET', 'messages') => 'messages_sent_search_empty',
        ('POST', 'messages/send') => 'message_send',
        ('GET', 'drafts') => 'drafts_empty',
        _ => fail('unexpected ${r.method} $path'),
      };

      test('a send that stalls is aborted and is an OfflineFailure', () async {
        http.BaseRequest? posted;
        final provider = GmailProvider(
          gmailAccount,
          gmailKeychain(),
          MockClient.streaming((r, _) async {
            if (r.url.path.endsWith('messages/send')) {
              posted = r;
              return Completer<http.StreamedResponse>().future;
            }
            final res = gmailFixture(route(r as http.Request, r.url.path.substring(gmailApi.length)));
            return http.StreamedResponse(
              http.ByteStream.fromBytes(res.bodyBytes),
              res.statusCode,
              headers: res.headers,
            );
          }),
          FakeClock(gmailNow),
          client: gmailTestClient,
          sleep: (_) async {},
          stall: const Duration(milliseconds: 50),
        );
        expect(await provider.send(messageId, raw), isErr<OfflineFailure>());
        await (posted! as http.Abortable).abortTrigger!.timeout(const Duration(seconds: 1));
      });

      test('the first timeout grows with the body: 1 s per 50 KB', () {
        expect(sendTimeout(0), const Duration(seconds: 30));
        expect(sendTimeout(5 * 1024 * 1024), const Duration(seconds: 30, milliseconds: 104857));
        expect(sendTimeout(35 * 1000 * 1000), const Duration(seconds: 730));
      });

      test(
        'Inviati is searched by Message-ID, then one POST of the raw as base64url, then the Bozza is looked for',
        () async {
          final g = RecordedGmail(route);
          expect(okValue(await g.provider.send(messageId, raw)), 'm-sent-1');
          expect(
            [for (final r in g.requests) '${r.method} ${r.url.path}'],
            ['GET ${gmailApi}messages', 'POST ${gmailApi}messages/send', 'GET ${gmailApi}drafts'],
          );
          final search = g.requests.first.url.queryParameters;
          expect(search['q'], 'rfc822msgid:c1d2e3f4@postino.example.com');
          expect(search['labelIds'], sentLabelId);
          final body = jsonDecode(g.requests[1].body) as Map;
          expect(body.keys, ['raw']);
          expect(utf8.decode(base64Url.decode(base64Url.normalize(body['raw'] as String))), raw);
        },
      );

      test('a reply goes with its threadId, so it stays in the Conversazione', () async {
        final g = RecordedGmail(route);
        okValue(await g.provider.send(messageId, raw, threadId: 't-1'));
        final body = jsonDecode(g.requests[1].body) as Map;
        expect(body['threadId'], 't-1');
      });

      test('a message already in Inviati is not sent again: no POST, but its Bozza is deleted', () async {
        final g = RecordedGmail(
          (r, path) => switch ((r.method, path)) {
            ('GET', 'messages') => 'messages_sent_search_hit',
            ('GET', 'drafts') => 'drafts_list',
            ('DELETE', 'drafts/r-4410200000000000001') => 'draft_delete',
            _ => route(r, path),
          },
        );
        expect(okValue(await g.provider.send(messageId, raw)), 'm-sent-1');
        expect(
          [for (final r in g.requests) '${r.method} ${r.url.path}'],
          ['GET ${gmailApi}messages', 'GET ${gmailApi}drafts', 'DELETE ${gmailApi}drafts/r-4410200000000000001'],
        );
      });

      test('after the send its Bozza is deleted; a failure there is ignored', () async {
        final g = RecordedGmail(
          (r, path) => switch ((r.method, path)) {
            ('GET', 'drafts') => 'drafts_list',
            ('DELETE', 'drafts/r-4410200000000000001') => 'rate_limited',
            _ => route(r, path),
          },
        );
        expect(okValue(await g.provider.send(messageId, raw)), 'm-sent-1');
        expect(g.requests.last.method, 'DELETE');
      });

      test('a 413 is a SizeLimitFailure with the Gmail limit', () async {
        final g = RecordedGmail((r, path) => path == 'messages/send' ? 'request_too_large' : route(r, path));
        expect(
          await g.provider.send(messageId, raw),
          isA<Err<Object?>>().having(
            (e) => e.failure,
            'failure',
            isA<SizeLimitFailure>().having((f) => f.limitBytes, 'limitBytes', gmailSendLimitBytes),
          ),
        );
      });

      test('a 400 «Message too large» is a SizeLimitFailure too', () async {
        final g = RecordedGmail((r, path) => path == 'messages/send' ? 'request_too_large_400' : route(r, path));
        expect(await g.provider.send(messageId, raw), isErr<SizeLimitFailure>());
      });

      test('another 400 is a RejectedFailure with Gmail\'s message', () async {
        final g = RecordedGmail((r, path) => path == 'messages/send' ? 'bad_request' : route(r, path));
        expect(
          await g.provider.send(messageId, raw),
          isA<Err<String>>().having(
            (e) => e.failure,
            'failure',
            isA<RejectedFailure>().having((f) => f.reason, 'reason', contains('Invalid To header')),
          ),
        );
      });

      test('offline is an OfflineFailure', () async {
        final h = GmailHarness()..goOffline();
        expect(await h.provider.send(messageId, raw), isErr<OfflineFailure>());
      });
    });

    test('a 404 on a body is NotFound', () async {
      final g = RecordedGmail((r, path) => 'not_found');
      expect(await g.provider.fetchBody(_f1), isErr<NotFoundFailure>());
    });

    test('a 429 is retried with backoff and jitter, then is a RateLimitFailure', () async {
      final g = RecordedGmail((r, path) => 'rate_limited');
      expect(await g.provider.initialSync(), isErr<RateLimitFailure>());
      expect(g.requests, hasLength(6));
      for (var n = 0; n < 5; n++) {
        final ms = g.sleeps[n].inMilliseconds;
        expect(ms, inInclusiveRange((1 << n) * 1000, (1 << n) * 1250));
      }
    });

    test('the temporary block end is parsed from the body, else the header', () async {
      final g = RecordedGmail((r, path) => 'rate_limited');
      expect(
        await g.provider.initialSync(),
        isA<Err<SyncBatch>>().having(
          (e) => e.failure,
          'failure',
          isA<RateLimitFailure>().having((f) => f.retryAfter, 'retryAfter', DateTime.utc(2026, 10, 28, 12, 0, 5)),
        ),
      );
      final h = GmailProvider(
        gmailAccount,
        gmailKeychain(),
        MockClient((r) async => http.Response('{}', 429, headers: {'retry-after': '90'})),
        FakeClock(gmailNow),
        client: gmailTestClient,
        sleep: (d) async {},
      );
      expect(
        (await h.initialSync() as Err).failure.toString(),
        'RateLimitFailure(retryAfter: ${gmailNow.add(const Duration(seconds: 90))})',
      );
    });

    test('Retry-After is honoured, capped at 32 s', () async {
      for (final (header, expected) in [('7', 7), ('120', 32)]) {
        var limited = true;
        final sleeps = <Duration>[];
        final p = GmailProvider(
          gmailAccount,
          gmailKeychain(),
          MockClient((r) async {
            if (limited) {
              limited = false;
              return http.Response('{}', 429, headers: {'retry-after': header});
            }
            return gmailFixture('history_empty');
          }),
          FakeClock(gmailNow),
          client: gmailTestClient,
          sleep: (d) async => sleeps.add(d),
        );
        expect(okValue(await p.incrementalSync('4200')).cursor, '4242');
        expect(sleeps, [Duration(seconds: expected)]);
      }
    });

    test('a 429 on one message mid-page is retried and the sync completes', () async {
      final ids = [for (var i = 0; i < 12; i++) 'm$i'];
      var failedOnce = false;
      final sleeps = <Duration>[];
      final stored = <int>[];
      final p = GmailProvider(
        gmailAccount,
        gmailKeychain(),
        MockClient((r) async {
          final path = r.url.path.substring(gmailApi.length);
          if (path == 'messages/m7' && !failedOnce) {
            failedOnce = true;
            return gmailFixture('rate_limited');
          }
          if (path == 'messages') {
            return gmailJson({
              'messages': [
                for (final id in ids) {'id': id, 'threadId': 't$id'},
              ],
            });
          }
          if (path.startsWith('messages/')) {
            return gmailJson({
              'id': path.substring(9),
              'threadId': 't',
              'labelIds': <String>[],
              'snippet': '',
              'internalDate': '1000',
              'payload': {'headers': <Object?>[]},
            });
          }
          return path == 'profile' ? gmailJson({'historyId': '1'}) : gmailJson({'labels': <Object?>[]});
        }),
        FakeClock(gmailNow),
        client: gmailTestClient,
        sleep: (d) async => sleeps.add(d),
      );
      final batch = okValue(await p.initialSync(onPage: (m, _) async => stored.add(m.length)));
      expect(batch.messages, hasLength(12));
      expect(stored, [12]);
      expect(sleeps.where((d) => d >= const Duration(seconds: 1)), hasLength(1));
      expect(sleeps.where((d) => d == const Duration(milliseconds: 125)), hasLength(3));
    });

    test('at most three message GETs at a time: two devices on one Account stay under the quota (#395)', () async {
      final ids = [for (var i = 0; i < 10; i++) 'm$i'];
      var inFlight = 0;
      var most = 0;
      final p = GmailProvider(
        gmailAccount,
        gmailKeychain(),
        MockClient((r) async {
          final path = r.url.path.substring(gmailApi.length);
          if (path == 'messages') {
            return gmailJson({
              'messages': [
                for (final id in ids) {'id': id, 'threadId': 't$id'},
              ],
            });
          }
          if (path.startsWith('messages/')) {
            most = max(most, ++inFlight);
            await Future<void>.delayed(Duration.zero);
            inFlight--;
            return gmailJson({
              'id': path.substring(9),
              'threadId': 't',
              'labelIds': <String>[],
              'snippet': '',
              'internalDate': '1000',
              'payload': {'headers': <Object?>[]},
            });
          }
          return path == 'profile' ? gmailJson({'historyId': '1'}) : gmailJson({'labels': <Object?>[]});
        }),
        FakeClock(gmailNow),
        client: gmailTestClient,
        sleep: (d) async {},
      );
      expect(okValue(await p.initialSync()).messages, hasLength(10));
      expect(most, 3);
    });

    test('persistent 429s on page two fail the initial sync, with what came stored (#394)', () async {
      final stored = <int>[];
      final p = GmailProvider(
        gmailAccount,
        gmailKeychain(),
        MockClient((r) async {
          final path = r.url.path.substring(gmailApi.length);
          return switch (path) {
            'messages/m120' => gmailFixture('rate_limited'),
            'messages' => gmailJson({
              'messages': [
                for (var i = 0; i < 150; i++) {'id': 'm$i', 'threadId': 't'},
              ],
            }),
            'profile' => gmailJson({'historyId': '1'}),
            'labels' => gmailJson({'labels': <Object?>[]}),
            _ => gmailJson({
              'id': path.substring(9),
              'threadId': 't',
              'labelIds': <String>[],
              'internalDate': '1000',
              'payload': {'headers': <Object?>[]},
            }),
          };
        }),
        FakeClock(gmailNow),
        client: gmailTestClient,
        sleep: (_) async {},
      );
      expect(await p.initialSync(onPage: (m, _) async => stored.add(m.length)), isErr<RateLimitFailure>());
      // Page two is chunked from m100: m120 is in the chunk m118..m120, whose other two come and are stored; the
      // chunks after it are not asked.
      expect(stored, [100, 20]);
    });

    test('a 429 that clears on retry is not a failure', () async {
      var limited = true;
      final g = RecordedGmail((r, path) {
        if (path == 'history' && limited) {
          limited = false;
          return 'rate_limited';
        }
        return 'history_empty';
      });
      expect(okValue(await g.provider.incrementalSync('4200')).cursor, '4242');
      expect(g.sleeps.single.inMilliseconds, inInclusiveRange(1000, 1250));
    });
  });

  test('the change signal is IMAP IDLE on Gmail, as the Account, with a valid token', () async {
    late (String, String, int, ServerSecurity, bool) seen;
    late Future<String> Function() token;
    final p = GmailProvider(
      gmailAccount,
      gmailKeychain(),
      MockClient((_) async => fail('no HTTP')),
      FakeClock(gmailNow),
      client: gmailTestClient,
      idle:
          ({
            required String host,
            required String user,
            int port = 993,
            ServerSecurity security = ServerSecurity.ssl,
            accessToken,
            password,
            onBadCertificate,
            connect = connectImap,
          }) {
            seen = (host, user, port, security, password != null);
            token = accessToken!;
            return Stream.value(ChangeSignal.changed);
          },
    );
    expect(await p.changes.toList(), [ChangeSignal.changed]);
    expect(seen, ('imap.gmail.com', 'ada@gmail.com', 993, ServerSecurity.ssl, false));
    expect(await token(), 'ya29.initial');
  });
}

/// Answers with [answer], or (null) hangs until the request is aborted, as a stalled download would.
class _Hanging(final http.Response? Function(String path) answer, final Completer<void> started)
    extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (answer(request.url.path) case final r?) {
      return http.StreamedResponse(Stream.value(r.bodyBytes), r.statusCode, contentLength: r.bodyBytes.length);
    }
    started.complete();
    await (request as http.Abortable).abortTrigger;
    throw http.RequestAbortedException(request.url);
  }
}
