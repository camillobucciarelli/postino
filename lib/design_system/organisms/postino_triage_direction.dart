import '../tokens/postino_icons.dart';
import '../tokens/postino_swipe_tone.dart';

/// Which way a card of the Sessione di smistamento goes, in the order of its buttons.
enum PostinoTriageDirection() {
  /// Il dito va a sinistra.
  left,

  /// Il dito va in basso.
  down,

  /// Il dito va in alto.
  up,

  /// Il dito va a destra.
  right;

  /// La freccia della direzione.
  PostinoIconData get arrow => switch (this) {
    left => PostinoIcons.arrowLeft,
    down => PostinoIcons.arrowDown,
    up => PostinoIcons.arrowUp,
    right => PostinoIcons.arrowRight,
  };

  /// Se la scheda esce di lato.
  bool get horizontal => this == left || this == right;
}

/// The Azione of each direction.
typedef PostinoTriageActions = Map<PostinoTriageDirection, PostinoSwipeAction>;
