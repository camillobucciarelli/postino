import 'litehtml_render.dart';

/// [LitehtmlRender] (`Picture`, dimensioni e contenuto per selezione e Semantics) dei documenti usciti dalla vista, senza DOM
/// nativo: rientrando in vista si ridisegnano subito e il DOM
/// si ricrea solo quando serve (link, nuova larghezza).
///
/// LRU per numero di documenti, [maxEntries] (32 di default). Lo spike #66 misurava ~0,2 MB per documento fuori vista
/// contro ~2 MB con il DOM vivo: ~6–7 MB al massimo. Le immagini disegnate restano vive con la loro `Picture` e non
/// sono in quel conto.
// ponytail: limite per numero, non per byte; per byte (`Picture.approximateBytesUsed`) se le immagini pesano.
class LitehtmlPictureCache({final int maxEntries = 32}) {
  /// Quella usata da `LitehtmlView`.
  static final shared = LitehtmlPictureCache();

  /// In ordine di inserimento: la prima è la meno recente.
  final _entries = <(String, double, double), LitehtmlRender>{};

  int get length => _entries.length;

  /// Toglie e restituisce la resa di [html] a [width] e [textScale]: da qui in poi la `Picture` è del chiamante.
  LitehtmlRender? take(String html, double width, {double textScale = 1}) => _entries.remove((html, width, textScale));

  /// Conserva [render] (la sua `Picture` è di qui in poi della cache) e libera la meno recente oltre [maxEntries].
  void put(String html, double width, LitehtmlRender render, {double textScale = 1}) {
    final key = (html, width, textScale);
    _entries.remove(key)?.picture.dispose();
    _entries[key] = render;
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first)!.picture.dispose();
    }
  }

  /// Libera tutte le `Picture`.
  void clear() {
    for (final render in _entries.values) {
      render.picture.dispose();
    }
    _entries.clear();
  }
}
