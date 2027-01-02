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

/// What a [RulesLink] and the extensions of the server leave to the Regole of an Account.
class const RulesStatus({
  /// Se il server esegue le Regole di Postino.
  required final RulesLink link,

  /// Se è attivo uno script altrui: eseguire le Regole di Postino vuol dire aggiungergli il richiamo.
  final bool foreign = false,

  /// Le condizioni e le Azioni che il server non sa fare, da mostrare disattivate.
  final Set<RuleTraitKind> unsupported = const {},
}) extends Equatable {
  /// Crea lo stato.
  this;

  /// Whether a new Regola can be created, if need be after a confirmation.
  bool get takesNew => link != RulesLink.blocked && link != RulesLink.unreadable;

  /// Whether the server can do all that [content] says.
  bool does(RuleContent content) =>
      [...content.conditions, ...content.actions].every((t) => !unsupported.contains(t.kind));

  @override
  List<Object?> get props => [link, foreign, unsupported];
}
