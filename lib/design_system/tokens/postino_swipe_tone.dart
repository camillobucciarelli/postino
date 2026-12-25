import 'dart:ui' show Color;

import 'postino_colors.dart';
import 'postino_icons.dart';

/// The colour an Azione has wherever it shows: behind a swiped row, on the card, the buttons and the summary of the
/// Sessione di smistamento. It follows the Azione, never the direction.
enum PostinoSwipeTone() {
  /// Archivia.
  archive,

  /// Elimina.
  delete,

  /// Segna come letto/non letto.
  read,

  /// Stella.
  star,

  /// Applica Etichetta.
  label,

  /// Posticipa.
  snooze,
}

/// What a swipe shows: the Azione's label, icon and tone.
typedef PostinoSwipeAction = ({String label, PostinoIconData icon, PostinoSwipeTone tone});

/// The colours of a [PostinoSwipeTone].
extension PostinoSwipeColors on PostinoColors {
  /// Il fondo di [tone] e il colore di icona e testo sopra.
  (Color, Color) swipe(PostinoSwipeTone tone) => switch (tone) {
    PostinoSwipeTone.archive => (swipeArchiveBg, swipeFg),
    PostinoSwipeTone.delete => (swipeDeleteBg, swipeFg),
    PostinoSwipeTone.read || PostinoSwipeTone.label => (swipeReadBg, swipeFg),
    PostinoSwipeTone.snooze => (swipeSnoozeBg, swipeFg),
    PostinoSwipeTone.star => (swipeStarBg, swipeStarFg),
  };
}
