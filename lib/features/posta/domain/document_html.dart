import 'package:html/dom.dart';

/// [doc] as HTML, with a doctype that means what the sender's did. `package:html` writes one with a public id without
/// its `PUBLIC` keyword, and the next parser no longer sees the old doctypes that ask for quirks mode.
String documentHtml(Document doc) =>
    '${doctypeHtml(doc)}${doc.nodes.where((n) => n is! DocumentType).map((n) => n is Element ? n.outerHtml : '').join()}';

/// The doctype of [doc], empty if it has none.
String doctypeHtml(Document doc) {
  final type = doc.nodes.whereType<DocumentType>().firstOrNull;
  if (type == null) return '';
  // An id is the sender's text: it must not close the quotes or the tag.
  String quoted(String id) => '"${id.replaceAll(RegExp('["<>]'), '')}"';
  final (public, system) = (type.publicId, type.systemId);
  final ids = [
    if (public != null) 'PUBLIC ${quoted(public)}' else if (system != null) 'SYSTEM',
    if (system != null) quoted(system),
  ];
  return '<!DOCTYPE ${[type.name ?? 'html', ...ids].join(' ')}>';
}
