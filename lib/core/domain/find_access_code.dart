// Regular expressions split across lines: no whitespace is wanted between their pieces.
// ignore_for_file: missing_whitespace_between_adjacent_strings
import 'access_code.dart';

/// The Codice di accesso in the text of a mail (#466), in Italian or English; null when there is none, or when it is
/// not sure which one it is: a missing button costs less than a wrong code copied and its message deleted.
/// On the device, by rules: a phrase that names an access code, and one candidate near it that is not an amount, a
/// date, a phone, an order or a discount.
AccessCode? findAccessCode(String text) {
  // Links and addresses hold tokens and numbers that are never the code.
  final clean = text.replaceAll(_invisible, '').replaceAll(_links, ' ');
  final phrases = [
    for (final m in _strong.allMatches(clean)) (start: m.start, end: m.end, strong: true),
    if (!_place.hasMatch(clean))
      for (final m in _shared.allMatches(clean)) (start: m.start, end: m.end, strong: true),
    if (_support.hasMatch(clean) && !_commerce.hasMatch(clean))
      for (final m in _weak.allMatches(clean)) (start: m.start, end: m.end, strong: false),
  ];
  if (phrases.isEmpty) return null;
  final candidates = [
    for (final m in _candidate.allMatches(clean))
      if (_plausible(clean, m)) (start: m.start, end: m.end, value: _value(m[0]!)),
  ];
  // The surest first: right after the phrase («your code is 482913»), then near it on either side.
  for (final near in [_right, _around]) {
    final values = {
      for (final c in candidates)
        for (final p in phrases)
          if (near(clean, p, c) && (p.strong || _onlyDigits.hasMatch(c.value))) c.value,
    };
    if (values.length == 1) return AccessCode(values.single);
    if (values.length > 1) return null;
  }
  return null;
}

typedef _Phrase = ({int start, int end, bool strong});
typedef _Candidate = ({int start, int end, String value});

/// [c] follows [p] with nothing between but «is», «è», a colon, spaces: or opens the text right before it
/// («482913 is your verification code»).
bool _right(String text, _Phrase p, _Candidate c) {
  if (c.start >= p.end) return _link.hasMatch(text.substring(p.end, c.start));
  return c.end <= p.start && _linkBack.hasMatch(text.substring(c.end, p.start));
}

/// [c] within a sentence or two of [p].
bool _around(String text, _Phrase p, _Candidate c) =>
    c.start >= p.end ? c.start - p.end <= 160 : c.end <= p.start && p.start - c.end <= 40;

/// Not what else a mail has in short numbers and capitals.
bool _plausible(String text, RegExpMatch m) {
  final raw = m[0]!;
  final value = _value(raw);
  final digits = RegExp(r'\d').allMatches(value).length;
  if (digits == 0 || value.length < 4) return false;
  if (digits < value.length) {
    // Letters and digits: at least two digits, so that a name («WINDOWS11») or a word is not one.
    if (value.replaceAll('-', '').length < 6 || digits < 2) return false;
  } else {
    // A year, and the same digit all along (a sample).
    if (_year.hasMatch(value) || value.split('').toSet().length == 1) return false;
  }
  final before = text.substring(m.start < 40 ? 0 : m.start - 40, m.start);
  final after = text.substring(m.end, m.end + 16 > text.length ? text.length : m.end + 16);
  return !_otherNumber.hasMatch(before) && !_unit.hasMatch(after) && !_currency.hasMatch(before);
}

/// Without its spaces and, between digits, its hyphen: «482-913» is typed 482913, «K7D-9QX» as it is.
String _value(String raw) {
  final joined = raw.replaceAll(RegExp(r'\s'), '');
  return RegExp(r'^[\d-]+$').hasMatch(joined) ? joined.replaceAll('-', '') : joined;
}

RegExp _words(String pattern) => RegExp(pattern, caseSensitive: false, unicode: true);

/// Zero-width characters and the soft hyphen that mails hide in their preview.
final _invisible = RegExp('[\u00ad\u034f\u200b-\u200f\u2060\ufeff]');
final _links = RegExp(r'https?://\S+|www\.\S+|\S+@\S+');

