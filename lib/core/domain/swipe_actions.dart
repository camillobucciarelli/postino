/// An Azione an Impostazione di Postino can bind to a swipe of a row (#147) or of a card of the Sessione di smistamento
/// (#442): the Azioni v1 the UI offers.
enum SwipeAction() {
  /// Archivia.
  archive,

  /// Segna come letto, or non letto on a Conversazione already read.
  markRead,

  /// Stella, or togli la stella on a Conversazione that has it.
  star,

  /// Elimina.
  delete,

  /// Applica Etichetta: opens the picker.
  applyLabel,

  /// Posticipa (#443): opens the picker of the momento di ritorno.
  snooze,
}

/// Which way the row or the card is dragged: the Azione a swipe in that direction runs.
enum SwipeDirection() {
  /// Il dito va a sinistra.
  left,

  /// Il dito va a destra.
  right,

  /// Il dito va in alto: solo nella Sessione di smistamento.
  up,

  /// Il dito va in basso: solo nella Sessione di smistamento.
  down,
}

/// The Azione of each direction; a row of the list has only `left` and `right`.
typedef SwipeActions = ({SwipeAction left, SwipeAction right, SwipeAction up, SwipeAction down});

/// What swiping does until the user chooses: left Archivia, right Segna come letto, up Stella, down Elimina.
const swipeActionsDefault = (
  left: SwipeAction.archive,
  right: SwipeAction.markRead,
  up: SwipeAction.star,
  down: SwipeAction.delete,
);

/// The Azione of one direction.
extension SwipeActionOf on SwipeActions {
  /// L'Azione di [direction].
  SwipeAction of(SwipeDirection direction) => switch (direction) {
    SwipeDirection.left => left,
    SwipeDirection.right => right,
    SwipeDirection.up => up,
    SwipeDirection.down => down,
  };
}
