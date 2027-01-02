import 'package:equatable/equatable.dart';

import 'rule_content.dart';
import 'rule_trait.dart';

/// Whether the server runs the script with the Regole of Postino.
enum RulesLink() {
  /// Sì, oppure lo farà da solo alla prima Regola: non c'è niente da confermare.
  on,

  /// Postino non ha ancora Regole e c'è uno script altrui attivo: la prima Regola chiede conferma per aggiungere il
  /// richiamo.
  confirm,

  /// Postino ha Regole, ma il server non le esegue più: il richiamo è sparito, o un altro script è attivo.
  off,

  /// Lo script altrui attivo non può richiamare quello di Postino: il server non ha `include`, o lo script non si legge.
  blocked,

  /// Lo script di Postino è stato cambiato altrove e Postino non lo sa leggere: non lo sovrascrive mai.
  unreadable,
}

/// Why the active script of someone else cannot call the one of Postino ([RulesLink.blocked]).
enum RulesObstacle() {
  /// Il server non ha `include`: esegue uno script solo.
  noInclude,

  /// Postino non sa leggere lo script altrui, quindi non gli aggiunge niente.
  unreadableScript,
}

/// What a [RulesLink] and the extensions of the server leave to the Regole of an Account.
class const RulesStatus({
  /// Se il server esegue le Regole di Postino.
  required final RulesLink link,

  /// Se è attivo uno script altrui: eseguire le Regole di Postino vuol dire aggiungergli il richiamo.
  final bool foreign = false,

  /// Perché il richiamo non si può aggiungere; null se non è [RulesLink.blocked].
  final RulesObstacle? obstacle,

  /// Le condizioni e le Azioni che il server non sa fare, da mostrare disattivate.
  final Set<RuleTraitKind> unsupported = const {},
}) extends Equatable {
  /// Crea lo stato.
  this;

  /// The same server, that now runs the Regole of Postino.
  RulesStatus get running => RulesStatus(link: RulesLink.on, foreign: foreign, unsupported: unsupported);

  /// Whether a new Regola can be created, if need be after a confirmation.
  bool get takesNew => link != RulesLink.blocked && link != RulesLink.unreadable;

  /// Whether the server can do all that [content] says.
  bool does(RuleContent content) =>
      [...content.conditions, ...content.actions].every((t) => !unsupported.contains(t.kind));

  @override
  List<Object?> get props => [link, foreign, obstacle, unsupported];
}