/// What only an access code is called.
final _strong = _words(
  r"\bcodic[ei] (?:di |d[’'])?(?:verifica|sicurezza|autenticazione|autorizzazione|login|identificazione|otp)\b"
  r'|\bcodice (?:monouso|usa e getta|temporaneo|univoco di accesso)\b'
  r'|\b(?:password|pin) (?:monouso|usa e getta)\b'
  r'|\botp\b'
  r'|\bone[- ]time (?:pass(?:word|code)|code|pin)\b'
  r'|\bsingle[- ]use code\b'
  r'|\b(?:verification|security|authentication|authorization|login|log-in|sign[- ]?in|2fa|two-factor) (?:pass)?code\b',
);

/// Names of an access code that a meeting, a room or a network has too: not in a mail about one ([_place]).
final _shared = _words(r"\bcodic[ei] (?:di |d[’'])accesso\b|\baccess code\b|\bpasscode\b");

/// A meeting to join, a place to stay, a network: their code stays good, and the mail is to be kept.
final _place = _words(
  r'\b(?:meeting|webinar|conference|conferenza|riunione|dial[- ]in|booking|reservation|prenotazion[ei]|check-in|soggiorno|your stay|apartment|appartamento|door|porta|cassaforte|wi-?fi)\b',
);

/// What other codes are called too: only with [_support], without [_commerce], and digits only.
final _weak = _words(
  r'\b(?:il tuo|tuo|il) codice\b|\bcodice(?: di (?:conferma|attivazione))?\b|\b(?:your|the|this|confirmation|activation) code\b|\bcode\b',
);

/// What a mail with an access code says around it.
final _support = _words(
  r"\b(?:accedere|accedi|accesso|autentica\w*|verifica\w*|log ?in|sign(?:ing)?[- ]?in|verify|verifying|scade|scadrà|expires?|non condivider\w*|(?:do not|don[’']t|never) share)\b",
);

/// What a shop's mail says: a discount, an order, a booking.
final _commerce = _words(
  r'\b(?:sconto|sconti|coupon|promo\w*|voucher|buono|saldi|offert[ae]|gift card|discount|sale|deal|ordine|order|spedizione|tracking|shipment|prenotazion[ei]|booking|reservation|biglietto|ticket|check-in|ritiro|pickup|locker|fattura|invoice)\b|% off\b',
);

/// Six digits in two halves or one by one, a run of 4 to 8 digits, or capitals and digits; alone, not a piece of a
/// longer number, a date, a time, an amount or a word.
final _candidate = RegExp(
  r'(?:(?<=(?<![\p{L}\d])G-)|(?<![\p{L}\d€$£+/#.,_-])(?<!\d[:.,/ -]))'
  r'(?:\d(?:\s\d){3,7}|\d{3}[ -]\d{3}|\d{4}[ -]\d{4}|\d{4,8}|[A-Z0-9]{3,4}-[A-Z0-9]{3,4}|[A-Z0-9]{6,8})'
  r'(?![\p{L}\d€$£%/_]|[.,:-]\d|-\p{L}| \d)',
  unicode: true,
);
final _onlyDigits = RegExp(r'^\d+$');
final _year = RegExp(r'^(?:19|20)\d\d$');

/// Right before a number: what it is instead.
final _otherNumber = _words(
  r'(?:\b(?:ordine|order|prenotazione|booking|ticket|pratica|fattura|invoice|rif|ref|reference|riferimento|cliente|customer|account|conto|carta|card|tel|telefono|phone|call|chiama\w*|numero|number|n|no|nr|cap|zip|p\.? ?iva|sconto|coupon|promo\w*|voucher|discount|buono|ending in|termina(?:nte)? (?:con|in))\b[ .:#°n]*|[#°] ?)$',
);
final _currency = _words(r'(?:[€$£]|\b(?:eur|euro|usd|gbp|chf)) ?$');
final _unit = _words(r'^ ?(?:[€$£%]|(?:eur|euro|usd|gbp|chf|punti|points|minut\w*|min|ore|hours?|giorni|days?)\b)');

/// Between the phrase and the code after it, and between the code before it and the phrase.
final _link = _words(
  r'^(?:\s+(?:[èe]|is|seguente|following|per \S+(?: \S+)?|for \S+(?: \S+)?|to \S+ \S+)(?=[\s:]))?'
  r'[\s:.\-–—*"«“]*(?:G-)?$',
);
final _linkBack = _words(r'^["»”*]?\s*[-–—:]?\s*(?:[èe]|is)?\s*(?:il|the|your|tuo|your \S+|il tuo|\s)*\s*(?:\S+ )?$');
