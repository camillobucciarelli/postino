import 'dart:ui' as ui;

import 'litehtml_content.dart';

/// Un documento impaginato e disegnato: `picture` e `content` sono nelle coordinate di `size`, che è più larga della
/// vista quando il contenuto non ci sta (chi la mostra la rimpicciolisce).
typedef LitehtmlRender = ({ui.Picture picture, ui.Size size, LitehtmlContent content});
