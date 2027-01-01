// The folders of an IMAP account with QRESYNC and, if asked, LIST-STATUS, for a RecordedImapServer: what GreenMail
// announces neither of. Only the commands of the incremental sync.
import 'recorded_imap_server.dart';

/// A message: its subject and the extra header lines.
typedef FakeMail = ({String subject, List<String> headers});

/// One folder: [deliver] and [expunge] move its UIDNEXT and its HIGHESTMODSEQ as a server does.
class FakeFolder({final String flags = ''}) {
  var modSeq = 1;
  var uidNext = 1;
  var uidValidity = 7;
  final mail = <int, FakeMail>{};
  final _since = <int, int>{};
  final _gone = <int, int>{};

  void deliver(String subject, {List<String> headers = const []}) {
    mail[uidNext] = (subject: subject, headers: headers);
    _since[uidNext++] = ++modSeq;
  }

  void expunge(int uid) {
    mail.remove(uid);
    _gone[uid] = ++modSeq;
  }

  List<int> changedSince(int seq) => [
    for (final uid in mail.keys)
      if (_since[uid]! > seq) uid,
  ];

  List<int> vanishedSince(int seq) => [
    for (final e in _gone.entries)
      if (e.value > seq) e.key,
  ];
}

/// The account; [hanging] folders never answer a SELECT.
class FakeImapFolders(final Map<String, FakeFolder> folders, {final bool listStatus = false}) {
  final hanging = <String>{};

  /// A SEARCH with this is never answered.
  String? hangingSearch;
  String? _selected;

  List<String> answer(String command) {
    final caps = 'IMAP4rev1 ENABLE CONDSTORE QRESYNC${listStatus ? ' LIST-STATUS' : ''}';
    if (command.startsWith('LIST')) {
      return [
        for (final MapEntry(key: path, value: f) in folders.entries) ...[
          '* LIST (${f.flags}) "/" "$path"',
          if (command.contains('STATUS'))
            '* STATUS "$path" (UIDNEXT ${f.uidNext} UIDVALIDITY ${f.uidValidity} HIGHESTMODSEQ ${f.modSeq})',
        ],
      ];
    }
    if (basics(command, capabilities: caps) case final b?) return b;
    if (RegExp('^SELECT "(.+?)"').firstMatch(command) case final m?) {
      if (hanging.contains(m[1])) return hang;
      final f = folders[_selected = m[1]]!;
      return [
        '* ${f.mail.length} EXISTS',
        '* OK [UIDVALIDITY ${f.uidValidity}] ok',
        '* OK [UIDNEXT ${f.uidNext}] ok',
        '* OK [HIGHESTMODSEQ ${f.modSeq}] ok',
        'OK [READ-WRITE] SELECT completed',
      ];
    }
    final f = folders[_selected]!;
    if (hangingSearch case final s? when command.startsWith('UID SEARCH') && command.contains(s)) return hang;
    if (RegExp('^UID SEARCH (.*)').firstMatch(command) case final m?) return ['* SEARCH ${_found(f, m[1]!).join(' ')}'];
    if (RegExp(r'CHANGEDSINCE (\d+) VANISHED').firstMatch(command) case final m?) {
      final since = int.parse(m[1]!);
      final gone = f.vanishedSince(since);
      return [
        if (gone.isNotEmpty) '* VANISHED (EARLIER) ${gone.join(',')}',
        for (final uid in f.changedSince(since)) '* $uid FETCH (UID $uid FLAGS () MODSEQ (${f.modSeq}))',
      ];
    }
    if (RegExp(r'^UID FETCH ([\d,:]+) (.*)').firstMatch(command) case final m?) {
      return [
        for (final uid in _uids(m[1]!))
          if (f.mail[uid] case final mail?)
            m[2]!.contains('BODY') ? _whole(uid, mail, m[2]!) : '* $uid FETCH (UID $uid FLAGS ())',
      ];
    }
    return ['BAD unexpected $command'];
  }

  static Iterable<int> _found(FakeFolder f, String criteria) {
    if (RegExp(r'^UID (\d+):\*').firstMatch(criteria) case final m?) {
      return f.mail.keys.where((uid) => uid >= int.parse(m[1]!));
    }
    if (RegExp('HEADER Message-ID "(.+?)"').firstMatch(criteria) case final m?) {
      return [
        for (final MapEntry(key: uid, value: mail) in f.mail.entries)
          if ('<${mail.subject}@example.com>' == m[1]) uid,
      ];
    }
    return f.mail.keys;
  }

  static Iterable<int> _uids(String set) => [
    for (final part in set.split(','))
      if (part.split(':') case [final a, final b])
        for (var u = int.parse(a); u <= int.parse(b); u++) u
      else
        int.parse(part),
  ];

  static String _whole(int uid, FakeMail mail, String what) {
    final text = [
      'From: bob@example.com',
      'To: ada@icloud.com',
      'Subject: ${mail.subject}',
      'Date: Sun, 01 Nov 2026 10:00:00 +0000',
      'Message-ID: <${mail.subject}@example.com>',
      ...mail.headers,
      '',
      if (what.contains('BODY.PEEK[]')) 'Testo',
      '',
    ].join('\r\n');
    final part = what.contains('HEADER') ? 'BODY[HEADER]' : 'BODY[]';
    return '* $uid FETCH (UID $uid FLAGS () INTERNALDATE "01-Nov-2026 10:00:00 +0000" $part ${literal(text)})';
  }
}
