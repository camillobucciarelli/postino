/// What happened to a Conversazione in a Sessione di smistamento.
enum TriageOutcome() {
  archived,
  read,
  starred,
  unstarred,
  labelled,
  deleted,
  snoozed,
  replied,
  skipped;

  /// Whether the Conversazione may still be da leggere: the Sessione does not show it again.
  bool get staysUnread => this == starred || this == unstarred || this == labelled || this == skipped;
}
