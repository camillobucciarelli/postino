import 'package:equatable/equatable.dart';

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

  /// Le condizioni e le Azioni che il server non sa fare, da mostrare disattivate.
  final Set<RuleTraitKind> unsupported = const {},
}) extends Equatable {
  /// Crea lo stato.
  this;

  @override
  List<Object?> get props => [link, unsupported];
}
