///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsIt = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.it,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <it>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// it: 'Postino'
	String get appTitle => 'Postino';

	/// it: 'Posta unificata'
	String get postaUnificata => 'Posta unificata';

	/// it: 'Posta in arrivo'
	String get postaInArrivo => 'Posta in arrivo';

	/// it: 'Account'
	String get account => 'Account';

	/// it: '(one) {$n account} (other) {$n account}'
	String accountCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} account',
		other: '${n} account',
	);

	late final Translations$sidebar$it sidebar = Translations$sidebar$it.internal(_root);
	late final Translations$listWidth$it listWidth = Translations$listWidth$it.internal(_root);

	/// it: 'Account $address'
	String drawerAccount({required Object address}) => 'Account ${address}';

	/// it: 'Cestino'
	String get cestino => 'Cestino';

	late final Translations$onboarding$it onboarding = Translations$onboarding$it.internal(_root);
	late final Translations$daRicollegare$it daRicollegare = Translations$daRicollegare$it.internal(_root);
	late final Translations$connect$it connect = Translations$connect$it.internal(_root);
	late final Translations$aggiornamenti$it aggiornamenti = Translations$aggiornamenti$it.internal(_root);
	late final Translations$offline$it offline = Translations$offline$it.internal(_root);
	late final Translations$syncStatus$it syncStatus = Translations$syncStatus$it.internal(_root);
	late final Translations$list$it list = Translations$list$it.internal(_root);
	late final Translations$sezioni$it sezioni = Translations$sezioni$it.internal(_root);
	late final Translations$smistamento$it smistamento = Translations$smistamento$it.internal(_root);
	late final Translations$conversazione$it conversazione = Translations$conversazione$it.internal(_root);
	late final Translations$composizione$it composizione = Translations$composizione$it.internal(_root);
	late final Translations$bozze$it bozze = Translations$bozze$it.internal(_root);
	late final Translations$inviati$it inviati = Translations$inviati$it.internal(_root);
	late final Translations$impostazioni$it impostazioni = Translations$impostazioni$it.internal(_root);
	late final Translations$bucket$it bucket = Translations$bucket$it.internal(_root);
	late final Translations$segnalazione$it segnalazione = Translations$segnalazione$it.internal(_root);
	late final Translations$tray$it tray = Translations$tray$it.internal(_root);
	late final Translations$selettoreEtichette$it selettoreEtichette = Translations$selettoreEtichette$it.internal(_root);
	late final Translations$notificheEtichette$it notificheEtichette = Translations$notificheEtichette$it.internal(_root);
	late final Translations$etichetteAutomatiche$it etichetteAutomatiche = Translations$etichetteAutomatiche$it.internal(_root);
	late final Translations$notifiche$it notifiche = Translations$notifiche$it.internal(_root);
	late final Translations$cerca$it cerca = Translations$cerca$it.internal(_root);
	late final Translations$conflitti$it conflitti = Translations$conflitti$it.internal(_root);
	late final Translations$azioni$it azioni = Translations$azioni$it.internal(_root);
	late final Translations$svuotaCestino$it svuotaCestino = Translations$svuotaCestino$it.internal(_root);
	late final Translations$scorrimento$it scorrimento = Translations$scorrimento$it.internal(_root);
	late final Translations$passwordForm$it passwordForm = Translations$passwordForm$it.internal(_root);
	late final Translations$accounts$it accounts = Translations$accounts$it.internal(_root);
	late final Translations$posticipa$it posticipa = Translations$posticipa$it.internal(_root);
	late final Translations$regole$it regole = Translations$regole$it.internal(_root);
	late final Translations$codice$it codice = Translations$codice$it.internal(_root);
}

// Path: sidebar
class Translations$sidebar$it {
	Translations$sidebar$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Chiudi la barra laterale'
	String get close => 'Chiudi la barra laterale';

	/// it: 'Apri la barra laterale'
	String get open => 'Apri la barra laterale';
}

// Path: listWidth
class Translations$listWidth$it {
	Translations$listWidth$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Larghezza lista'
	String get label => 'Larghezza lista';

	/// it: '$px pixel'
	String value({required Object px}) => '${px} pixel';

	/// it: 'Torna alla larghezza iniziale'
	String get reset => 'Torna alla larghezza iniziale';
}

// Path: onboarding
class Translations$onboarding$it {
	Translations$onboarding$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Tutte le tue caselle in un posto solo.'
	String get body => 'Tutte le tue caselle in un posto solo.';

	/// it: 'Collega Gmail'
	String get connectGmail => 'Collega Gmail';

	/// it: 'Collega Outlook'
	String get connectOutlook => 'Collega Outlook';

	/// it: 'Collega iCloud'
	String get connectIcloud => 'Collega iCloud';

	/// it: 'Altro IMAP'
	String get connectImap => 'Altro IMAP';

	/// it: 'Indietro'
	String get back => 'Indietro';

	/// it: 'Uso già Postino'
	String get resume => 'Uso già Postino';

	/// it: 'Riprendi da un altro dispositivo'
	String get resumeTitle => 'Riprendi da un altro dispositivo';

	/// it: 'Scegli lo stesso spazio e lo stesso account dell'altro dispositivo. Poi ti servirà il suo codice di abbinamento. Non ricordi quale? Sull'altro dispositivo apri Impostazioni › «Sincronizza su…». Postino non chiede l'accesso alla tua posta.'
	String get resumeBody => 'Scegli lo stesso spazio e lo stesso account dell\'altro dispositivo. Poi ti servirà il suo codice di abbinamento.\n\nNon ricordi quale? Sull\'altro dispositivo apri Impostazioni › «Sincronizza su…».\n\nPostino non chiede l\'accesso alla tua posta.';

	/// it: 'Recupero dei tuoi Account in corso…'
	String get resumeAccounts => 'Recupero dei tuoi Account in corso…';

	/// it: 'Le Impostazioni su $service vengono da una versione di Postino troppo vecchia. Aggiorna Postino sull'altro dispositivo, poi riprova.'
	String resumePlain({required Object service}) => 'Le Impostazioni su ${service} vengono da una versione di Postino troppo vecchia. Aggiorna Postino sull\'altro dispositivo, poi riprova.';

	/// it: 'Le Impostazioni su $service vengono da una versione più nuova di Postino. Aggiorna Postino su questo dispositivo, poi riprova.'
	String resumeNewer({required Object service}) => 'Le Impostazioni su ${service} vengono da una versione più nuova di Postino. Aggiorna Postino su questo dispositivo, poi riprova.';

	/// it: 'Le Impostazioni su $service non si leggono: il file è danneggiato. Su un dispositivo già abbinato scegli «Rigenera la chiave», poi riprova.'
	String resumeDamaged({required Object service}) => 'Le Impostazioni su ${service} non si leggono: il file è danneggiato. Su un dispositivo già abbinato scegli «Rigenera la chiave», poi riprova.';

	/// it: 'Qui non c'è nulla'
	String get emptyTitle => 'Qui non c\'è nulla';

	/// it: 'Su $service, con l'account $address, non ci sono Impostazioni di Postino. Forse sull'altro dispositivo usi un altro account, o un altro spazio.'
	String emptyBody({required Object service, required Object address}) => 'Su ${service}, con l\'account ${address}, non ci sono Impostazioni di Postino.\n\nForse sull\'altro dispositivo usi un altro account, o un altro spazio.';

	/// it: 'In $address non ci sono Impostazioni di Postino. Forse sull'altro dispositivo usi un altro bucket, o un altro spazio.'
	String emptyBucketBody({required Object address}) => 'In ${address} non ci sono Impostazioni di Postino.\n\nForse sull\'altro dispositivo usi un altro bucket, o un altro spazio.';

	/// it: 'Usa un altro account'
	String get emptyRetry => 'Usa un altro account';

	/// it: 'Usa un altro bucket'
	String get emptyBucketRetry => 'Usa un altro bucket';

	/// it: 'Scegli un altro spazio'
	String get emptyOtherSpace => 'Scegli un altro spazio';

	/// it: 'Sincronizzazione: $space'
	String spaceActive({required Object space}) => 'Sincronizzazione: ${space}';

	/// it: 'Sincronizzazione'
	String get spaceTitle => 'Sincronizzazione';

	/// it: 'Questo dispositivo sincronizza le Impostazioni su $space. Se scolleghi lo spazio, il file resta lì per gli altri dispositivi.'
	String spaceBody({required Object space}) => 'Questo dispositivo sincronizza le Impostazioni su ${space}. Se scolleghi lo spazio, il file resta lì per gli altri dispositivi.';

	/// it: 'Scollega'
	String get spaceDisconnect => 'Scollega';

	/// it: 'Hai scelto un altro account: lo spazio è quello di $address. Per cambiarlo scollega lo spazio, poi scegli «Uso già Postino».'
	String spaceOtherAccount({required Object address}) => 'Hai scelto un altro account: lo spazio è quello di ${address}. Per cambiarlo scollega lo spazio, poi scegli «Uso già Postino».';
}

// Path: daRicollegare
class Translations$daRicollegare$it {
	Translations$daRicollegare$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: '$name è da ricollegare'
	String title({required Object name}) => '${name} è da ricollegare';

	/// it: 'Google non accetta più l'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.'
	String get message => 'Google non accetta più l\'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.';

	/// it: 'Accedi'
	String get signIn => 'Accedi';

	/// it: 'Da ricollegare'
	String get status => 'Da ricollegare';

	/// it: 'Microsoft non accetta più l'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.'
	String get microsoftMessage => 'Microsoft non accetta più l\'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.';

	/// it: 'Il server non accetta più la password. La posta resta leggibile ma non si aggiorna finché non accedi.'
	String get passwordMessage => 'Il server non accetta più la password. La posta resta leggibile ma non si aggiorna finché non accedi.';
}

// Path: connect
class Translations$connect$it {
	Translations$connect$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Collegamento non riuscito'
	String get title => 'Collegamento non riuscito';

	/// it: 'Manca $setting: avvia Postino con --dart-define=$setting=… (vedi README).'
	String missingSetting({required Object setting}) => 'Manca ${setting}: avvia Postino con --dart-define=${setting}=… (vedi README).';

	/// it: 'Nessuna connessione: riprova quando sei online.'
	String get offline => 'Nessuna connessione: riprova quando sei online.';

	/// it: 'Serve l'accesso a Gmail: riprova e lascia spuntato il permesso per leggere e gestire la posta.'
	String get missingPermission => 'Serve l\'accesso a Gmail: riprova e lascia spuntato il permesso per leggere e gestire la posta.';

	/// it: 'Servono i permessi per leggere e inviare la posta: riprova e lasciali spuntati.'
	String get missingPermissionMicrosoft => 'Servono i permessi per leggere e inviare la posta: riprova e lasciali spuntati.';

	/// it: 'Hai scelto un altro account: per ricollegare $address scegli quell'account.'
	String wrongAccount({required Object address}) => 'Hai scelto un altro account: per ricollegare ${address} scegli quell\'account.';

	/// it: 'Qualcosa è andato storto: riprova.'
	String get failed => 'Qualcosa è andato storto: riprova.';

	/// it: 'Questo Account è già collegato.'
	String get alreadyConnected => 'Questo Account è già collegato.';

	/// it: 'La tua organizzazione richiede l'approvazione di un amministratore per usare Postino.'
	String get adminConsent => 'La tua organizzazione richiede l\'approvazione di un amministratore per usare Postino.';

	/// it: 'La tua organizzazione non consente l'accesso da questa app o da questo dispositivo.'
	String get organizationPolicy => 'La tua organizzazione non consente l\'accesso da questa app o da questo dispositivo.';
}

// Path: aggiornamenti
class Translations$aggiornamenti$it {
	Translations$aggiornamenti$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'È disponibile Postino $version'
	String available({required Object version}) => 'È disponibile Postino ${version}';

	/// it: 'Aggiorna'
	String get update => 'Aggiorna';

	/// it: 'Chiudi'
	String get dismiss => 'Chiudi';
}

// Path: offline
class Translations$offline$it {
	Translations$offline$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Sei offline'
	String get title => 'Sei offline';

	/// it: 'La posta si aggiornerà al ritorno della rete.'
	String get message => 'La posta si aggiornerà al ritorno della rete.';
}

// Path: syncStatus
class Translations$syncStatus$it {
	Translations$syncStatus$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Sincronizzazione in corso…'
	String get running => 'Sincronizzazione in corso…';

	/// it: 'Aggiornato adesso'
	String get now => 'Aggiornato adesso';

	/// it: '(one) {Aggiornato $n minuto fa} (other) {Aggiornato $n minuti fa}'
	String minutesAgo({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Aggiornato ${n} minuto fa',
		other: 'Aggiornato ${n} minuti fa',
	);

	/// it: 'Aggiornato alle $time'
	String at({required Object time}) => 'Aggiornato alle ${time}';

	/// it: 'Aggiornato il $date'
	String on({required Object date}) => 'Aggiornato il ${date}';

	/// it: 'Offline'
	String get offline => 'Offline';

	/// it: 'Offline · aggiornato alle $time'
	String offlineAt({required Object time}) => 'Offline · aggiornato alle ${time}';

	/// it: 'Offline · aggiornato il $date'
	String offlineOn({required Object date}) => 'Offline · aggiornato il ${date}';

	/// it: 'Aggiornamento non riuscito'
	String get failed => 'Aggiornamento non riuscito';

	/// it: 'Riprova'
	String get retry => 'Riprova';

	/// it: 'Aggiorna la posta'
	String get refresh => 'Aggiorna la posta';

	/// it: 'Posta aggiornata'
	String get done => 'Posta aggiornata';
}

// Path: list
class Translations$list$it {
	Translations$list$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Caricamento dei messaggi'
	String get loading => 'Caricamento dei messaggi';

	/// it: 'Niente di nuovo'
	String get emptyTitle => 'Niente di nuovo';

	/// it: 'I messaggi compaiono qui appena arrivano.'
	String get emptyBody => 'I messaggi compaiono qui appena arrivano.';

	/// it: 'Ieri'
	String get yesterday => 'Ieri';

	/// it: 'Non letto'
	String get unread => 'Non letto';

	/// it: 'con Stella'
	String get starred => 'con Stella';

	/// it: 'account $name'
	String account({required Object name}) => 'account ${name}';

	/// it: '(one) {$n messaggio} (other) {$n messaggi}'
	String messages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} messaggio',
		other: '${n} messaggi',
	);
}

// Path: sezioni
class Translations$sezioni$it {
	Translations$sezioni$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Contrassegnate'
	String get starred => 'Contrassegnate';

	/// it: 'Da leggere'
	String get unread => 'Da leggere';

	/// it: 'Letti'
	String get read => 'Letti';

	/// it: '(one) {$title, $n conversazione} (other) {$title, $n conversazioni}'
	String heading({required num n, required Object title}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${title}, ${n} conversazione',
		other: '${title}, ${n} conversazioni',
	);

	/// it: 'Mostra tutti'
	String get showAll => 'Mostra tutti';

	/// it: 'Mostra tutte le $n $title'
	String showAllLabel({required Object n, required Object title}) => 'Mostra tutte le ${n} ${title}';

	/// it: 'tutti'
	String get scopeAll => 'tutti';
}

// Path: smistamento
class Translations$smistamento$it {
	Translations$smistamento$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Smista'
	String get start => 'Smista';

	/// it: '(one) {Smista $n conversazione da leggere} (other) {Smista $n conversazioni da leggere}'
	String startLabel({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Smista ${n} conversazione da leggere',
		other: 'Smista ${n} conversazioni da leggere',
	);

	/// it: '$n di $total'
	String progress({required Object n, required Object total}) => '${n} di ${total}';

	/// it: 'Conversazioni smistate'
	String get progressBar => 'Conversazioni smistate';

	/// it: 'Esci dallo smistamento'
	String get exit => 'Esci dallo smistamento';

	/// it: 'Annulla ultima azione'
	String get undo => 'Annulla ultima azione';

	/// it: 'Annullato'
	String get undone => 'Annullato';

	/// it: 'Annullamento non riuscito: la conversazione è ancora nel Cestino. Controlla la connessione.'
	String get undoFailed => 'Annullamento non riuscito: la conversazione è ancora nel Cestino. Controlla la connessione.';

	/// it: 'Riprova'
	String get undoRetry => 'Riprova';

	/// it: 'Salta'
	String get skip => 'Salta';

	/// it: 'Rispondi ora'
	String get reply => 'Rispondi ora';

	/// it: 'Tocca per leggere tutto'
	String get open => 'Tocca per leggere tutto';

	/// it: 'Con allegati'
	String get attachments => 'Con allegati';

	/// it: 'Caricamento delle conversazioni da leggere'
	String get loading => 'Caricamento delle conversazioni da leggere';

	/// it: '$progress: $card'
	String card({required Object progress, required Object card}) => '${progress}: ${card}';

	/// it: 'Fatto per oggi'
	String get done => 'Fatto per oggi';

	/// it: 'Niente da smistare'
	String get emptyTitle => 'Niente da smistare';

	/// it: 'Non ci sono conversazioni da leggere.'
	String get emptyBody => 'Non ci sono conversazioni da leggere.';

	/// it: 'Torna alla posta'
	String get back => 'Torna alla posta';

	/// it: '(one) {$n conversazione smistata.} (other) {$n conversazioni smistate.}'
	String summary({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} conversazione smistata.',
		other: '${n} conversazioni smistate.',
	);

	/// it: '(one) {$n conversazione smistata in $minutes minuti.} (other) {$n conversazioni smistate in $minutes minuti.}'
	String summaryTime({required num n, required Object minutes}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} conversazione smistata in ${minutes} minuti.',
		other: '${n} conversazioni smistate in ${minutes} minuti.',
	);

	late final Translations$smistamento$outcomes$it outcomes = Translations$smistamento$outcomes$it.internal(_root);
	late final Translations$smistamento$announce$it announce = Translations$smistamento$announce$it.internal(_root);

	/// it: 'Conversazione uscita dalla posta in arrivo'
	String get next => 'Conversazione uscita dalla posta in arrivo';

	late final Translations$smistamento$rule$it rule = Translations$smistamento$rule$it.internal(_root);
}

// Path: conversazione
class Translations$conversazione$it {
	Translations$conversazione$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Seleziona una Conversazione'
	String get selectTitle => 'Seleziona una Conversazione';

	/// it: 'Scegli una Conversazione dalla lista per leggerla qui.'
	String get selectBody => 'Scegli una Conversazione dalla lista per leggerla qui.';

	/// it: 'a $recipients'
	String to({required Object recipients}) => 'a ${recipients}';

	/// it: 'Caricamento…'
	String get loading => 'Caricamento…';

	/// it: 'Corpo non disponibile offline'
	String get offline => 'Corpo non disponibile offline';

	/// it: 'Corpo non disponibile'
	String get failed => 'Corpo non disponibile';

	/// it: 'Riprova'
	String get retry => 'Riprova';

	/// it: 'Immagini remote bloccate'
	String get imagesBlocked => 'Immagini remote bloccate';

	/// it: 'Mostra immagini'
	String get showImages => 'Mostra immagini';

	/// it: 'Sempre da questo mittente'
	String get alwaysFromSender => 'Sempre da questo mittente';

	/// it: 'me'
	String get me => 'me';

	/// it: 'Da'
	String get from => 'Da';

	/// it: 'A'
	String get toLabel => 'A';

	/// it: 'Data'
	String get date => 'Data';

	/// it: 'Ricevuto su'
	String get receivedOn => 'Ricevuto su';

	/// it: 'Caricarle direbbe al mittente che hai aperto il messaggio.'
	String get imagesBlockedBody => 'Caricarle direbbe al mittente che hai aperto il messaggio.';

	/// it: 'a $recipients, cc $cc'
	String toCc({required Object recipients, required Object cc}) => 'a ${recipients}, cc ${cc}';

	/// it: 'Cc'
	String get cc => 'Cc';

	/// it: 'Mostra testo citato'
	String get showQuoted => 'Mostra testo citato';

	/// it: 'Immagine bloccata'
	String get blockedImage => 'Immagine bloccata';

	/// it: '(one) {$subject, $n messaggio} (other) {$subject, $n messaggi}'
	String announcement({required num n, required Object subject}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${subject}, ${n} messaggio',
		other: '${subject}, ${n} messaggi',
	);

	/// it: 'Importante'
	String get important => 'Importante';

	/// it: 'Apri'
	String get attachmentOpen => 'Apri';

	/// it: 'Scaricamento… $percent%'
	String attachmentDownloading({required Object percent}) => 'Scaricamento… ${percent}%';

	/// it: 'Annulla scaricamento'
	String get attachmentCancel => 'Annulla scaricamento';

	/// it: 'Offline: allegato non ancora scaricato'
	String get attachmentOffline => 'Offline: allegato non ancora scaricato';

	/// it: 'Scaricamento non riuscito'
	String get attachmentFailed => 'Scaricamento non riuscito';

	/// it: 'Altre azioni'
	String get attachmentMore => 'Altre azioni';

	/// it: 'Salva…'
	String get attachmentSave => 'Salva…';

	/// it: 'Salvataggio non riuscito'
	String get attachmentSaveFailed => 'Salvataggio non riuscito';

	/// it: 'Eseguibile: non si apre da Postino. Salvalo solo se ti fidi del mittente'
	String get attachmentExecutable => 'Eseguibile: non si apre da Postino. Salvalo solo se ti fidi del mittente';

	/// it: 'Allegato senza nome'
	String get attachmentUntitled => 'Allegato senza nome';

	/// it: 'Rispondi'
	String get reply => 'Rispondi';

	/// it: 'Rispondi a tutti'
	String get replyAll => 'Rispondi a tutti';

	/// it: 'Inoltra'
	String get forward => 'Inoltra';

	/// it: 'Impossibile inoltrare: messaggio non scaricato'
	String get forwardUnavailable => 'Impossibile inoltrare: messaggio non scaricato';

	/// it: 'Azioni del messaggio'
	String get messageActions => 'Azioni del messaggio';

	/// it: 'Vedi originale'
	String get viewOriginal => 'Vedi originale';

	/// it: 'Messaggio originale'
	String get originalTitle => 'Messaggio originale';

	/// it: 'Questo link porta a un altro sito'
	String get linkWarningTitle => 'Questo link porta a un altro sito';

	/// it: 'Il testo del link mostra un indirizzo diverso da quello vero. Se lo apri, vai su $domain.'
	String linkWarningBody({required Object domain}) => 'Il testo del link mostra un indirizzo diverso da quello vero. Se lo apri, vai su ${domain}.';

	/// it: 'Non si può verificare dove porta questo link. Se lo apri, vai su $domain.'
	String linkUnverifiedBody({required Object domain}) => 'Non si può verificare dove porta questo link. Se lo apri, vai su ${domain}.';

	/// it: 'Il nome del sito usa caratteri speciali (punycode): potrebbe imitarne un altro.'
	String get linkWarningPunycode => 'Il nome del sito usa caratteri speciali (punycode): potrebbe imitarne un altro.';

	/// it: 'Apri il link'
	String get linkOpen => 'Apri il link';

	/// it: 'Non aprire'
	String get linkCancel => 'Non aprire';
}

// Path: composizione
class Translations$composizione$it {
	Translations$composizione$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Nuovo messaggio'
	String get title => 'Nuovo messaggio';

	/// it: 'Scrivi'
	String get write => 'Scrivi';

	/// it: 'Da'
	String get from => 'Da';

	/// it: 'A'
	String get to => 'A';

	/// it: 'Cc'
	String get cc => 'Cc';

	/// it: 'Ccn'
	String get bcc => 'Ccn';

	/// it: 'Oggetto'
	String get subject => 'Oggetto';

	/// it: 'Scrivi il messaggio'
	String get body => 'Scrivi il messaggio';

	/// it: 'Chiudi'
	String get close => 'Chiudi';

	/// it: 'Grassetto'
	String get bold => 'Grassetto';

	/// it: 'Corsivo'
	String get italic => 'Corsivo';

	/// it: 'Sottolineato'
	String get underline => 'Sottolineato';

	/// it: 'Barrato'
	String get strikethrough => 'Barrato';

	/// it: 'Link'
	String get link => 'Link';

	/// it: 'Elenco puntato'
	String get bulletList => 'Elenco puntato';

	/// it: 'Elenco numerato'
	String get numberedList => 'Elenco numerato';

	/// it: 'Indirizzo del link'
	String get linkUrl => 'Indirizzo del link';

	/// it: 'Inserisci'
	String get insert => 'Inserisci';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Corpo del messaggio'
	String get editor => 'Corpo del messaggio';

	/// it: 'Bozza non trovata'
	String get draftNotFound => 'Bozza non trovata';

	/// it: 'Questa Bozza ha allegati: modificala dal client che l'ha creata'
	String get draftWithAttachments => 'Questa Bozza ha allegati: modificala dal client che l\'ha creata';

	/// it: 'Questa Bozza è una risposta: modificala dal client che l'ha creata'
	String get draftReply => 'Questa Bozza è una risposta: modificala dal client che l\'ha creata';

	/// it: 'Invia'
	String get send => 'Invia';

	/// it: 'In attesa d'invio'
	String get queued => 'In attesa d\'invio';

	/// it: 'Annulla'
	String get undo => 'Annulla';

	/// it: 'Il messaggio supera il limite di $mb MB del Provider'
	String tooLarge({required Object mb}) => 'Il messaggio supera il limite di ${mb} MB del Provider';

	/// it: 'Invio non riuscito: riprova'
	String get sendFailed => 'Invio non riuscito: riprova';

	/// it: 'Sei offline: gli allegati dell'inoltro non sono ancora scaricati, riprova in rete'
	String get offlineAttachments => 'Sei offline: gli allegati dell\'inoltro non sono ancora scaricati, riprova in rete';

	/// it: 'Aggiungi almeno un destinatario'
	String get noRecipient => 'Aggiungi almeno un destinatario';

	/// it: 'Allegati'
	String get forwardedAttachments => 'Allegati';

	/// it: 'Allega file'
	String get attach => 'Allega file';

	/// it: 'Rimuovi'
	String get removeAttachment => 'Rimuovi';

	/// it: '«$name»'
	String quotedName({required Object name}) => '«${name}»';

	/// it: '(one) {$names non allegato: il messaggio supererebbe il limite di $mb MB del Provider} (other) {$names non allegati: il messaggio supererebbe il limite di $mb MB del Provider}'
	String attachmentTooLarge({required num n, required Object names, required Object mb}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${names} non allegato: il messaggio supererebbe il limite di ${mb} MB del Provider',
		other: '${names} non allegati: il messaggio supererebbe il limite di ${mb} MB del Provider',
	);

	/// it: '«$name» non allegato: file non leggibile'
	String attachFailed({required Object name}) => '«${name}» non allegato: file non leggibile';

	/// it: 'Impossibile aprire la selezione dei file'
	String get attachPickFailed => 'Impossibile aprire la selezione dei file';

	/// it: '(one) {$n suggerimento} (other) {$n suggerimenti}'
	String suggestions({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} suggerimento',
		other: '${n} suggerimenti',
	);

	/// it: 'Bozza salvata'
	String get draftSaved => 'Bozza salvata';

	/// it: 'Riapri'
	String get reopen => 'Riapri';

	/// it: 'Bozza non salvata: non chiudere, o il testo si perde'
	String get draftNotSaved => 'Bozza non salvata: non chiudere, o il testo si perde';

	late final Translations$composizione$panel$it panel = Translations$composizione$panel$it.internal(_root);
}

// Path: bozze
class Translations$bozze$it {
	Translations$bozze$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Bozze'
	String get title => 'Bozze';

	/// it: 'Nessuna bozza'
	String get emptyTitle => 'Nessuna bozza';

	/// it: 'Le bozze che scrivi restano qui finché non le invii.'
	String get emptyBody => 'Le bozze che scrivi restano qui finché non le invii.';
}

// Path: inviati
class Translations$inviati$it {
	Translations$inviati$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Inviati'
	String get title => 'Inviati';

	/// it: 'In attesa d'invio'
	String get waiting => 'In attesa d\'invio';

	/// it: 'In uscita, in attesa di rete'
	String get offline => 'In uscita, in attesa di rete';

	/// it: 'Invio non riuscito'
	String get failed => 'Invio non riuscito';

	/// it: 'Riprova'
	String get retry => 'Riprova';

	/// it: 'Nessun messaggio inviato'
	String get emptyTitle => 'Nessun messaggio inviato';

	/// it: 'I messaggi che invii compaiono qui.'
	String get emptyBody => 'I messaggi che invii compaiono qui.';
}

// Path: impostazioni
class Translations$impostazioni$it {
	Translations$impostazioni$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Impostazioni'
	String get title => 'Impostazioni';

	/// it: 'Dispositivo'
	String get deviceSection => 'Dispositivo';

	/// it: 'Impostazioni del dispositivo'
	String get device => 'Impostazioni del dispositivo';

	/// it: 'Avvio al login'
	String get launchAtLogin => 'Avvio al login';

	/// it: 'Postino si apre quando accedi al computer e resta nella tray, così la posta continua ad arrivare.'
	String get launchAtLoginBody => 'Postino si apre quando accedi al computer e resta nella tray, così la posta continua ad arrivare.';

	/// it: 'Il sistema non ha accettato la modifica. Riprova, o controlla gli elementi di login nelle impostazioni di sistema.'
	String get launchAtLoginFailed => 'Il sistema non ha accettato la modifica. Riprova, o controlla gli elementi di login nelle impostazioni di sistema.';

	/// it: 'Notifiche immediate'
	String get immediateNotifications => 'Notifiche immediate';

	/// it: 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino chiede di non essere limitato dall'ottimizzazione batteria: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.'
	String get immediateNotificationsBody => 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino chiede di non essere limitato dall\'ottimizzazione batteria: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.';

	/// it: 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino apre le impostazioni dell'ottimizzazione batteria, dove scegli di non ottimizzare Postino: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.'
	String get immediateNotificationsBodySettings => 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino apre le impostazioni dell\'ottimizzazione batteria, dove scegli di non ottimizzare Postino: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.';

	/// it: 'Il sistema non ha avviato le Notifiche immediate. Riprova.'
	String get immediateNotificationsFailed => 'Il sistema non ha avviato le Notifiche immediate. Riprova.';

	/// it: 'Cerca aggiornamenti'
	String get checkForUpdates => 'Cerca aggiornamenti';

	/// it: 'Cerca subito una nuova versione di Postino.'
	String get checkForUpdatesBody => 'Cerca subito una nuova versione di Postino.';

	/// it: 'Informativa sulla privacy'
	String get privacy => 'Informativa sulla privacy';

	/// it: 'Postino $version (build $build)'
	String versionLabel({required Object version, required Object build}) => 'Postino ${version} (build ${build})';

	/// it: 'Postino · sviluppo'
	String get versionDevelopment => 'Postino · sviluppo';

	/// it: 'Postino è aggiornato.'
	String get upToDate => 'Postino è aggiornato.';

	/// it: 'C'è una nuova versione di Postino.'
	String get checkFound => 'C\'è una nuova versione di Postino.';

	/// it: 'Notifiche'
	String get notifications => 'Notifiche';

	/// it: 'Consentite'
	String get notificationsAllowed => 'Consentite';

	/// it: 'Non consentite: la posta nuova arriva senza avviso.'
	String get notificationsDenied => 'Non consentite: la posta nuova arriva senza avviso.';

	/// it: 'Consenti'
	String get notificationsAllow => 'Consenti';

	/// it: 'Prima Azione della notifica'
	String get notificationActionFirst => 'Prima Azione della notifica';

	/// it: 'Seconda Azione della notifica'
	String get notificationActionSecond => 'Seconda Azione della notifica';

	/// it: 'Nessuna'
	String get notificationActionNone => 'Nessuna';

	/// it: 'Sincronizzazione'
	String get syncSection => 'Sincronizzazione';

	/// it: 'Sincronizza su…'
	String get syncTitle => 'Sincronizza su…';

	/// it: 'Nessuno'
	String get syncNone => 'Nessuno';

	/// it: 'Google Drive'
	String get syncDrive => 'Google Drive';

	/// it: 'Dropbox'
	String get syncDropbox => 'Dropbox';

	/// it: 'Object storage S3'
	String get syncS3 => 'Object storage S3';

	/// it: 'In una cartella nascosta'
	String get syncDriveWhere => 'In una cartella nascosta';

	/// it: 'In una cartella visibile, solo di Postino'
	String get syncDropboxWhere => 'In una cartella visibile, solo di Postino';

	/// it: 'Per esperti: un tuo bucket, per esempio su Cloudflare R2'
	String get syncS3Where => 'Per esperti: un tuo bucket, per esempio su Cloudflare R2';

	/// it: 'Le Impostazioni restano su questo dispositivo'
	String get syncNoneWhere => 'Le Impostazioni restano su questo dispositivo';

	/// it: 'Ricollega o cambia account'
	String get syncRowReconnect => 'Ricollega o cambia account';

	/// it: 'Ricollega o cambia bucket'
	String get syncRowReconnectS3 => 'Ricollega o cambia bucket';

	/// it: 'Continua nel browser…'
	String get syncRowBusy => 'Continua nel browser…';

	/// it: 'Si apre nel browser'
	String get syncRowOpens => 'Si apre nel browser';

	/// it: 'Apre un modulo'
	String get syncRowOpensForm => 'Apre un modulo';

	/// it: 'Le Impostazioni di Postino (per esempio le Etichette automatiche) e le credenziali degli Account vengono salvate cifrate in un file nello spazio cloud che scegli. La chiave resta sui tuoi dispositivi.'
	String get syncBody => 'Le Impostazioni di Postino (per esempio le Etichette automatiche) e le credenziali degli Account vengono salvate cifrate in un file nello spazio cloud che scegli. La chiave resta sui tuoi dispositivi.';

	/// it: 'Va bene qualsiasi account, anche se in Postino non ne usi la posta.'
	String get syncNoneAbout => 'Va bene qualsiasi account, anche se in Postino non ne usi la posta.';

	/// it: 'Il file è nascosto nel tuo Google Drive. Postino chiede a Google solo l'accesso a quello spazio nascosto, non ai tuoi file né alla tua posta.'
	String get syncDriveAbout => 'Il file è nascosto nel tuo Google Drive. Postino chiede a Google solo l\'accesso a quello spazio nascosto, non ai tuoi file né alla tua posta.';

	/// it: 'Il file postino-settings.json sta nella cartella di Postino nel tuo Dropbox: non spostarlo e non cancellarlo. Postino può aprire solo quella cartella, non gli altri tuoi file.'
	String get syncDropboxAbout => 'Il file postino-settings.json sta nella cartella di Postino nel tuo Dropbox: non spostarlo e non cancellarlo. Postino può aprire solo quella cartella, non gli altri tuoi file.';

	/// it: 'Il file postino-settings.json sta nel tuo bucket: non cancellarlo. Le chiavi del bucket restano nel portachiavi di questo dispositivo: su ogni altro dispositivo vanno inserite di nuovo.'
	String get syncS3About => 'Il file postino-settings.json sta nel tuo bucket: non cancellarlo. Le chiavi del bucket restano nel portachiavi di questo dispositivo: su ogni altro dispositivo vanno inserite di nuovo.';

	/// it: 'Sincronizza su'
	String get syncChooserTitle => 'Sincronizza su';

	/// it: 'Annulla'
	String get syncCancel => 'Annulla';

	/// it: 'Accesso a $service in corso…'
	String syncBusy({required Object service}) => 'Accesso a ${service} in corso…';

	/// it: 'Google non ha concesso l'accesso allo spazio nascosto di Drive. La sincronizzazione resta com'era.'
	String get syncDenied => 'Google non ha concesso l\'accesso allo spazio nascosto di Drive. La sincronizzazione resta com\'era.';

	/// it: 'Sei offline. Riprova quando torna la rete.'
	String get syncOffline => 'Sei offline. Riprova quando torna la rete.';

	/// it: '$service non risponde. Controlla la rete, poi riprova.'
	String syncNoAnswer({required Object service}) => '${service} non risponde. Controlla la rete, poi riprova.';

	/// it: 'Non è stato possibile collegare $service. Riprova.'
	String syncFailed({required Object service}) => 'Non è stato possibile collegare ${service}. Riprova.';

	/// it: 'Il tuo $service è pieno. Libera spazio, poi riprova: fino ad allora le modifiche restano qui.'
	String syncFull({required Object service}) => 'Il tuo ${service} è pieno. Libera spazio, poi riprova: fino ad allora le modifiche restano qui.';

	/// it: '$service non risponde. Postino riprova da solo tra poco.'
	String syncUnreachable({required Object service}) => '${service} non risponde. Postino riprova da solo tra poco.';

	/// it: '$service ha ricevuto troppe richieste. Postino riprova da solo tra poco.'
	String syncRateLimited({required Object service}) => '${service} ha ricevuto troppe richieste. Postino riprova da solo tra poco.';

	/// it: 'Un altro dispositivo sta salvando le Impostazioni. Postino riprova da solo tra poco.'
	String get syncConflict => 'Un altro dispositivo sta salvando le Impostazioni. Postino riprova da solo tra poco.';

	/// it: '$service ha ricevuto troppe richieste. Riprova tra poco.'
	String syncBusyService({required Object service}) => '${service} ha ricevuto troppe richieste. Riprova tra poco.';

	/// it: 'Il file su $service non è cifrato o è danneggiato: Postino non lo usa. Se è rimasto lì per errore, scegli «Rigenera la chiave» per sostituirlo con le Impostazioni di questo dispositivo.'
	String syncDamaged({required Object service}) => 'Il file su ${service} non è cifrato o è danneggiato: Postino non lo usa. Se è rimasto lì per errore, scegli «Rigenera la chiave» per sostituirlo con le Impostazioni di questo dispositivo.';

	/// it: 'Non è stato possibile scollegare lo spazio. Riprova.'
	String get syncDisconnectFailed => 'Non è stato possibile scollegare lo spazio. Riprova.';

	/// it: 'Spazio di sincronizzazione da ricollegare'
	String get syncReconnectTitle => 'Spazio di sincronizzazione da ricollegare';

	/// it: 'Postino non ha accesso al suo file su $service. Ricollega lo spazio: fino ad allora le modifiche restano qui. La tua posta continua a funzionare.'
	String syncReconnectBody({required Object service}) => 'Postino non ha accesso al suo file su ${service}. Ricollega lo spazio: fino ad allora le modifiche restano qui. La tua posta continua a funzionare.';

	/// it: 'Ricollega'
	String get syncReconnect => 'Ricollega';

	/// it: 'Cambiare spazio di sincronizzazione?'
	String get syncChangeTitle => 'Cambiare spazio di sincronizzazione?';

	/// it: 'Questo dispositivo passa da $from a $to. Le sue Impostazioni si uniscono a quelle che trova nel nuovo spazio.'
	String syncChangeMessage({required Object from, required Object to}) => 'Questo dispositivo passa da ${from} a ${to}. Le sue Impostazioni si uniscono a quelle che trova nel nuovo spazio.';

	/// it: 'Gli altri dispositivi restano sullo spazio di prima finché non li sposti anche loro. Il file nello spazio di prima resta lì, cifrato.'
	String get syncChangeNote => 'Gli altri dispositivi restano sullo spazio di prima finché non li sposti anche loro. Il file nello spazio di prima resta lì, cifrato.';

	/// it: 'Cambia spazio'
	String get syncChangeConfirm => 'Cambia spazio';

	/// it: 'Impostazioni sincronizzate alle $time'
	String syncDoneAt({required Object time}) => 'Impostazioni sincronizzate alle ${time}';

	/// it: 'Impostazioni sincronizzate il $date'
	String syncDoneOn({required Object date}) => 'Impostazioni sincronizzate il ${date}';

	/// it: 'Impostazioni non sincronizzate'
	String get syncCycleFailed => 'Impostazioni non sincronizzate';

	/// it: 'Motivo: $reason'
	String syncCycleReason({required Object reason}) => 'Motivo: ${reason}';

	/// it: 'Abbina un altro dispositivo'
	String get syncPairOther => 'Abbina un altro dispositivo';

	/// it: 'Mostra il codice da inserire sul nuovo dispositivo'
	String get syncPairOtherSubtitle => 'Mostra il codice da inserire sul nuovo dispositivo';

	/// it: 'Sul nuovo dispositivo apri «Sincronizza su…» e collega questo stesso spazio, con lo stesso account, poi inquadra questo QR, oppure digita o incolla il codice. Chi ha il codice può leggere le Impostazioni sincronizzate: non condividerlo.'
	String get syncPairShowBody => 'Sul nuovo dispositivo apri «Sincronizza su…» e collega questo stesso spazio, con lo stesso account, poi inquadra questo QR, oppure digita o incolla il codice. Chi ha il codice può leggere le Impostazioni sincronizzate: non condividerlo.';

	/// it: 'QR del codice di abbinamento'
	String get syncPairQrLabel => 'QR del codice di abbinamento';

	/// it: 'Codice di abbinamento'
	String get syncPairCodeLabel => 'Codice di abbinamento';

	/// it: 'Si chiude tra $time'
	String syncPairClosesIn({required Object time}) => 'Si chiude tra ${time}';

	/// it: 'Il codice si chiude tra $seconds secondi'
	String syncPairClosesInSeconds({required Object seconds}) => 'Il codice si chiude tra ${seconds} secondi';

	/// it: 'Il codice è nascosto mentre lo schermo viene registrato o duplicato.'
	String get syncPairCaptured => 'Il codice è nascosto mentre lo schermo viene registrato o duplicato.';

	/// it: 'Chiudi'
	String get syncPairClose => 'Chiudi';

	/// it: 'Non c'è ancora nulla da abbinare: le Impostazioni di questo dispositivo non sono ancora state sincronizzate.'
	String get syncPairNoKey => 'Non c\'è ancora nulla da abbinare: le Impostazioni di questo dispositivo non sono ancora state sincronizzate.';

	/// it: 'Inserisci il codice'
	String get syncPairEnter => 'Inserisci il codice';

	/// it: 'Abbina questo dispositivo'
	String get syncPairEnterTitle => 'Abbina questo dispositivo';

	/// it: 'Su un dispositivo già abbinato apri «Sincronizza su…» › «Abbina un altro dispositivo», poi digita o incolla qui il codice. I due dispositivi devono sincronizzare sullo stesso spazio.'
	String get syncPairEnterBody => 'Su un dispositivo già abbinato apri «Sincronizza su…» › «Abbina un altro dispositivo», poi digita o incolla qui il codice. I due dispositivi devono sincronizzare sullo stesso spazio.';

	/// it: 'Codice di abbinamento'
	String get syncPairEnterField => 'Codice di abbinamento';

	/// it: 'Inizia con P1. Spazi e trattini non contano.'
	String get syncPairEnterHelper => 'Inizia con P1. Spazi e trattini non contano.';

	/// it: 'Abbina'
	String get syncPairEnterConfirm => 'Abbina';

	/// it: 'Annulla'
	String get syncPairEnterCancel => 'Annulla';

	/// it: 'Inquadra il QR'
	String get syncPairScan => 'Inquadra il QR';

	/// it: 'Inquadra il QR che mostra il dispositivo già abbinato in «Sincronizza su…» › «Abbina un altro dispositivo».'
	String get syncPairScanBody => 'Inquadra il QR che mostra il dispositivo già abbinato in «Sincronizza su…» › «Abbina un altro dispositivo».';

	/// it: 'Inquadratura della fotocamera'
	String get syncPairScanPreview => 'Inquadratura della fotocamera';

	/// it: 'Questo QR non è un codice di abbinamento valido. Inquadra quello di «Abbina un altro dispositivo», su un dispositivo che sincronizza sullo stesso spazio in «Sincronizza su…».'
	String get syncPairScanInvalid => 'Questo QR non è un codice di abbinamento valido. Inquadra quello di «Abbina un altro dispositivo», su un dispositivo che sincronizza sullo stesso spazio in «Sincronizza su…».';

	/// it: 'Postino non ha il permesso di usare la fotocamera. Consentilo nelle impostazioni di sistema, oppure digita il codice.'
	String get syncPairCameraDenied => 'Postino non ha il permesso di usare la fotocamera. Consentilo nelle impostazioni di sistema, oppure digita il codice.';

	/// it: 'La fotocamera non è disponibile. Digita il codice.'
	String get syncPairCameraUnavailable => 'La fotocamera non è disponibile. Digita il codice.';

	/// it: 'Digita il codice'
	String get syncPairType => 'Digita il codice';

	/// it: 'Verifica del codice in corso…'
	String get syncPairBusy => 'Verifica del codice in corso…';

	/// it: 'Codice non valido. Controlla di averlo copiato per intero, e che i due dispositivi sincronizzino sullo stesso spazio in «Sincronizza su…».'
	String get syncPairInvalid => 'Codice non valido. Controlla di averlo copiato per intero, e che i due dispositivi sincronizzino sullo stesso spazio in «Sincronizza su…».';

	/// it: 'Nello spazio non ci sono ancora Impostazioni cifrate da abbinare: questo dispositivo crea la sua chiave alla prima sincronizzazione.'
	String get syncPairNothing => 'Nello spazio non ci sono ancora Impostazioni cifrate da abbinare: questo dispositivo crea la sua chiave alla prima sincronizzazione.';

	/// it: 'Abbinamento non riuscito. Motivo: $reason'
	String syncPairFailed({required Object reason}) => 'Abbinamento non riuscito. Motivo: ${reason}';

	/// it: 'Questo dispositivo non è abbinato'
	String get syncPairNeededTitle => 'Questo dispositivo non è abbinato';

	/// it: 'Le Impostazioni nello spazio sono cifrate. Abbinalo con il codice di un dispositivo che sincronizza su questo spazio: fino ad allora le modifiche restano qui.'
	String get syncPairNeededBody => 'Le Impostazioni nello spazio sono cifrate. Abbinalo con il codice di un dispositivo che sincronizza su questo spazio: fino ad allora le modifiche restano qui.';

	/// it: 'Chiave di sincronizzazione non più valida'
	String get syncKeyInvalidTitle => 'Chiave di sincronizzazione non più valida';

	/// it: 'Le Impostazioni nello spazio sono cifrate con un'altra chiave. Abbina di nuovo questo dispositivo: le modifiche fatte qui restano e si caricano dopo.'
	String get syncKeyInvalidBody => 'Le Impostazioni nello spazio sono cifrate con un\'altra chiave. Abbina di nuovo questo dispositivo: le modifiche fatte qui restano e si caricano dopo.';

	/// it: 'Rigenera la chiave'
	String get syncRegenerate => 'Rigenera la chiave';

	/// it: 'Gli altri dispositivi andranno abbinati di nuovo'
	String get syncRegenerateSubtitle => 'Gli altri dispositivi andranno abbinati di nuovo';

	/// it: 'Rigenerare la chiave di sincronizzazione?'
	String get syncRegenerateTitle => 'Rigenerare la chiave di sincronizzazione?';

	/// it: 'Postino crea una chiave nuova e cifra con quella le Impostazioni nello spazio. Gli altri dispositivi dovranno essere abbinati di nuovo.'
	String get syncRegenerateMessage => 'Postino crea una chiave nuova e cifra con quella le Impostazioni nello spazio. Gli altri dispositivi dovranno essere abbinati di nuovo.';

	/// it: 'Se le Impostazioni nello spazio si leggono, prima vengono unite a quelle di questo dispositivo. Se non si leggono (chiave persa o file danneggiato), vengono sostituite da quelle di questo dispositivo: quello che c'era nello spazio e non è qui va perso.'
	String get syncRegenerateNote => 'Se le Impostazioni nello spazio si leggono, prima vengono unite a quelle di questo dispositivo. Se non si leggono (chiave persa o file danneggiato), vengono sostituite da quelle di questo dispositivo: quello che c\'era nello spazio e non è qui va perso.';

	/// it: 'Rigenera'
	String get syncRegenerateConfirm => 'Rigenera';

	/// it: 'Annulla'
	String get syncRegenerateCancel => 'Annulla';

	/// it: 'Esporta e importa'
	String get fileSection => 'Esporta e importa';

	/// it: 'Esporta Impostazioni…'
	String get fileExport => 'Esporta Impostazioni…';

	/// it: 'Salva le Impostazioni di Postino in un file'
	String get fileExportSubtitle => 'Salva le Impostazioni di Postino in un file';

	/// it: 'Importa Impostazioni…'
	String get fileImport => 'Importa Impostazioni…';

	/// it: 'Unisce un file esportato alle Impostazioni di questo dispositivo'
	String get fileImportSubtitle => 'Unisce un file esportato alle Impostazioni di questo dispositivo';

	/// it: 'Il file non è cifrato: contiene gli indirizzi degli Account e le Etichette automatiche, mai password o accessi. Dopo l'importazione gli Account nuovi vanno ricollegati.'
	String get fileBody => 'Il file non è cifrato: contiene gli indirizzi degli Account e le Etichette automatiche, mai password o accessi. Dopo l\'importazione gli Account nuovi vanno ricollegati.';

	/// it: 'Impostazioni esportate'
	String get fileExported => 'Impostazioni esportate';

	/// it: 'Esportazione non riuscita. Riprova.'
	String get fileExportFailed => 'Esportazione non riuscita. Riprova.';

	/// it: '(zero) {Nessuna voce da importare: le Impostazioni qui sono già aggiornate} (one) {Importata $n voce} (other) {Importate $n voci}'
	String fileImported({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		zero: 'Nessuna voce da importare: le Impostazioni qui sono già aggiornate',
		one: 'Importata ${n} voce',
		other: 'Importate ${n} voci',
	);

	/// it: 'Importazione non riuscita'
	String get fileImportFailed => 'Importazione non riuscita';

	/// it: 'Il file non è leggibile o non contiene Impostazioni di Postino. Le Impostazioni di questo dispositivo non sono cambiate.'
	String get fileImportFailedBody => 'Il file non è leggibile o non contiene Impostazioni di Postino. Le Impostazioni di questo dispositivo non sono cambiate.';

	/// it: 'Elimina il messaggio dopo la copia del codice'
	String get deletesCopiedCode => 'Elimina il messaggio dopo la copia del codice';

	/// it: 'Quando copi un codice di accesso, il suo messaggio va nel Cestino. Spento, il messaggio resta.'
	String get deletesCopiedCodeBody => 'Quando copi un codice di accesso, il suo messaggio va nel Cestino. Spento, il messaggio resta.';
}

// Path: bucket
class Translations$bucket$it {
	Translations$bucket$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Object storage S3'
	String get title => 'Object storage S3';

	/// it: 'Serve un bucket privato, con chiavi che aprono solo quello. Con Cloudflare R2 crea un token «Object Read & Write» limitato al bucket.'
	String get body => 'Serve un bucket privato, con chiavi che aprono solo quello. Con Cloudflare R2 crea un token «Object Read & Write» limitato al bucket.';

	/// it: 'Endpoint'
	String get endpoint => 'Endpoint';

	/// it: 'Per esempio https://<account>.r2.cloudflarestorage.com'
	String get endpointHelper => 'Per esempio https://<account>.r2.cloudflarestorage.com';

	/// it: 'Bucket'
	String get name => 'Bucket';

	/// it: 'Access Key ID'
	String get accessKeyId => 'Access Key ID';

	/// it: 'Secret Access Key'
	String get secretAccessKey => 'Secret Access Key';

	/// it: 'Mostra la chiave'
	String get showSecret => 'Mostra la chiave';

	/// it: 'Nascondi la chiave'
	String get hideSecret => 'Nascondi la chiave';

	/// it: 'Avanzate'
	String get advanced => 'Avanzate';

	/// it: 'Regione'
	String get region => 'Regione';

	/// it: 'Con Cloudflare R2 lascia auto.'
	String get regionHelper => 'Con Cloudflare R2 lascia auto.';

	/// it: 'Prova e collega'
	String get connect => 'Prova e collega';

	/// it: 'Prova del bucket in corso…'
	String get connecting => 'Prova del bucket in corso…';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Scrivi l'indirizzo del servizio, senza altro dopo il nome del bucket.'
	String get invalidEndpoint => 'Scrivi l\'indirizzo del servizio, senza altro dopo il nome del bucket.';

	/// it: 'Serve un indirizzo https://: Postino non usa connessioni in chiaro.'
	String get insecureEndpoint => 'Serve un indirizzo https://: Postino non usa connessioni in chiaro.';

	/// it: 'L'indirizzo finisce con un bucket diverso da quello scritto sotto.'
	String get otherBucket => 'L\'indirizzo finisce con un bucket diverso da quello scritto sotto.';

	/// it: 'Scrivi il nome del bucket: da 3 a 63 lettere, cifre, punti e trattini.'
	String get invalidName => 'Scrivi il nome del bucket: da 3 a 63 lettere, cifre, punti e trattini.';

	/// it: 'Scrivi la regione, per esempio auto o eu-west-1.'
	String get invalidRegion => 'Scrivi la regione, per esempio auto o eu-west-1.';

	/// it: 'Incolla la chiave per intero, senza spazi.'
	String get invalidKey => 'Incolla la chiave per intero, senza spazi.';

	/// it: 'Il servizio non accetta queste chiavi. Controlla Access Key ID e Secret Access Key.'
	String get wrongKeys => 'Il servizio non accetta queste chiavi. Controlla Access Key ID e Secret Access Key.';

	/// it: 'Questo bucket non esiste. Controlla il nome e l'endpoint.'
	String get missing => 'Questo bucket non esiste. Controlla il nome e l\'endpoint.';

	/// it: 'Queste chiavi non possono leggere e scrivere nel bucket. Con Cloudflare R2 serve un token «Object Read & Write» che comprenda questo bucket.'
	String get denied => 'Queste chiavi non possono leggere e scrivere nel bucket. Con Cloudflare R2 serve un token «Object Read & Write» che comprenda questo bucket.';

	/// it: 'La regione non è quella del bucket. Correggila in «Avanzate».'
	String get wrongRegion => 'La regione non è quella del bucket. Correggila in «Avanzate».';

	/// it: 'L'ora di questo dispositivo è sbagliata, quindi il servizio rifiuta le richieste. Correggila nelle impostazioni di sistema, poi riprova.'
	String get clock => 'L\'ora di questo dispositivo è sbagliata, quindi il servizio rifiuta le richieste. Correggila nelle impostazioni di sistema, poi riprova.';

	/// it: 'Questo servizio non impedisce a due dispositivi di sovrascriversi a vicenda: Postino non può usarlo.'
	String get unconditional => 'Questo servizio non impedisce a due dispositivi di sovrascriversi a vicenda: Postino non può usarlo.';

	/// it: 'L'endpoint non risponde. Controlla l'indirizzo e la rete, poi riprova.'
	String get unreachable => 'L\'endpoint non risponde. Controlla l\'indirizzo e la rete, poi riprova.';

	/// it: 'La prova del bucket non è riuscita. Controlla che l'endpoint sia quello dell'API S3, poi riprova.'
	String get failed => 'La prova del bucket non è riuscita. Controlla che l\'endpoint sia quello dell\'API S3, poi riprova.';
}

// Path: segnalazione
class Translations$segnalazione$it {
	Translations$segnalazione$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Segnala un problema'
	String get action => 'Segnala un problema';

	/// it: 'Problema in Postino'
	String get subject => 'Problema in Postino';

	/// it: 'Descrivi qui cosa è andato storto. Sotto trovi il log degli errori di Postino: senza password né token, rileggilo prima di inviare.'
	String get intro => 'Descrivi qui cosa è andato storto. Sotto trovi il log degli errori di Postino: senza password né token, rileggilo prima di inviare.';

	/// it: 'Postino si è chiuso in modo imprevisto'
	String get crashTitle => 'Postino si è chiuso in modo imprevisto';

	/// it: 'Vuoi segnalare il problema? Si apre una bozza con il log degli errori: la rileggi e decidi tu se inviarla.'
	String get crashBody => 'Vuoi segnalare il problema? Si apre una bozza con il log degli errori: la rileggi e decidi tu se inviarla.';

	/// it: 'Segnala'
	String get crashConfirm => 'Segnala';

	/// it: 'Non ora'
	String get crashDismiss => 'Non ora';
}

// Path: tray
class Translations$tray$it {
	Translations$tray$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Apri Postino'
	String get open => 'Apri Postino';

	/// it: 'Esci'
	String get quit => 'Esci';
}

// Path: selettoreEtichette
class Translations$selettoreEtichette$it {
	Translations$selettoreEtichette$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Etichette'
	String get button => 'Etichette';

	/// it: 'Etichette…'
	String get menuItem => 'Etichette…';

	/// it: 'Chiudi le Etichette'
	String get close => 'Chiudi le Etichette';

	/// it: 'Cerca o crea un'Etichetta'
	String get search => 'Cerca o crea un\'Etichetta';

	/// it: 'Usa «/» per annidarla, es. Progetti/Postino.'
	String get nestHelp => 'Usa «/» per annidarla, es. Progetti/Postino.';

	/// it: 'Crea «$name»'
	String create({required Object name}) => 'Crea «${name}»';

	/// it: '(zero) {Etichette, nessuna selezionata} (one) {Etichette, $n selezionata} (other) {Etichette, $n selezionate}'
	String selected({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		zero: 'Etichette, nessuna selezionata',
		one: 'Etichette, ${n} selezionata',
		other: 'Etichette, ${n} selezionate',
	);

	/// it: 'Nessuna Etichetta'
	String get empty => 'Nessuna Etichetta';

	/// it: 'Etichetta «$name» tolta'
	String removed({required Object name}) => 'Etichetta «${name}» tolta';

	/// it: 'Annulla'
	String get undo => 'Annulla';

	/// it: 'Togli Etichetta $name'
	String remove({required Object name}) => 'Togli Etichetta ${name}';

	/// it: 'Scrivi un nome per l'Etichetta.'
	String get errorEmpty => 'Scrivi un nome per l\'Etichetta.';

	/// it: 'Ogni livello ha bisogno di un nome: niente «/» all'inizio, alla fine o doppie.'
	String get errorEmptyLevel => 'Ogni livello ha bisogno di un nome: niente «/» all\'inizio, alla fine o doppie.';

	/// it: 'Esiste già un'Etichetta con questo nome.'
	String get errorDuplicate => 'Esiste già un\'Etichetta con questo nome.';
}

// Path: notificheEtichette
class Translations$notificheEtichette$it {
	Translations$notificheEtichette$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Notifiche'
	String get title => 'Notifiche';

	/// it: 'Impostazioni · $account'
	String page({required Object account}) => 'Impostazioni · ${account}';

	/// it: 'Scegli per quali Etichette ricevere una notifica quando arriva posta nuova su questo dispositivo.'
	String get intro => 'Scegli per quali Etichette ricevere una notifica quando arriva posta nuova su questo dispositivo.';

	/// it: 'Etichette'
	String get labels => 'Etichette';

	/// it: 'Spam'
	String get spam => 'Spam';

	/// it: '$label, $account'
	String semantics({required Object label, required Object account}) => '${label}, ${account}';
}

// Path: etichetteAutomatiche
class Translations$etichetteAutomatiche$it {
	Translations$etichetteAutomatiche$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Etichette automatiche'
	String get title => 'Etichette automatiche';

	/// it: 'Impostazioni · $account'
	String page({required Object account}) => 'Impostazioni · ${account}';

	/// it: 'Un modello che gira sul tuo dispositivo assegna le Etichette alle email in arrivo. Vale solo per le email nuove arrivate dopo l'attivazione. Ogni email riceve al massimo un'Etichetta, e quelle che ne hanno già una vengono saltate. L'Etichetta viene scritta su Gmail.'
	String get intro => 'Un modello che gira sul tuo dispositivo assegna le Etichette alle email in arrivo.\nVale solo per le email nuove arrivate dopo l\'attivazione.\nOgni email riceve al massimo un\'Etichetta, e quelle che ne hanno già una vengono saltate.\nL\'Etichetta viene scritta su Gmail.';

	/// it: 'Etichette'
	String get labels => 'Etichette';

	/// it: 'Nessuna Etichetta: creane una per iniziare.'
	String get empty => 'Nessuna Etichetta: creane una per iniziare.';

	/// it: 'Automatica'
	String get automatic => 'Automatica';

	/// it: 'Descrizione (facoltativa)'
	String get description => 'Descrizione (facoltativa)';

	/// it: 'Descrivi che email ci vanno, es. fatture e ricevute dei fornitori'
	String get descriptionHelp => 'Descrivi che email ci vanno, es. fatture e ricevute dei fornitori';

	/// it: 'Descrizione salvata'
	String get descriptionSaved => 'Descrizione salvata';

	/// it: 'Crea Etichetta'
	String get create => 'Crea Etichetta';

	/// it: 'Crea Etichetta'
	String get createTitle => 'Crea Etichetta';

	/// it: 'Nome dell'Etichetta'
	String get createName => 'Nome dell\'Etichetta';

	/// it: 'Usa «/» per annidarla, es. Progetti/Postino.'
	String get createHelp => 'Usa «/» per annidarla, es. Progetti/Postino.';

	/// it: 'Crea'
	String get createAction => 'Crea';

	/// it: 'Annulla'
	String get createCancel => 'Annulla';

	/// it: 'Non è stato possibile creare l'Etichetta. Controlla la connessione e riprova.'
	String get createFailed => 'Non è stato possibile creare l\'Etichetta. Controlla la connessione e riprova.';

	/// it: 'Scrivi un nome per l'Etichetta.'
	String get errorEmpty => 'Scrivi un nome per l\'Etichetta.';

	/// it: 'Ogni livello ha bisogno di un nome: niente «/» all'inizio, alla fine o doppie.'
	String get errorEmptyLevel => 'Ogni livello ha bisogno di un nome: niente «/» all\'inizio, alla fine o doppie.';

	/// it: 'Esiste già un'Etichetta con questo nome.'
	String get errorDuplicate => 'Esiste già un\'Etichetta con questo nome.';

	late final Translations$etichetteAutomatiche$model$it model = Translations$etichetteAutomatiche$model$it.internal(_root);
}

// Path: notifiche
class Translations$notifiche$it {
	Translations$notifiche$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Posta nuova'
	String get channel => 'Posta nuova';

	/// it: 'Apri'
	String get open => 'Apri';

	/// it: 'Notifiche della posta nuova'
	String get permissionTitle => 'Notifiche della posta nuova';

	/// it: 'Postino ti avvisa quando arriva un messaggio, con mittente, oggetto e anteprima. Il sistema ti chiederà il permesso.'
	String get permissionBody => 'Postino ti avvisa quando arriva un messaggio, con mittente, oggetto e anteprima. Il sistema ti chiederà il permesso.';

	/// it: 'Continua'
	String get permissionAllow => 'Continua';

	/// it: 'Non ora'
	String get permissionLater => 'Non ora';

	/// it: '(one) {$n nuovo messaggio} (other) {$n nuovi messaggi}'
	String newMessages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} nuovo messaggio',
		other: '${n} nuovi messaggi',
	);

	/// it: 'Postino in ascolto'
	String get listeningChannel => 'Postino in ascolto';

	/// it: 'Postino in ascolto'
	String get listeningTitle => 'Postino in ascolto';

	/// it: 'La posta nuova arriva in tempo reale. Tocca per aprire la Posta unificata.'
	String get listeningText => 'La posta nuova arriva in tempo reale. Tocca per aprire la Posta unificata.';
}

// Path: cerca
class Translations$cerca$it {
	Translations$cerca$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Cerca'
	String get open => 'Cerca';

	/// it: 'Cerca'
	String get title => 'Cerca';

	/// it: 'Cerca nella posta'
	String get field => 'Cerca nella posta';

	/// it: 'Cerca nel Cestino'
	String get fieldTrash => 'Cerca nel Cestino';

	/// it: 'Tutti gli Account'
	String get scopeAll => 'Tutti gli Account';

	/// it: 'Cerca nella posta'
	String get idleTitle => 'Cerca nella posta';

	/// it: 'Scrivi una parola, o usa da:, a: e oggetto: per mittente, destinatari e oggetto. Le virgolette cercano una frase. Restringi con è:nonletto, è:stella, ha:allegato, dopo:2026-01-31, prima:2026-02-28 e account:nome.'
	String get idleBody => 'Scrivi una parola, o usa da:, a: e oggetto: per mittente, destinatari e oggetto. Le virgolette cercano una frase. Restringi con è:nonletto, è:stella, ha:allegato, dopo:2026-01-31, prima:2026-02-28 e account:nome.';

	/// it: 'Nessun risultato'
	String get emptyTitle => 'Nessun risultato';

	/// it: 'Prova con altre parole o con l'inizio di una parola.'
	String get emptyBody => 'Prova con altre parole o con l\'inizio di una parola.';

	/// it: '(one) {$n risultato} (other) {$n risultati}'
	String results({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} risultato',
		other: '${n} risultati',
	);

	late final Translations$cerca$provider$it provider = Translations$cerca$provider$it.internal(_root);
}

// Path: conflitti
class Translations$conflitti$it {
	Translations$conflitti$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: '(one) {$n conflitto} (other) {$n conflitti}'
	String bannerTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${n} conflitto',
		other: '${n} conflitti',
	);

	/// it: 'Hai cambiato dei messaggi offline e nel frattempo sono cambiati anche altrove.'
	String get bannerMessage => 'Hai cambiato dei messaggi offline e nel frattempo sono cambiati anche altrove.';

	/// it: 'Vedi'
	String get open => 'Vedi';

	/// it: 'Conflitti'
	String get title => 'Conflitti';

	/// it: 'Nessun conflitto'
	String get emptyTitle => 'Nessun conflitto';

	/// it: 'Quando un messaggio cambia in due posti, lo trovi qui.'
	String get emptyBody => 'Quando un messaggio cambia in due posti, lo trovi qui.';

	/// it: 'La tua'
	String get keepMine => 'La tua';

	/// it: 'Del Provider'
	String get keepProvider => 'Del Provider';

	/// it: 'La tua: $value'
	String mine({required Object value}) => 'La tua: ${value}';

	/// it: 'Provider: $value'
	String provider({required Object value}) => 'Provider: ${value}';

	/// it: 'In conflitto'
	String get sign => 'In conflitto';

	/// it: 'In conflitto: $sender, $time'
	String signFor({required Object sender, required Object time}) => 'In conflitto: ${sender}, ${time}';

	/// it: 'Questo messaggio è cambiato anche altrove. Qui vedi la tua versione.'
	String get signMessage => 'Questo messaggio è cambiato anche altrove. Qui vedi la tua versione.';

	/// it: 'account $name'
	String account({required Object name}) => 'account ${name}';

	/// it: '(senza oggetto)'
	String get noSubject => '(senza oggetto)';

	/// it: 'Bozza'
	String get draft => 'Bozza';

	/// it: 'La tua versione: oggetto $subject, testo $body'
	String draftMine({required Object subject, required Object body}) => 'La tua versione: oggetto ${subject}, testo ${body}';

	/// it: 'Versione del Provider: oggetto $subject, testo $body'
	String draftProvider({required Object subject, required Object body}) => 'Versione del Provider: oggetto ${subject}, testo ${body}';

	late final Translations$conflitti$values$it values = Translations$conflitti$values$it.internal(_root);
}

// Path: azioni
class Translations$azioni$it {
	Translations$azioni$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Archivia'
	String get archive => 'Archivia';

	/// it: 'Elimina'
	String get delete => 'Elimina';

	/// it: 'Ripristina'
	String get restore => 'Ripristina';

	/// it: 'Aggiungi Stella'
	String get star => 'Aggiungi Stella';

	/// it: 'Togli Stella'
	String get unstar => 'Togli Stella';

	/// it: 'Segna come letto'
	String get markRead => 'Segna come letto';

	/// it: 'Segna come non letto'
	String get markUnread => 'Segna come non letto';

	/// it: 'Conversazione archiviata'
	String get archived => 'Conversazione archiviata';

	/// it: 'Conversazione spostata nel Cestino'
	String get deleted => 'Conversazione spostata nel Cestino';

	/// it: 'Conversazione ripristinata'
	String get restored => 'Conversazione ripristinata';

	/// it: 'Etichetta «$name» applicata'
	String labelApplied({required Object name}) => 'Etichetta «${name}» applicata';

	/// it: 'Annulla'
	String get undo => 'Annulla';

	/// it: 'Altre azioni'
	String get more => 'Altre azioni';

	/// it: 'Applica Etichetta'
	String get applyLabel => 'Applica Etichetta';

	/// it: 'Maiusc'
	String get shiftKey => 'Maiusc';

	/// it: 'Posticipa'
	String get snooze => 'Posticipa';

	/// it: 'Cambia momento'
	String get snoozeChange => 'Cambia momento';

	/// it: 'Posticipa a domani'
	String get snoozeTomorrow => 'Posticipa a domani';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Chiudi'
	String get dismiss => 'Chiudi';

	/// it: 'Elimina definitivamente'
	String get deletePermanently => 'Elimina definitivamente';

	/// it: 'Conversazione eliminata definitivamente'
	String get deletedPermanently => 'Conversazione eliminata definitivamente';

	/// it: 'Eliminare definitivamente questa Conversazione?'
	String get deletePermanentlyTitle => 'Eliminare definitivamente questa Conversazione?';

	/// it: 'I suoi messaggi nel Cestino spariscono anche dal Provider. Non si può annullare.'
	String get deletePermanentlyBody => 'I suoi messaggi nel Cestino spariscono anche dal Provider. Non si può annullare.';
}

// Path: svuotaCestino
class Translations$svuotaCestino$it {
	Translations$svuotaCestino$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Svuota Cestino'
	String get action => 'Svuota Cestino';

	/// it: 'Svuotare il Cestino di $account?'
	String title({required Object account}) => 'Svuotare il Cestino di ${account}?';

	/// it: 'Tutti i messaggi nel Cestino vengono eliminati per sempre, anche quelli più vecchi che Postino non mostra. Non si può annullare.'
	String get body => 'Tutti i messaggi nel Cestino vengono eliminati per sempre, anche quelli più vecchi che Postino non mostra. Non si può annullare.';

	/// it: 'Svuota'
	String get confirm => 'Svuota';

	/// it: 'Svuotamento del Cestino in corso…'
	String get running => 'Svuotamento del Cestino in corso…';

	/// it: 'Cestino svuotato'
	String get done => 'Cestino svuotato';

	/// it: 'Il Cestino non è del tutto vuoto. Riprova.'
	String get interrupted => 'Il Cestino non è del tutto vuoto. Riprova.';

	/// it: 'Serve la connessione per svuotare il Cestino.'
	String get offline => 'Serve la connessione per svuotare il Cestino.';
}

// Path: scorrimento
class Translations$scorrimento$it {
	Translations$scorrimento$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Azioni per scorrimento'
	String get title => 'Azioni per scorrimento';

	/// it: 'Scorrendo una riga della lista, o una scheda dello smistamento, si esegue un'Azione. La scelta vale per tutti gli Account.'
	String get intro => 'Scorrendo una riga della lista, o una scheda dello smistamento, si esegue un\'Azione. La scelta vale per tutti gli Account.';

	/// it: 'Scorrimento a sinistra'
	String get left => 'Scorrimento a sinistra';

	/// it: 'Scorrimento a destra'
	String get right => 'Scorrimento a destra';

	/// it: 'Scorrimento in alto (solo nello smistamento)'
	String get up => 'Scorrimento in alto (solo nello smistamento)';

	/// it: 'Scorrimento in basso (solo nello smistamento)'
	String get down => 'Scorrimento in basso (solo nello smistamento)';

	/// it: 'Segna come letto/non letto'
	String get markRead => 'Segna come letto/non letto';

	/// it: 'Stella'
	String get star => 'Stella';
}

// Path: passwordForm
class Translations$passwordForm$it {
	Translations$passwordForm$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Collega iCloud'
	String get icloudTitle => 'Collega iCloud';

	/// it: 'Collega un Account IMAP'
	String get imapTitle => 'Collega un Account IMAP';

	/// it: 'Ricollega l'Account'
	String get reconnectTitle => 'Ricollega l\'Account';

	/// it: 'Indirizzo email'
	String get address => 'Indirizzo email';

	/// it: 'Password'
	String get password => 'Password';

	/// it: 'Password per app'
	String get appPassword => 'Password per app';

	/// it: 'iCloud chiede una password per app, non la password del tuo Apple Account.'
	String get icloudHelp => 'iCloud chiede una password per app, non la password del tuo Apple Account.';

	/// it: 'Come creare una password per app'
	String get appleLink => 'Come creare una password per app';

	/// it: 'Impostazione manuale dei server'
	String get manual => 'Impostazione manuale dei server';

	/// it: 'Server IMAP (posta in arrivo)'
	String get imapServer => 'Server IMAP (posta in arrivo)';

	/// it: 'Server SMTP (posta in uscita)'
	String get smtpServer => 'Server SMTP (posta in uscita)';

	/// it: 'Host'
	String get host => 'Host';

	/// it: 'Porta'
	String get port => 'Porta';

	/// it: 'SSL/TLS'
	String get ssl => 'SSL/TLS';

	/// it: 'STARTTLS'
	String get starttls => 'STARTTLS';

	/// it: 'Collega'
	String get connect => 'Collega';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Verifica della connessione in corso'
	String get connecting => 'Verifica della connessione in corso';

	/// it: 'Scrivi un indirizzo email completo.'
	String get invalidAddress => 'Scrivi un indirizzo email completo.';

	/// it: 'Scrivi la password.'
	String get emptyPassword => 'Scrivi la password.';

	/// it: 'Scrivi l'host del server.'
	String get invalidHost => 'Scrivi l\'host del server.';

	/// it: 'Scrivi una porta tra 1 e 65535.'
	String get invalidPort => 'Scrivi una porta tra 1 e 65535.';

	/// it: 'Il server ha rifiutato indirizzo o password.'
	String get authRejected => 'Il server ha rifiutato indirizzo o password.';

	/// it: 'Non ho trovato i server di questo indirizzo: inseriscili qui sotto.'
	String get serverNotFound => 'Non ho trovato i server di questo indirizzo: inseriscili qui sotto.';

	/// it: 'Server non raggiungibile: controlla la connessione, l'host e la porta.'
	String get unreachable => 'Server non raggiungibile: controlla la connessione, l\'host e la porta.';

	/// it: 'Questo Account è già collegato.'
	String get alreadyConnected => 'Questo Account è già collegato.';

	/// it: 'Per un indirizzo Gmail usa «Collega Gmail».'
	String get useGmail => 'Per un indirizzo Gmail usa «Collega Gmail».';

	/// it: 'Per un indirizzo Outlook.com, Hotmail, Live, MSN o di un account di lavoro o scuola Microsoft 365 usa «Collega Outlook».'
	String get useMicrosoft => 'Per un indirizzo Outlook.com, Hotmail, Live, MSN o di un account di lavoro o scuola Microsoft 365 usa «Collega Outlook».';
}

// Path: accounts
class Translations$accounts$it {
	Translations$accounts$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Account'
	String get section => 'Account';

	/// it: 'Aggiungi Account'
	String get add => 'Aggiungi Account';

	/// it: 'Gmail'
	String get gmail => 'Gmail';

	/// it: 'iCloud'
	String get icloud => 'iCloud';

	/// it: 'IMAP'
	String get imap => 'IMAP';

	/// it: 'Microsoft'
	String get microsoft => 'Microsoft';

	/// it: 'Rimuovi l'Account $address'
	String remove({required Object address}) => 'Rimuovi l\'Account ${address}';

	/// it: 'Rimuovere l'Account $name?'
	String removeTitle({required Object name}) => 'Rimuovere l\'Account ${name}?';

	/// it: 'Le email scaricate su questo dispositivo vengono eliminate; sul server restano come sono.'
	String get removeMessage => 'Le email scaricate su questo dispositivo vengono eliminate; sul server restano come sono.';

	/// it: 'Le modifiche non ancora inviate al server vanno perse.'
	String get removeNote => 'Le modifiche non ancora inviate al server vanno perse.';

	/// it: 'Postino resta tra le app autorizzate del tuo account Google: puoi toglierlo dalle impostazioni dell'account Google.'
	String get removeGmailNote => 'Postino resta tra le app autorizzate del tuo account Google: puoi toglierlo dalle impostazioni dell\'account Google.';

	/// it: 'La sincronizzazione resta attiva su Google Drive e conserva su questo dispositivo anche il permesso per questa posta. Per toglierlo, in «Sincronizza su…» scegli di nuovo Google Drive: Postino chiederà solo il permesso di Drive.'
	String get removeSpaceNote => 'La sincronizzazione resta attiva su Google Drive e conserva su questo dispositivo anche il permesso per questa posta. Per toglierlo, in «Sincronizza su…» scegli di nuovo Google Drive: Postino chiederà solo il permesso di Drive.';

	/// it: 'L'Account e il suo accesso vengono rimossi da tutti i dispositivi abbinati.'
	String get removeSyncedNote => 'L\'Account e il suo accesso vengono rimossi da tutti i dispositivi abbinati.';

	/// it: 'Rimuovi'
	String get removeConfirm => 'Rimuovi';

	/// it: 'Annulla'
	String get removeCancel => 'Annulla';
}

// Path: posticipa
class Translations$posticipa$it {
	Translations$posticipa$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Posticipati'
	String get label => 'Posticipati';

	/// it: 'Nessuna Conversazione posticipata'
	String get emptyTitle => 'Nessuna Conversazione posticipata';

	/// it: 'Quando ne posticipi una, aspetta qui fino al suo momento.'
	String get emptyBody => 'Quando ne posticipi una, aspetta qui fino al suo momento.';

	/// it: 'Posticipa fino a…'
	String get title => 'Posticipa fino a…';

	/// it: 'Chiudi senza posticipare'
	String get close => 'Chiudi senza posticipare';

	/// it: 'Stasera'
	String get tonight => 'Stasera';

	/// it: 'Domani sera'
	String get tomorrowNight => 'Domani sera';

	/// it: 'Domani'
	String get tomorrow => 'Domani';

	/// it: 'Lunedì'
	String get monday => 'Lunedì';

	/// it: 'Scegli data…'
	String get pick => 'Scegli data…';

	/// it: 'Scegli data e ora'
	String get pickTitle => 'Scegli data e ora';

	/// it: 'Posticipa'
	String get confirm => 'Posticipa';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Questo momento è già passato: scegline uno futuro.'
	String get past => 'Questo momento è già passato: scegline uno futuro.';

	/// it: 'Non puoi posticipare questo messaggio: non ha un identificativo, quindi Postino non potrebbe riportarlo.'
	String get noMessageId => 'Non puoi posticipare questo messaggio: non ha un identificativo, quindi Postino non potrebbe riportarlo.';

	/// it: 'Puoi posticipare solo una Conversazione che è nella posta in arrivo.'
	String get notInInbox => 'Puoi posticipare solo una Conversazione che è nella posta in arrivo.';

	/// it: 'oggi alle $time'
	String today({required Object time}) => 'oggi alle ${time}';

	/// it: 'domani alle $time'
	String tomorrowAt({required Object time}) => 'domani alle ${time}';

	/// it: '$day alle $time'
	String dayAt({required Object day, required Object time}) => '${day} alle ${time}';

	/// it: 'Posticipata a $when'
	String done({required Object when}) => 'Posticipata a ${when}';

	/// it: 'Torna $when'
	String until({required Object when}) => 'Torna ${when}';

	/// it: 'Posticipata'
	String get returned => 'Posticipata';

	/// it: 'Orari di Posticipa'
	String get settingsTitle => 'Orari di Posticipa';

	/// it: 'Quando torna una Conversazione posticipata. Gli orari valgono per tutti gli Account, anche per il pulsante della notifica. Quelle già posticipate tengono il loro momento.'
	String get settingsIntro => 'Quando torna una Conversazione posticipata. Gli orari valgono per tutti gli Account, anche per il pulsante della notifica. Quelle già posticipate tengono il loro momento.';

	/// it: 'Mattina'
	String get morning => 'Mattina';

	/// it: '$time · Domani e Lunedì'
	String morningUse({required Object time}) => '${time} · Domani e Lunedì';

	/// it: 'Sera'
	String get evening => 'Sera';

	/// it: '$time · Stasera e Domani sera'
	String eveningUse({required Object time}) => '${time} · Stasera e Domani sera';

	/// it: 'Chiudi'
	String get dismiss => 'Chiudi';
}

// Path: regole
class Translations$regole$it {
	Translations$regole$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Regole'
	String get title => 'Regole';

	/// it: '$account · $provider'
	String page({required Object account, required Object provider}) => '${account} · ${provider}';

	/// it: 'Sono filtri di Gmail: funzionano anche a dispositivi spenti e la webmail vede lo stesso.'
	String get intro => 'Sono filtri di Gmail: funzionano anche a dispositivi spenti e la webmail vede lo stesso.';

	/// it: 'Regole di $account'
	String listTitle({required Object account}) => 'Regole di ${account}';

	/// it: 'Nessuna Regola: creane una per iniziare.'
	String get empty => 'Nessuna Regola: creane una per iniziare.';

	/// it: 'Lettura delle Regole'
	String get loading => 'Lettura delle Regole';

	/// it: 'Modificabili solo in $webmail'
	String webTitle({required Object webmail}) => 'Modificabili solo in ${webmail}';

	/// it: 'Modificabile solo in $webmail: si apre nel browser'
	String webHint({required Object webmail}) => 'Modificabile solo in ${webmail}: si apre nel browser';

	/// it: 'Nuova Regola'
	String get create => 'Nuova Regola';

	/// it: 'Modifica Regola'
	String get edit => 'Modifica Regola';

	/// it: 'Sei offline'
	String get offlineTitle => 'Sei offline';

	/// it: 'Vedi l'ultimo elenco. Per modificare le Regole serve la rete; su $webmail continuano a funzionare.'
	String offlineBody({required Object webmail}) => 'Vedi l\'ultimo elenco. Per modificare le Regole serve la rete; su ${webmail} continuano a funzionare.';

	/// it: 'Per leggere e modificare le Regole serve la rete; su $webmail continuano a funzionare.'
	String offlineEmptyBody({required Object webmail}) => 'Per leggere e modificare le Regole serve la rete; su ${webmail} continuano a funzionare.';

	/// it: 'Elenco non aggiornato'
	String get loadFailedTitle => 'Elenco non aggiornato';

	/// it: 'Vedi l'ultimo elenco, in sola lettura. $reason'
	String loadFailedBody({required Object reason}) => 'Vedi l\'ultimo elenco, in sola lettura. ${reason}';

	/// it: 'Riprova'
	String get retry => 'Riprova';

	/// it: 'La Regola di prima può esserci ancora'
	String get oldKeptTitle => 'La Regola di prima può esserci ancora';

	/// it: 'La Regola modificata è attiva, ma Gmail non ha confermato di aver cancellato quella di prima. Se è ancora nell'elenco, aprila ed eliminala.'
	String get oldKeptBody => 'La Regola modificata è attiva, ma Gmail non ha confermato di aver cancellato quella di prima. Se è ancora nell\'elenco, aprila ed eliminala.';

	/// it: 'Posta già arrivata non completata'
	String get mailFailedTitle => 'Posta già arrivata non completata';

	/// it: 'La Regola è salvata e vale per i messaggi nuovi. Le Azioni non sono arrivate a tutta la posta già arrivata.'
	String get mailFailedBody => 'La Regola è salvata e vale per i messaggi nuovi. Le Azioni non sono arrivate a tutta la posta già arrivata.';

	/// it: 'Questa Regola non c'è più.'
	String get gone => 'Questa Regola non c\'è più.';

	/// it: 'Quando arriva un messaggio'
	String get when => 'Quando arriva un messaggio';

	/// it: 'Valgono tutte le condizioni che compili.'
	String get whenBody => 'Valgono tutte le condizioni che compili.';

	/// it: 'Da'
	String get from => 'Da';

	/// it: 'nome@dominio.it o @dominio.it'
	String get fromHelp => 'nome@dominio.it o @dominio.it';

	/// it: 'A'
	String get to => 'A';

	/// it: 'uno dei tuoi indirizzi'
	String get toHelp => 'uno dei tuoi indirizzi';

	/// it: 'Oggetto contiene'
	String get subject => 'Oggetto contiene';

	/// it: 'parole nell'oggetto'
	String get subjectHelp => 'parole nell\'oggetto';

	/// it: 'Ha allegato'
	String get hasAttachment => 'Ha allegato';

	/// it: 'Allora'
	String get then => 'Allora';

	/// it: 'Applica Etichetta'
	String get applyLabel => 'Applica Etichetta';

	/// it: 'Nessuna'
	String get noLabel => 'Nessuna';

	/// it: 'Scegli l'Etichetta'
	String get chooseLabel => 'Scegli l\'Etichetta';

	/// it: 'Crea Etichetta'
	String get createLabel => 'Crea Etichetta';

	/// it: 'eliminata'
	String get unknownLabel => 'eliminata';

	/// it: 'Archivia'
	String get archive => 'Archivia';

	/// it: 'Stella'
	String get star => 'Stella';

	/// it: 'Segna come letto'
	String get markRead => 'Segna come letto';

	/// it: 'Elimina'
	String get delete => 'Elimina';

	/// it: 'I messaggi vanno nel Cestino di $account. Esclude le altre Azioni.'
	String deleteBody({required Object account}) => 'I messaggi vanno nel Cestino di ${account}. Esclude le altre Azioni.';

	/// it: 'Posta già arrivata'
	String get existing => 'Posta già arrivata';

	/// it: 'Applica anche alla posta in arrivo'
	String get existingSwitch => 'Applica anche alla posta in arrivo';

	/// it: 'Una volta sola, quando salvi. Prima vedi quanti messaggi sono.'
	String get existingBody => 'Una volta sola, quando salvi. Prima vedi quanti messaggi sono.';

	/// it: 'Diventa un filtro di Gmail: funziona anche a dispositivi spenti. La prima volta Google chiede il permesso di modificare i filtri.'
	String get note => 'Diventa un filtro di Gmail: funziona anche a dispositivi spenti. La prima volta Google chiede il permesso di modificare i filtri.';

	/// it: 'Annulla'
	String get cancel => 'Annulla';

	/// it: 'Salva Regola'
	String get save => 'Salva Regola';

	/// it: 'Salvataggio della Regola'
	String get saving => 'Salvataggio della Regola';

	/// it: 'Eliminazione della Regola'
	String get deleting => 'Eliminazione della Regola';

	/// it: 'Conteggio dei messaggi'
	String get counting => 'Conteggio dei messaggi';

	/// it: 'Scrivi un solo indirizzo o dominio.'
	String get errorAddress => 'Scrivi un solo indirizzo o dominio.';

	/// it: 'Scrivi solo parole: niente virgolette, parentesi, OR, AND o un meno davanti a una parola.'
	String get errorSubject => 'Scrivi solo parole: niente virgolette, parentesi, OR, AND o un meno davanti a una parola.';

	/// it: 'Compila almeno una condizione.'
	String get errorNoCondition => 'Compila almeno una condizione.';

	/// it: 'Scegli almeno un'Azione.'
	String get errorNoAction => 'Scegli almeno un\'Azione.';

	/// it: 'C'è già una Regola uguale.'
	String get errorDuplicate => 'C\'è già una Regola uguale.';

	/// it: 'Regola non salvata'
	String get failedTitle => 'Regola non salvata';

	/// it: 'Regola non eliminata'
	String get deleteFailedTitle => 'Regola non eliminata';

	/// it: '$company non ha dato il permesso di modificare le Regole di $webmail. Riprova e consenti l'accesso.'
	String failedDenied({required Object company, required Object webmail}) => '${company} non ha dato il permesso di modificare le Regole di ${webmail}. Riprova e consenti l\'accesso.';

	/// it: 'Il consenso di $company non è stato completato.'
	String failedCancelled({required Object company}) => 'Il consenso di ${company} non è stato completato.';

	/// it: 'Hai scelto un altro account $company: serve $address.'
	String failedWrongAccount({required Object company, required Object address}) => 'Hai scelto un altro account ${company}: serve ${address}.';

	/// it: 'Serve la rete. Controlla la connessione e riprova.'
	String get failedOffline => 'Serve la rete. Controlla la connessione e riprova.';

	/// it: '$webmail non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l'elenco.'
	String failedUnsure({required Object webmail}) => '${webmail} non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l\'elenco.';

	/// it: '$webmail non accetta più l'accesso: ricollega l'Account.'
	String failedAuth({required Object webmail}) => '${webmail} non accetta più l\'accesso: ricollega l\'Account.';

	/// it: '$webmail non ha accettato la richiesta. Motivo: $reason'
	String failedOther({required Object webmail, required Object reason}) => '${webmail} non ha accettato la richiesta. Motivo: ${reason}';

	/// it: 'Scartare le modifiche?'
	String get discardTitle => 'Scartare le modifiche?';

	/// it: 'Le modifiche a questa Regola non sono salvate.'
	String get discardBody => 'Le modifiche a questa Regola non sono salvate.';

	/// it: 'Scarta'
	String get discard => 'Scarta';

	/// it: 'Continua a modificare'
	String get keepEditing => 'Continua a modificare';

	/// it: 'Elimina Regola'
	String get remove => 'Elimina Regola';

	/// it: 'Eliminare questa Regola?'
	String get removeTitle => 'Eliminare questa Regola?';

	/// it: 'I messaggi nuovi non la seguono più. Quelli già arrivati restano come sono.'
	String get removeBody => 'I messaggi nuovi non la seguono più. Quelli già arrivati restano come sono.';

	/// it: 'Elimina'
	String get removeConfirm => 'Elimina';

	/// it: '(one) {Applicare a $n messaggio?} (other) {Applicare a $n messaggi?}'
	String applyTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Applicare a ${n} messaggio?',
		other: 'Applicare a ${n} messaggi?',
	);

	/// it: 'Nella posta in arrivo di $account: $actions. Non c'è «Annulla».'
	String applyBody({required Object account, required Object actions}) => 'Nella posta in arrivo di ${account}: ${actions}. Non c\'è «Annulla».';

	/// it: 'Applica a $n'
	String applyConfirm({required Object n}) => 'Applica a ${n}';

	/// it: 'Solo i nuovi'
	String get applyOnlyNew => 'Solo i nuovi';

	/// it: 'Sono regole di Outlook: funzionano anche a dispositivi spenti e la webmail vede lo stesso.'
	String get introOutlook => 'Sono regole di Outlook: funzionano anche a dispositivi spenti e la webmail vede lo stesso.';

	/// it: 'Serve un permesso di Microsoft'
	String get consentTitle => 'Serve un permesso di Microsoft';

	/// it: 'Outlook chiede un permesso anche per leggere le Regole. «Consenti» apre il browser: Postino usa il permesso solo per le Regole.'
	String get consentBody => 'Outlook chiede un permesso anche per leggere le Regole. «Consenti» apre il browser: Postino usa il permesso solo per le Regole.';

	/// it: 'Consenti'
	String get consentAction => 'Consenti';

	/// it: 'Disattivata'
	String get disabled => 'Disattivata';

	/// it: 'Diventa una regola di Outlook: funziona anche a dispositivi spenti.'
	String get noteOutlook => 'Diventa una regola di Outlook: funziona anche a dispositivi spenti.';

	/// it: 'La mette Postino quando sincronizza. Fino ad allora su Outlook vedi la categoria «Postino: Stella».'
	String get starOutlook => 'La mette Postino quando sincronizza. Fino ad allora su Outlook vedi la categoria «Postino: Stella».';

	/// it: 'Su Outlook l'Etichetta è una cartella e sposta già il messaggio: scegli o l'Etichetta o «Archivia».'
	String get folderOutlook => 'Su Outlook l\'Etichetta è una cartella e sposta già il messaggio: scegli o l\'Etichetta o «Archivia».';

	/// it: 'Una regola precedente interrompe le altre'
	String get stopsTitle => 'Una regola precedente interrompe le altre';

	/// it: 'In Outlook una regola attiva ferma quelle che vengono dopo: questa potrebbe non agire sugli stessi messaggi.'
	String get stopsBody => 'In Outlook una regola attiva ferma quelle che vengono dopo: questa potrebbe non agire sugli stessi messaggi.';

	/// it: 'Qualcuno ha cambiato o eliminato questa Regola in $webmail. Torna all'elenco e riaprila.'
	String failedGone({required Object webmail}) => 'Qualcuno ha cambiato o eliminato questa Regola in ${webmail}. Torna all\'elenco e riaprila.';

	/// it: 'Manca il permesso di Microsoft per le Regole. Torna all'elenco e scegli «Consenti».'
	String get failedScopeOutlook => 'Manca il permesso di Microsoft per le Regole. Torna all\'elenco e scegli «Consenti».';

	/// it: 'La tua organizzazione richiede l'approvazione di un amministratore per le Regole. Chiedi all'amministratore di approvare Postino, poi riprova.'
	String get failedAdmin => 'La tua organizzazione richiede l\'approvazione di un amministratore per le Regole. Chiedi all\'amministratore di approvare Postino, poi riprova.';

	/// it: 'Le esegue il server della tua posta: funzionano anche a dispositivi spenti.'
	String get introSieve => 'Le esegue il server della tua posta: funzionano anche a dispositivi spenti.';

	/// it: 'La esegue il server della tua posta: funziona anche a dispositivi spenti.'
	String get noteSieve => 'La esegue il server della tua posta: funziona anche a dispositivi spenti.';

	/// it: 'In questo Account l'Etichetta è una cartella e sposta già il messaggio: scegli o l'Etichetta o «Archivia».'
	String get folderSieve => 'In questo Account l\'Etichetta è una cartella e sposta già il messaggio: scegli o l\'Etichetta o «Archivia».';

	/// it: 'Vedi l'ultimo elenco. Per modificare le Regole serve la rete.'
	String get offlineBodySieve => 'Vedi l\'ultimo elenco. Per modificare le Regole serve la rete.';

	/// it: 'Per leggere e modificare le Regole serve la rete.'
	String get offlineEmptyBodySieve => 'Per leggere e modificare le Regole serve la rete.';

	/// it: 'Il server della posta non accetta più l'accesso: ricollega l'Account.'
	String get failedAuthSieve => 'Il server della posta non accetta più l\'accesso: ricollega l\'Account.';

	/// it: 'Il server non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l'elenco.'
	String get failedUnsureSieve => 'Il server non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l\'elenco.';

	/// it: 'Qualcuno ha cambiato o eliminato questa Regola sul server. Torna all'elenco e riaprila.'
	String get failedGoneSieve => 'Qualcuno ha cambiato o eliminato questa Regola sul server. Torna all\'elenco e riaprila.';

	/// it: 'Il server non ha accettato la richiesta. Motivo: $reason'
	String failedOtherSieve({required Object reason}) => 'Il server non ha accettato la richiesta. Motivo: ${reason}';

	/// it: 'Il server esegue le Regole di Postino solo dopo la tua conferma. Salva di nuovo la Regola e conferma.'
	String get failedConfirm => 'Il server esegue le Regole di Postino solo dopo la tua conferma. Salva di nuovo la Regola e conferma.';

	/// it: 'Fatte altrove'
	String get elsewhereTitle => 'Fatte altrove';

	/// it: 'Altre regole sul server'
	String get elsewhereRule => 'Altre regole sul server';

	/// it: 'Scritte con un altro programma, per esempio la webmail. Postino non le interpreta, non le modifica e non le elimina.'
	String get elsewhereBody => 'Scritte con un altro programma, per esempio la webmail. Postino non le interpreta, non le modifica e non le elimina.';

	/// it: 'Il server della posta non supporta questa condizione.'
	String get unsupportedCondition => 'Il server della posta non supporta questa condizione.';

	/// it: 'Il server della posta non supporta questa Azione.'
	String get unsupportedAction => 'Il server della posta non supporta questa Azione.';

	/// it: 'Il server della posta non supporta una condizione che hai scelto: toglila.'
	String get errorUnsupportedCondition => 'Il server della posta non supporta una condizione che hai scelto: toglila.';

	/// it: 'Il server della posta non supporta un'Azione che hai scelto: toglila.'
	String get errorUnsupportedAction => 'Il server della posta non supporta un\'Azione che hai scelto: toglila.';

	/// it: 'Cambiare lo script attivo sul server?'
	String get confirmTitle => 'Cambiare lo script attivo sul server?';

	/// it: 'Sul server è già attivo uno script che non è di Postino. Postino vi aggiunge solo il richiamo (include) al proprio script «postino», dove stanno le Regole: il resto del testo non cambia. Le Regole di Postino agiscono prima delle regole che ci sono già.'
	String get confirmBody => 'Sul server è già attivo uno script che non è di Postino. Postino vi aggiunge solo il richiamo (include) al proprio script «postino», dove stanno le Regole: il resto del testo non cambia. Le Regole di Postino agiscono prima delle regole che ci sono già.';

	/// it: 'Aggiungi e salva'
	String get confirmSave => 'Aggiungi e salva';

	/// it: 'Aggiungi il richiamo'
	String get confirmActivate => 'Aggiungi il richiamo';

	/// it: 'Riattivare le Regole di Postino?'
	String get restartTitle => 'Riattivare le Regole di Postino?';

	/// it: 'Sul server non è attivo nessuno script. Con questa Regola ripartono anche le altre Regole di Postino.'
	String get restartBody => 'Sul server non è attivo nessuno script. Con questa Regola ripartono anche le altre Regole di Postino.';

	/// it: 'Riattiva e salva'
	String get restartSave => 'Riattiva e salva';

	/// it: 'Le Regole di Postino non sono attive'
	String get offTitle => 'Le Regole di Postino non sono attive';

	/// it: 'Il server esegue un altro script, che non richiama quello di Postino: i messaggi nuovi non seguono le tue Regole.'
	String get offBodyElsewhere => 'Il server esegue un altro script, che non richiama quello di Postino: i messaggi nuovi non seguono le tue Regole.';

	/// it: 'Sul server non è attivo nessuno script: i messaggi nuovi non seguono le tue Regole.'
	String get offBody => 'Sul server non è attivo nessuno script: i messaggi nuovi non seguono le tue Regole.';

	/// it: 'Riattiva'
	String get offAction => 'Riattiva';

	/// it: 'Riattivazione delle Regole'
	String get activating => 'Riattivazione delle Regole';

	/// it: 'Regole non riattivate'
	String get activateFailedTitle => 'Regole non riattivate';

	/// it: 'Nel frattempo lo script attivo sul server è cambiato: scegli di nuovo «Riattiva».'
	String get activateChanged => 'Nel frattempo lo script attivo sul server è cambiato: scegli di nuovo «Riattiva».';

	/// it: 'Non puoi creare Regole in questo Account'
	String get blockedTitle => 'Non puoi creare Regole in questo Account';

	/// it: 'I messaggi nuovi non seguono le tue Regole, e non puoi crearne altre.'
	String get blockedIdle => 'I messaggi nuovi non seguono le tue Regole, e non puoi crearne altre.';

	/// it: 'Il server esegue un solo script alla volta, e quello attivo non è di Postino. Per usare le Regole di Postino, disattiva quello script nel programma che lo ha scritto, per esempio la webmail.'
	String get blockedNoInclude => 'Il server esegue un solo script alla volta, e quello attivo non è di Postino. Per usare le Regole di Postino, disattiva quello script nel programma che lo ha scritto, per esempio la webmail.';

	/// it: 'Sul server è attivo uno script che non è di Postino e che Postino non sa leggere, quindi non vi aggiunge il richiamo alle proprie Regole. Per usarle, correggi o disattiva quello script nel programma che lo ha scritto, per esempio la webmail.'
	String get blockedUnreadable => 'Sul server è attivo uno script che non è di Postino e che Postino non sa leggere, quindi non vi aggiunge il richiamo alle proprie Regole. Per usarle, correggi o disattiva quello script nel programma che lo ha scritto, per esempio la webmail.';

	/// it: 'Lo script di Postino è stato cambiato altrove'
	String get unreadableTitle => 'Lo script di Postino è stato cambiato altrove';

	/// it: 'Postino non lo sa più leggere e non lo sovrascrive: da qui non puoi creare né modificare Regole. Per ricominciare, elimina lo script «postino» dal programma che lo ha cambiato, per esempio la webmail.'
	String get unreadableBody => 'Postino non lo sa più leggere e non lo sovrascrive: da qui non puoi creare né modificare Regole. Per ricominciare, elimina lo script «postino» dal programma che lo ha cambiato, per esempio la webmail.';

	/// it: 'Regole non disponibili'
	String get serverFailedTitle => 'Regole non disponibili';

	/// it: 'Su questo server non risponde nessun servizio per le Regole (ManageSieve): alcuni Provider non lo offrono. Se il tuo Provider ti indica server e porta, puoi inserirli.'
	String get serverMissing => 'Su questo server non risponde nessun servizio per le Regole (ManageSieve): alcuni Provider non lo offrono. Se il tuo Provider ti indica server e porta, puoi inserirli.';

	/// it: 'Il servizio per le Regole non offre una connessione cifrata, quindi Postino non gli manda la password. Se il tuo Provider indica un altro server, puoi inserirlo.'
	String get serverNotEncrypted => 'Il servizio per le Regole non offre una connessione cifrata, quindi Postino non gli manda la password. Se il tuo Provider indica un altro server, puoi inserirlo.';

	/// it: 'Il certificato del servizio per le Regole non è valido per questo server, quindi Postino non gli manda la password. Chiedi al tuo Provider il nome giusto del server e inseriscilo.'
	String get serverUntrusted => 'Il certificato del servizio per le Regole non è valido per questo server, quindi Postino non gli manda la password. Chiedi al tuo Provider il nome giusto del server e inseriscilo.';

	/// it: 'Il servizio per le Regole rimanda a un altro server, e Postino non gli manda la password da solo. Chiedi al tuo Provider quale server usare e inseriscilo.'
	String get serverReferred => 'Il servizio per le Regole rimanda a un altro server, e Postino non gli manda la password da solo. Chiedi al tuo Provider quale server usare e inseriscilo.';

	/// it: 'Il servizio per le Regole non accetta l'accesso, anche se la posta funziona. Chiedi al tuo Provider se le Regole sono attive per la tua casella.'
	String get serverLogin => 'Il servizio per le Regole non accetta l\'accesso, anche se la posta funziona. Chiedi al tuo Provider se le Regole sono attive per la tua casella.';

	/// it: 'Server delle Regole'
	String get serverTitle => 'Server delle Regole';

	/// it: 'Quello della posta, porta $port'
	String serverAutomatic({required Object port}) => 'Quello della posta, porta ${port}';

	/// it: '$host, porta $port'
	String serverByHand({required Object host, required Object port}) => '${host}, porta ${port}';

	/// it: 'Server e porta'
	String get serverRow => 'Server e porta';

	/// it: 'Inserisci il server'
	String get serverEnter => 'Inserisci il server';

	/// it: 'Postino cerca il servizio per le Regole (ManageSieve) sul server della posta, porta $port. Se il tuo Provider ne indica un altro, scrivilo qui: riceverà la password dell'Account, sempre su una connessione cifrata. Vale solo su questo dispositivo.'
	String serverHelp({required Object port}) => 'Postino cerca il servizio per le Regole (ManageSieve) sul server della posta, porta ${port}. Se il tuo Provider ne indica un altro, scrivilo qui: riceverà la password dell\'Account, sempre su una connessione cifrata. Vale solo su questo dispositivo.';

	/// it: 'Usa quello della posta'
	String get serverReset => 'Usa quello della posta';

	/// it: 'Salva server'
	String get serverSave => 'Salva server';

	late final Translations$regole$trait$it trait = Translations$regole$trait$it.internal(_root);
}

// Path: codice
class Translations$codice$it {
	Translations$codice$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Codice di accesso'
	String get title => 'Codice di accesso';

	/// it: 'Copia $code'
	String copy({required Object code}) => 'Copia ${code}';

	/// it: 'Copia codice'
	String get copyGeneric => 'Copia codice';

	/// it: 'Copia ed elimina'
	String get copyAndDelete => 'Copia ed elimina';

	/// it: 'Copia il codice di accesso'
	String get copyMenu => 'Copia il codice di accesso';

	/// it: 'Copia il codice $code'
	String copyLabel({required Object code}) => 'Copia il codice ${code}';

	/// it: 'Copia il codice $code ed elimina il messaggio'
	String copyAndDeleteLabel({required Object code}) => 'Copia il codice ${code} ed elimina il messaggio';

	/// it: 'codice di accesso $code'
	String sign({required Object code}) => 'codice di accesso ${code}';

	/// it: 'Codice copiato.'
	String get copied => 'Codice copiato.';

	/// it: 'Codice copiato, messaggio eliminato.'
	String get copiedAndDeleted => 'Codice copiato, messaggio eliminato.';

	/// it: 'Il sistema non ha copiato il codice. Il messaggio resta qui.'
	String get failed => 'Il sistema non ha copiato il codice. Il messaggio resta qui.';

	/// it: 'Chiudi'
	String get dismiss => 'Chiudi';
}

// Path: smistamento.outcomes
class Translations$smistamento$outcomes$it {
	Translations$smistamento$outcomes$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Archiviate'
	String get archived => 'Archiviate';

	/// it: 'Segnate come lette'
	String get read => 'Segnate come lette';

	/// it: 'Con Stella'
	String get starred => 'Con Stella';

	/// it: 'Senza Stella'
	String get unstarred => 'Senza Stella';

	/// it: 'Con Etichetta'
	String get labelled => 'Con Etichetta';

	/// it: 'Eliminate'
	String get deleted => 'Eliminate';

	/// it: 'Risposte'
	String get replied => 'Risposte';

	/// it: 'Saltate'
	String get skipped => 'Saltate';

	/// it: 'Posticipate'
	String get snoozed => 'Posticipate';
}

// Path: smistamento.announce
class Translations$smistamento$announce$it {
	Translations$smistamento$announce$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Archiviata'
	String get archived => 'Archiviata';

	/// it: 'Segnata come letta'
	String get read => 'Segnata come letta';

	/// it: 'Stella aggiunta'
	String get starred => 'Stella aggiunta';

	/// it: 'Stella tolta'
	String get unstarred => 'Stella tolta';

	/// it: 'Etichette cambiate'
	String get labelled => 'Etichette cambiate';

	/// it: 'Eliminata'
	String get deleted => 'Eliminata';

	/// it: 'Risposta inviata'
	String get replied => 'Risposta inviata';

	/// it: 'Saltata'
	String get skipped => 'Saltata';

	/// it: 'Posticipata'
	String get snoozed => 'Posticipata';
}

// Path: smistamento.rule
class Translations$smistamento$rule$it {
	Translations$smistamento$rule$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Crea una Regola per questo mittente?'
	String get offer => 'Crea una Regola per questo mittente?';

	/// it: 'Crea Regola'
	String get offerAction => 'Crea Regola';

	/// it: 'Non ora'
	String get offerDismiss => 'Non ora';

	/// it: 'Quando arriva un messaggio da $sender: $actions.'
	String sentence({required Object sender, required Object actions}) => 'Quando arriva un messaggio da ${sender}: ${actions}.';

	/// it: 'Anche i messaggi futuri di $sender vanno nel Cestino.'
	String futureDeleted({required Object sender}) => 'Anche i messaggi futuri di ${sender} vanno nel Cestino.';

	/// it: '(one) {Vale subito per $n conversazione ancora da smistare, che esce da questa sessione.} (other) {Vale subito per $n conversazioni ancora da smistare, che escono da questa sessione.}'
	String cards({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: 'Vale subito per ${n} conversazione ancora da smistare, che esce da questa sessione.',
		other: 'Vale subito per ${n} conversazioni ancora da smistare, che escono da questa sessione.',
	);

	/// it: 'Nessuna delle conversazioni ancora da smistare la segue: vale per i messaggi nuovi.'
	String get noCards => 'Nessuna delle conversazioni ancora da smistare la segue: vale per i messaggi nuovi.';

	/// it: 'Crea'
	String get create => 'Crea';

	/// it: 'Modifica'
	String get edit => 'Modifica';

	/// it: 'Regola creata'
	String get created => 'Regola creata';

	/// it: 'Regola creata: vale per i messaggi nuovi, nessuna conversazione è stata spostata.'
	String get createdLate => 'Regola creata: vale per i messaggi nuovi, nessuna conversazione è stata spostata.';

	/// it: 'Regola non salvata. $reason'
	String failedLate({required Object reason}) => 'Regola non salvata. ${reason}';

	/// it: 'La Regola resta su $webmail'
	String staysTitle({required Object webmail}) => 'La Regola resta su ${webmail}';

	/// it: 'La Regola resta sul server'
	String get staysTitleSieve => 'La Regola resta sul server';

	/// it: 'Le conversazioni sono tornate da smistare. Trovi la Regola nelle Impostazioni dell'Account.'
	String get staysBody => 'Le conversazioni sono tornate da smistare. Trovi la Regola nelle Impostazioni dell\'Account.';

	/// it: 'Chiudi'
	String get dismiss => 'Chiudi';

	/// it: '(one) {$progress · $n Regola creata} (other) {$progress · $n Regole create}'
	String count({required num n, required Object progress}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n,
		one: '${progress} · ${n} Regola creata',
		other: '${progress} · ${n} Regole create',
	);

	/// it: 'Regole create'
	String get listTitle => 'Regole create';
}

// Path: composizione.panel
class Translations$composizione$panel$it {
	Translations$composizione$panel$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Composizione'
	String get label => 'Composizione';

	/// it: 'Riduci'
	String get reduce => 'Riduci';

	/// it: 'Ripristina'
	String get restore => 'Ripristina';

	/// it: 'Ingrandisci'
	String get enlarge => 'Ingrandisci';

	/// it: 'Composizione ridotta'
	String get reduced => 'Composizione ridotta';

	/// it: 'Composizione ripristinata'
	String get restored => 'Composizione ripristinata';

	/// it: 'Composizione ingrandita'
	String get enlarged => 'Composizione ingrandita';
}

// Path: etichetteAutomatiche.model
class Translations$etichetteAutomatiche$model$it {
	Translations$etichetteAutomatiche$model$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Preparazione del modello'
	String get preparing => 'Preparazione del modello';

	/// it: 'In attesa del Wi-Fi'
	String get waitingTitle => 'In attesa del Wi-Fi';

	/// it: 'Il modello ($size) si scarica quando sei in Wi-Fi.'
	String waitingBody({required Object size}) => 'Il modello (${size}) si scarica quando sei in Wi-Fi.';

	/// it: 'Scarica ora'
	String get downloadNow => 'Scarica ora';

	/// it: 'Download del modello'
	String get downloading => 'Download del modello';

	/// it: '$received di $total · $percent%'
	String progress({required Object received, required Object total, required Object percent}) => '${received} di ${total} · ${percent}%';

	/// it: 'Download del modello non riuscito'
	String get failedTitle => 'Download del modello non riuscito';

	/// it: 'Connessione interrotta.'
	String get failedOffline => 'Connessione interrotta.';

	/// it: 'Errore imprevisto.'
	String get failedOther => 'Errore imprevisto.';

	/// it: 'Riprova'
	String get retry => 'Riprova';

	/// it: 'Modello pronto'
	String get ready => 'Modello pronto';

	/// it: 'Le email nuove ricevono le Etichette automatiche.'
	String get readyBody => 'Le email nuove ricevono le Etichette automatiche.';

	/// it: 'Etichette automatiche pronte'
	String get readySnackbar => 'Etichette automatiche pronte';

	/// it: 'Ok'
	String get dismiss => 'Ok';

	/// it: 'Scaricare $size su rete cellulare?'
	String confirmTitle({required Object size}) => 'Scaricare ${size} su rete cellulare?';

	/// it: 'Aspetta il Wi-Fi'
	String get confirmWait => 'Aspetta il Wi-Fi';
}

// Path: cerca.provider
class Translations$cerca$provider$it {
	Translations$cerca$provider$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'Cerco anche su $name…'
	String searching({required Object name}) => 'Cerco anche su ${name}…';

	/// it: 'Risultati solo locali: $name non è raggiungibile'
	String unreachable({required Object name}) => 'Risultati solo locali: ${name} non è raggiungibile';

	/// it: 'Mostrati i primi $n risultati di $name'
	String capped({required Object n, required Object name}) => 'Mostrati i primi ${n} risultati di ${name}';

	/// it: 'Premi Invio nel campo per riprovare.'
	String get retry => 'Premi Invio nel campo per riprovare.';

	/// it: 'Mostra altri'
	String get more => 'Mostra altri';

	/// it: 'Va ricollegato: accedi di nuovo dall'avviso nella lista della posta.'
	String get reconnect => 'Va ricollegato: accedi di nuovo dall\'avviso nella lista della posta.';

	/// it: 'Il Provider ha chiesto una pausa: riprova tra qualche minuto.'
	String get later => 'Il Provider ha chiesto una pausa: riprova tra qualche minuto.';
}

// Path: conflitti.values
class Translations$conflitti$values$it {
	Translations$conflitti$values$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'letto'
	String get read => 'letto';

	/// it: 'da leggere'
	String get unread => 'da leggere';

	/// it: 'con Stella'
	String get starred => 'con Stella';

	/// it: 'senza Stella'
	String get unstarred => 'senza Stella';

	/// it: 'in posta in arrivo'
	String get inbox => 'in posta in arrivo';

	/// it: 'archiviato'
	String get archive => 'archiviato';

	/// it: 'nel Cestino'
	String get trash => 'nel Cestino';

	/// it: 'con l'etichetta $name'
	String labeled({required Object name}) => 'con l\'etichetta ${name}';

	/// it: 'senza l'etichetta $name'
	String unlabeled({required Object name}) => 'senza l\'etichetta ${name}';

	/// it: 'posticipato'
	String get snoozed => 'posticipato';
}

// Path: regole.trait
class Translations$regole$trait$it {
	Translations$regole$trait$it.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// it: 'da: $value'
	String from({required Object value}) => 'da: ${value}';

	/// it: 'a: $value'
	String to({required Object value}) => 'a: ${value}';

	/// it: 'oggetto contiene «$value»'
	String subject({required Object value}) => 'oggetto contiene «${value}»';

	/// it: 'ha allegato'
	String get hasAttachment => 'ha allegato';

	/// it: 'contiene le parole «$value»'
	String words({required Object value}) => 'contiene le parole «${value}»';

	/// it: 'non contiene le parole «$value»'
	String withoutWords({required Object value}) => 'non contiene le parole «${value}»';

	/// it: 'altra condizione'
	String get otherCondition => 'altra condizione';

	/// it: 'applica Etichetta $value'
	String applyLabel({required Object value}) => 'applica Etichetta ${value}';

	/// it: 'archivia'
	String get archive => 'archivia';

	/// it: 'Stella'
	String get star => 'Stella';

	/// it: 'segna come letto'
	String get markRead => 'segna come letto';

	/// it: 'elimina'
	String get delete => 'elimina';

	/// it: 'inoltra a $value'
	String forward({required Object value}) => 'inoltra a ${value}';

	/// it: 'altra Azione'
	String get otherAction => 'altra Azione';

	/// it: 'ogni messaggio'
	String get everyMessage => 'ogni messaggio';
}

/// The flat map containing all translations for locale <it>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Postino',
			'postaUnificata' => 'Posta unificata',
			'postaInArrivo' => 'Posta in arrivo',
			'account' => 'Account',
			'accountCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} account', other: '${n} account', ), 
			'sidebar.close' => 'Chiudi la barra laterale',
			'sidebar.open' => 'Apri la barra laterale',
			'listWidth.label' => 'Larghezza lista',
			'listWidth.value' => ({required Object px}) => '${px} pixel',
			'listWidth.reset' => 'Torna alla larghezza iniziale',
			'drawerAccount' => ({required Object address}) => 'Account ${address}',
			'cestino' => 'Cestino',
			'onboarding.body' => 'Tutte le tue caselle in un posto solo.',
			'onboarding.connectGmail' => 'Collega Gmail',
			'onboarding.connectOutlook' => 'Collega Outlook',
			'onboarding.connectIcloud' => 'Collega iCloud',
			'onboarding.connectImap' => 'Altro IMAP',
			'onboarding.back' => 'Indietro',
			'onboarding.resume' => 'Uso già Postino',
			'onboarding.resumeTitle' => 'Riprendi da un altro dispositivo',
			'onboarding.resumeBody' => 'Scegli lo stesso spazio e lo stesso account dell\'altro dispositivo. Poi ti servirà il suo codice di abbinamento.\n\nNon ricordi quale? Sull\'altro dispositivo apri Impostazioni › «Sincronizza su…».\n\nPostino non chiede l\'accesso alla tua posta.',
			'onboarding.resumeAccounts' => 'Recupero dei tuoi Account in corso…',
			'onboarding.resumePlain' => ({required Object service}) => 'Le Impostazioni su ${service} vengono da una versione di Postino troppo vecchia. Aggiorna Postino sull\'altro dispositivo, poi riprova.',
			'onboarding.resumeNewer' => ({required Object service}) => 'Le Impostazioni su ${service} vengono da una versione più nuova di Postino. Aggiorna Postino su questo dispositivo, poi riprova.',
			'onboarding.resumeDamaged' => ({required Object service}) => 'Le Impostazioni su ${service} non si leggono: il file è danneggiato. Su un dispositivo già abbinato scegli «Rigenera la chiave», poi riprova.',
			'onboarding.emptyTitle' => 'Qui non c\'è nulla',
			'onboarding.emptyBody' => ({required Object service, required Object address}) => 'Su ${service}, con l\'account ${address}, non ci sono Impostazioni di Postino.\n\nForse sull\'altro dispositivo usi un altro account, o un altro spazio.',
			'onboarding.emptyBucketBody' => ({required Object address}) => 'In ${address} non ci sono Impostazioni di Postino.\n\nForse sull\'altro dispositivo usi un altro bucket, o un altro spazio.',
			'onboarding.emptyRetry' => 'Usa un altro account',
			'onboarding.emptyBucketRetry' => 'Usa un altro bucket',
			'onboarding.emptyOtherSpace' => 'Scegli un altro spazio',
			'onboarding.spaceActive' => ({required Object space}) => 'Sincronizzazione: ${space}',
			'onboarding.spaceTitle' => 'Sincronizzazione',
			'onboarding.spaceBody' => ({required Object space}) => 'Questo dispositivo sincronizza le Impostazioni su ${space}. Se scolleghi lo spazio, il file resta lì per gli altri dispositivi.',
			'onboarding.spaceDisconnect' => 'Scollega',
			'onboarding.spaceOtherAccount' => ({required Object address}) => 'Hai scelto un altro account: lo spazio è quello di ${address}. Per cambiarlo scollega lo spazio, poi scegli «Uso già Postino».',
			'daRicollegare.title' => ({required Object name}) => '${name} è da ricollegare',
			'daRicollegare.message' => 'Google non accetta più l\'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.',
			'daRicollegare.signIn' => 'Accedi',
			'daRicollegare.status' => 'Da ricollegare',
			'daRicollegare.microsoftMessage' => 'Microsoft non accetta più l\'accesso. La posta resta leggibile ma non si aggiorna finché non accedi.',
			'daRicollegare.passwordMessage' => 'Il server non accetta più la password. La posta resta leggibile ma non si aggiorna finché non accedi.',
			'connect.title' => 'Collegamento non riuscito',
			'connect.missingSetting' => ({required Object setting}) => 'Manca ${setting}: avvia Postino con --dart-define=${setting}=… (vedi README).',
			'connect.offline' => 'Nessuna connessione: riprova quando sei online.',
			'connect.missingPermission' => 'Serve l\'accesso a Gmail: riprova e lascia spuntato il permesso per leggere e gestire la posta.',
			'connect.missingPermissionMicrosoft' => 'Servono i permessi per leggere e inviare la posta: riprova e lasciali spuntati.',
			'connect.wrongAccount' => ({required Object address}) => 'Hai scelto un altro account: per ricollegare ${address} scegli quell\'account.',
			'connect.failed' => 'Qualcosa è andato storto: riprova.',
			'connect.alreadyConnected' => 'Questo Account è già collegato.',
			'connect.adminConsent' => 'La tua organizzazione richiede l\'approvazione di un amministratore per usare Postino.',
			'connect.organizationPolicy' => 'La tua organizzazione non consente l\'accesso da questa app o da questo dispositivo.',
			'aggiornamenti.available' => ({required Object version}) => 'È disponibile Postino ${version}',
			'aggiornamenti.update' => 'Aggiorna',
			'aggiornamenti.dismiss' => 'Chiudi',
			'offline.title' => 'Sei offline',
			'offline.message' => 'La posta si aggiornerà al ritorno della rete.',
			'syncStatus.running' => 'Sincronizzazione in corso…',
			'syncStatus.now' => 'Aggiornato adesso',
			'syncStatus.minutesAgo' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Aggiornato ${n} minuto fa', other: 'Aggiornato ${n} minuti fa', ), 
			'syncStatus.at' => ({required Object time}) => 'Aggiornato alle ${time}',
			'syncStatus.on' => ({required Object date}) => 'Aggiornato il ${date}',
			'syncStatus.offline' => 'Offline',
			'syncStatus.offlineAt' => ({required Object time}) => 'Offline · aggiornato alle ${time}',
			'syncStatus.offlineOn' => ({required Object date}) => 'Offline · aggiornato il ${date}',
			'syncStatus.failed' => 'Aggiornamento non riuscito',
			'syncStatus.retry' => 'Riprova',
			'syncStatus.refresh' => 'Aggiorna la posta',
			'syncStatus.done' => 'Posta aggiornata',
			'list.loading' => 'Caricamento dei messaggi',
			'list.emptyTitle' => 'Niente di nuovo',
			'list.emptyBody' => 'I messaggi compaiono qui appena arrivano.',
			'list.yesterday' => 'Ieri',
			'list.unread' => 'Non letto',
			'list.starred' => 'con Stella',
			'list.account' => ({required Object name}) => 'account ${name}',
			'list.messages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} messaggio', other: '${n} messaggi', ), 
			'sezioni.starred' => 'Contrassegnate',
			'sezioni.unread' => 'Da leggere',
			'sezioni.read' => 'Letti',
			'sezioni.heading' => ({required num n, required Object title}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${title}, ${n} conversazione', other: '${title}, ${n} conversazioni', ), 
			'sezioni.showAll' => 'Mostra tutti',
			'sezioni.showAllLabel' => ({required Object n, required Object title}) => 'Mostra tutte le ${n} ${title}',
			'sezioni.scopeAll' => 'tutti',
			'smistamento.start' => 'Smista',
			'smistamento.startLabel' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Smista ${n} conversazione da leggere', other: 'Smista ${n} conversazioni da leggere', ), 
			'smistamento.progress' => ({required Object n, required Object total}) => '${n} di ${total}',
			'smistamento.progressBar' => 'Conversazioni smistate',
			'smistamento.exit' => 'Esci dallo smistamento',
			'smistamento.undo' => 'Annulla ultima azione',
			'smistamento.undone' => 'Annullato',
			'smistamento.undoFailed' => 'Annullamento non riuscito: la conversazione è ancora nel Cestino. Controlla la connessione.',
			'smistamento.undoRetry' => 'Riprova',
			'smistamento.skip' => 'Salta',
			'smistamento.reply' => 'Rispondi ora',
			'smistamento.open' => 'Tocca per leggere tutto',
			'smistamento.attachments' => 'Con allegati',
			'smistamento.loading' => 'Caricamento delle conversazioni da leggere',
			'smistamento.card' => ({required Object progress, required Object card}) => '${progress}: ${card}',
			'smistamento.done' => 'Fatto per oggi',
			'smistamento.emptyTitle' => 'Niente da smistare',
			'smistamento.emptyBody' => 'Non ci sono conversazioni da leggere.',
			'smistamento.back' => 'Torna alla posta',
			'smistamento.summary' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} conversazione smistata.', other: '${n} conversazioni smistate.', ), 
			'smistamento.summaryTime' => ({required num n, required Object minutes}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} conversazione smistata in ${minutes} minuti.', other: '${n} conversazioni smistate in ${minutes} minuti.', ), 
			'smistamento.outcomes.archived' => 'Archiviate',
			'smistamento.outcomes.read' => 'Segnate come lette',
			'smistamento.outcomes.starred' => 'Con Stella',
			'smistamento.outcomes.unstarred' => 'Senza Stella',
			'smistamento.outcomes.labelled' => 'Con Etichetta',
			'smistamento.outcomes.deleted' => 'Eliminate',
			'smistamento.outcomes.replied' => 'Risposte',
			'smistamento.outcomes.skipped' => 'Saltate',
			'smistamento.outcomes.snoozed' => 'Posticipate',
			'smistamento.announce.archived' => 'Archiviata',
			'smistamento.announce.read' => 'Segnata come letta',
			'smistamento.announce.starred' => 'Stella aggiunta',
			'smistamento.announce.unstarred' => 'Stella tolta',
			'smistamento.announce.labelled' => 'Etichette cambiate',
			'smistamento.announce.deleted' => 'Eliminata',
			'smistamento.announce.replied' => 'Risposta inviata',
			'smistamento.announce.skipped' => 'Saltata',
			'smistamento.announce.snoozed' => 'Posticipata',
			'smistamento.next' => 'Conversazione uscita dalla posta in arrivo',
			'smistamento.rule.offer' => 'Crea una Regola per questo mittente?',
			'smistamento.rule.offerAction' => 'Crea Regola',
			'smistamento.rule.offerDismiss' => 'Non ora',
			'smistamento.rule.sentence' => ({required Object sender, required Object actions}) => 'Quando arriva un messaggio da ${sender}: ${actions}.',
			'smistamento.rule.futureDeleted' => ({required Object sender}) => 'Anche i messaggi futuri di ${sender} vanno nel Cestino.',
			'smistamento.rule.cards' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Vale subito per ${n} conversazione ancora da smistare, che esce da questa sessione.', other: 'Vale subito per ${n} conversazioni ancora da smistare, che escono da questa sessione.', ), 
			'smistamento.rule.noCards' => 'Nessuna delle conversazioni ancora da smistare la segue: vale per i messaggi nuovi.',
			'smistamento.rule.create' => 'Crea',
			'smistamento.rule.edit' => 'Modifica',
			'smistamento.rule.created' => 'Regola creata',
			'smistamento.rule.createdLate' => 'Regola creata: vale per i messaggi nuovi, nessuna conversazione è stata spostata.',
			'smistamento.rule.failedLate' => ({required Object reason}) => 'Regola non salvata. ${reason}',
			'smistamento.rule.staysTitle' => ({required Object webmail}) => 'La Regola resta su ${webmail}',
			'smistamento.rule.staysTitleSieve' => 'La Regola resta sul server',
			'smistamento.rule.staysBody' => 'Le conversazioni sono tornate da smistare. Trovi la Regola nelle Impostazioni dell\'Account.',
			'smistamento.rule.dismiss' => 'Chiudi',
			'smistamento.rule.count' => ({required num n, required Object progress}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${progress} · ${n} Regola creata', other: '${progress} · ${n} Regole create', ), 
			'smistamento.rule.listTitle' => 'Regole create',
			'conversazione.selectTitle' => 'Seleziona una Conversazione',
			'conversazione.selectBody' => 'Scegli una Conversazione dalla lista per leggerla qui.',
			'conversazione.to' => ({required Object recipients}) => 'a ${recipients}',
			'conversazione.loading' => 'Caricamento…',
			'conversazione.offline' => 'Corpo non disponibile offline',
			'conversazione.failed' => 'Corpo non disponibile',
			'conversazione.retry' => 'Riprova',
			'conversazione.imagesBlocked' => 'Immagini remote bloccate',
			'conversazione.showImages' => 'Mostra immagini',
			'conversazione.alwaysFromSender' => 'Sempre da questo mittente',
			'conversazione.me' => 'me',
			'conversazione.from' => 'Da',
			'conversazione.toLabel' => 'A',
			'conversazione.date' => 'Data',
			'conversazione.receivedOn' => 'Ricevuto su',
			'conversazione.imagesBlockedBody' => 'Caricarle direbbe al mittente che hai aperto il messaggio.',
			'conversazione.toCc' => ({required Object recipients, required Object cc}) => 'a ${recipients}, cc ${cc}',
			'conversazione.cc' => 'Cc',
			'conversazione.showQuoted' => 'Mostra testo citato',
			'conversazione.blockedImage' => 'Immagine bloccata',
			'conversazione.announcement' => ({required num n, required Object subject}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${subject}, ${n} messaggio', other: '${subject}, ${n} messaggi', ), 
			'conversazione.important' => 'Importante',
			'conversazione.attachmentOpen' => 'Apri',
			'conversazione.attachmentDownloading' => ({required Object percent}) => 'Scaricamento… ${percent}%',
			'conversazione.attachmentCancel' => 'Annulla scaricamento',
			'conversazione.attachmentOffline' => 'Offline: allegato non ancora scaricato',
			'conversazione.attachmentFailed' => 'Scaricamento non riuscito',
			'conversazione.attachmentMore' => 'Altre azioni',
			'conversazione.attachmentSave' => 'Salva…',
			'conversazione.attachmentSaveFailed' => 'Salvataggio non riuscito',
			'conversazione.attachmentExecutable' => 'Eseguibile: non si apre da Postino. Salvalo solo se ti fidi del mittente',
			'conversazione.attachmentUntitled' => 'Allegato senza nome',
			'conversazione.reply' => 'Rispondi',
			'conversazione.replyAll' => 'Rispondi a tutti',
			'conversazione.forward' => 'Inoltra',
			'conversazione.forwardUnavailable' => 'Impossibile inoltrare: messaggio non scaricato',
			'conversazione.messageActions' => 'Azioni del messaggio',
			'conversazione.viewOriginal' => 'Vedi originale',
			'conversazione.originalTitle' => 'Messaggio originale',
			'conversazione.linkWarningTitle' => 'Questo link porta a un altro sito',
			'conversazione.linkWarningBody' => ({required Object domain}) => 'Il testo del link mostra un indirizzo diverso da quello vero. Se lo apri, vai su ${domain}.',
			'conversazione.linkUnverifiedBody' => ({required Object domain}) => 'Non si può verificare dove porta questo link. Se lo apri, vai su ${domain}.',
			'conversazione.linkWarningPunycode' => 'Il nome del sito usa caratteri speciali (punycode): potrebbe imitarne un altro.',
			'conversazione.linkOpen' => 'Apri il link',
			'conversazione.linkCancel' => 'Non aprire',
			'composizione.title' => 'Nuovo messaggio',
			'composizione.write' => 'Scrivi',
			'composizione.from' => 'Da',
			'composizione.to' => 'A',
			'composizione.cc' => 'Cc',
			'composizione.bcc' => 'Ccn',
			'composizione.subject' => 'Oggetto',
			'composizione.body' => 'Scrivi il messaggio',
			'composizione.close' => 'Chiudi',
			'composizione.bold' => 'Grassetto',
			'composizione.italic' => 'Corsivo',
			'composizione.underline' => 'Sottolineato',
			'composizione.strikethrough' => 'Barrato',
			'composizione.link' => 'Link',
			'composizione.bulletList' => 'Elenco puntato',
			'composizione.numberedList' => 'Elenco numerato',
			'composizione.linkUrl' => 'Indirizzo del link',
			'composizione.insert' => 'Inserisci',
			'composizione.cancel' => 'Annulla',
			'composizione.editor' => 'Corpo del messaggio',
			'composizione.draftNotFound' => 'Bozza non trovata',
			'composizione.draftWithAttachments' => 'Questa Bozza ha allegati: modificala dal client che l\'ha creata',
			'composizione.draftReply' => 'Questa Bozza è una risposta: modificala dal client che l\'ha creata',
			'composizione.send' => 'Invia',
			'composizione.queued' => 'In attesa d\'invio',
			'composizione.undo' => 'Annulla',
			'composizione.tooLarge' => ({required Object mb}) => 'Il messaggio supera il limite di ${mb} MB del Provider',
			'composizione.sendFailed' => 'Invio non riuscito: riprova',
			'composizione.offlineAttachments' => 'Sei offline: gli allegati dell\'inoltro non sono ancora scaricati, riprova in rete',
			'composizione.noRecipient' => 'Aggiungi almeno un destinatario',
			'composizione.forwardedAttachments' => 'Allegati',
			'composizione.attach' => 'Allega file',
			'composizione.removeAttachment' => 'Rimuovi',
			'composizione.quotedName' => ({required Object name}) => '«${name}»',
			'composizione.attachmentTooLarge' => ({required num n, required Object names, required Object mb}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${names} non allegato: il messaggio supererebbe il limite di ${mb} MB del Provider', other: '${names} non allegati: il messaggio supererebbe il limite di ${mb} MB del Provider', ), 
			'composizione.attachFailed' => ({required Object name}) => '«${name}» non allegato: file non leggibile',
			'composizione.attachPickFailed' => 'Impossibile aprire la selezione dei file',
			'composizione.suggestions' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} suggerimento', other: '${n} suggerimenti', ), 
			'composizione.draftSaved' => 'Bozza salvata',
			'composizione.reopen' => 'Riapri',
			'composizione.draftNotSaved' => 'Bozza non salvata: non chiudere, o il testo si perde',
			'composizione.panel.label' => 'Composizione',
			'composizione.panel.reduce' => 'Riduci',
			'composizione.panel.restore' => 'Ripristina',
			'composizione.panel.enlarge' => 'Ingrandisci',
			'composizione.panel.reduced' => 'Composizione ridotta',
			'composizione.panel.restored' => 'Composizione ripristinata',
			'composizione.panel.enlarged' => 'Composizione ingrandita',
			'bozze.title' => 'Bozze',
			'bozze.emptyTitle' => 'Nessuna bozza',
			'bozze.emptyBody' => 'Le bozze che scrivi restano qui finché non le invii.',
			'inviati.title' => 'Inviati',
			'inviati.waiting' => 'In attesa d\'invio',
			'inviati.offline' => 'In uscita, in attesa di rete',
			'inviati.failed' => 'Invio non riuscito',
			'inviati.retry' => 'Riprova',
			'inviati.emptyTitle' => 'Nessun messaggio inviato',
			'inviati.emptyBody' => 'I messaggi che invii compaiono qui.',
			'impostazioni.title' => 'Impostazioni',
			'impostazioni.deviceSection' => 'Dispositivo',
			'impostazioni.device' => 'Impostazioni del dispositivo',
			'impostazioni.launchAtLogin' => 'Avvio al login',
			'impostazioni.launchAtLoginBody' => 'Postino si apre quando accedi al computer e resta nella tray, così la posta continua ad arrivare.',
			'impostazioni.launchAtLoginFailed' => 'Il sistema non ha accettato la modifica. Riprova, o controlla gli elementi di login nelle impostazioni di sistema.',
			'impostazioni.immediateNotifications' => 'Notifiche immediate',
			'impostazioni.immediateNotificationsBody' => 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino chiede di non essere limitato dall\'ottimizzazione batteria: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.',
			'impostazioni.immediateNotificationsBodySettings' => 'La posta nuova arriva in tempo reale, anche con Postino chiuso. In cambio resta una notifica fissa e Postino apre le impostazioni dell\'ottimizzazione batteria, dove scegli di non ottimizzare Postino: consuma più batteria. Spente, la posta nuova si controlla circa ogni 15 minuti.',
			'impostazioni.immediateNotificationsFailed' => 'Il sistema non ha avviato le Notifiche immediate. Riprova.',
			'impostazioni.checkForUpdates' => 'Cerca aggiornamenti',
			'impostazioni.checkForUpdatesBody' => 'Cerca subito una nuova versione di Postino.',
			'impostazioni.privacy' => 'Informativa sulla privacy',
			'impostazioni.versionLabel' => ({required Object version, required Object build}) => 'Postino ${version} (build ${build})',
			'impostazioni.versionDevelopment' => 'Postino · sviluppo',
			'impostazioni.upToDate' => 'Postino è aggiornato.',
			'impostazioni.checkFound' => 'C\'è una nuova versione di Postino.',
			'impostazioni.notifications' => 'Notifiche',
			'impostazioni.notificationsAllowed' => 'Consentite',
			'impostazioni.notificationsDenied' => 'Non consentite: la posta nuova arriva senza avviso.',
			'impostazioni.notificationsAllow' => 'Consenti',
			'impostazioni.notificationActionFirst' => 'Prima Azione della notifica',
			'impostazioni.notificationActionSecond' => 'Seconda Azione della notifica',
			'impostazioni.notificationActionNone' => 'Nessuna',
			'impostazioni.syncSection' => 'Sincronizzazione',
			'impostazioni.syncTitle' => 'Sincronizza su…',
			'impostazioni.syncNone' => 'Nessuno',
			'impostazioni.syncDrive' => 'Google Drive',
			'impostazioni.syncDropbox' => 'Dropbox',
			'impostazioni.syncS3' => 'Object storage S3',
			'impostazioni.syncDriveWhere' => 'In una cartella nascosta',
			'impostazioni.syncDropboxWhere' => 'In una cartella visibile, solo di Postino',
			'impostazioni.syncS3Where' => 'Per esperti: un tuo bucket, per esempio su Cloudflare R2',
			'impostazioni.syncNoneWhere' => 'Le Impostazioni restano su questo dispositivo',
			'impostazioni.syncRowReconnect' => 'Ricollega o cambia account',
			'impostazioni.syncRowReconnectS3' => 'Ricollega o cambia bucket',
			'impostazioni.syncRowBusy' => 'Continua nel browser…',
			'impostazioni.syncRowOpens' => 'Si apre nel browser',
			'impostazioni.syncRowOpensForm' => 'Apre un modulo',
			'impostazioni.syncBody' => 'Le Impostazioni di Postino (per esempio le Etichette automatiche) e le credenziali degli Account vengono salvate cifrate in un file nello spazio cloud che scegli. La chiave resta sui tuoi dispositivi.',
			'impostazioni.syncNoneAbout' => 'Va bene qualsiasi account, anche se in Postino non ne usi la posta.',
			'impostazioni.syncDriveAbout' => 'Il file è nascosto nel tuo Google Drive. Postino chiede a Google solo l\'accesso a quello spazio nascosto, non ai tuoi file né alla tua posta.',
			'impostazioni.syncDropboxAbout' => 'Il file postino-settings.json sta nella cartella di Postino nel tuo Dropbox: non spostarlo e non cancellarlo. Postino può aprire solo quella cartella, non gli altri tuoi file.',
			'impostazioni.syncS3About' => 'Il file postino-settings.json sta nel tuo bucket: non cancellarlo. Le chiavi del bucket restano nel portachiavi di questo dispositivo: su ogni altro dispositivo vanno inserite di nuovo.',
			'impostazioni.syncChooserTitle' => 'Sincronizza su',
			'impostazioni.syncCancel' => 'Annulla',
			'impostazioni.syncBusy' => ({required Object service}) => 'Accesso a ${service} in corso…',
			'impostazioni.syncDenied' => 'Google non ha concesso l\'accesso allo spazio nascosto di Drive. La sincronizzazione resta com\'era.',
			'impostazioni.syncOffline' => 'Sei offline. Riprova quando torna la rete.',
			'impostazioni.syncNoAnswer' => ({required Object service}) => '${service} non risponde. Controlla la rete, poi riprova.',
			'impostazioni.syncFailed' => ({required Object service}) => 'Non è stato possibile collegare ${service}. Riprova.',
			'impostazioni.syncFull' => ({required Object service}) => 'Il tuo ${service} è pieno. Libera spazio, poi riprova: fino ad allora le modifiche restano qui.',
			'impostazioni.syncUnreachable' => ({required Object service}) => '${service} non risponde. Postino riprova da solo tra poco.',
			'impostazioni.syncRateLimited' => ({required Object service}) => '${service} ha ricevuto troppe richieste. Postino riprova da solo tra poco.',
			'impostazioni.syncConflict' => 'Un altro dispositivo sta salvando le Impostazioni. Postino riprova da solo tra poco.',
			'impostazioni.syncBusyService' => ({required Object service}) => '${service} ha ricevuto troppe richieste. Riprova tra poco.',
			'impostazioni.syncDamaged' => ({required Object service}) => 'Il file su ${service} non è cifrato o è danneggiato: Postino non lo usa. Se è rimasto lì per errore, scegli «Rigenera la chiave» per sostituirlo con le Impostazioni di questo dispositivo.',
			'impostazioni.syncDisconnectFailed' => 'Non è stato possibile scollegare lo spazio. Riprova.',
			'impostazioni.syncReconnectTitle' => 'Spazio di sincronizzazione da ricollegare',
			'impostazioni.syncReconnectBody' => ({required Object service}) => 'Postino non ha accesso al suo file su ${service}. Ricollega lo spazio: fino ad allora le modifiche restano qui. La tua posta continua a funzionare.',
			'impostazioni.syncReconnect' => 'Ricollega',
			'impostazioni.syncChangeTitle' => 'Cambiare spazio di sincronizzazione?',
			'impostazioni.syncChangeMessage' => ({required Object from, required Object to}) => 'Questo dispositivo passa da ${from} a ${to}. Le sue Impostazioni si uniscono a quelle che trova nel nuovo spazio.',
			'impostazioni.syncChangeNote' => 'Gli altri dispositivi restano sullo spazio di prima finché non li sposti anche loro. Il file nello spazio di prima resta lì, cifrato.',
			'impostazioni.syncChangeConfirm' => 'Cambia spazio',
			'impostazioni.syncDoneAt' => ({required Object time}) => 'Impostazioni sincronizzate alle ${time}',
			'impostazioni.syncDoneOn' => ({required Object date}) => 'Impostazioni sincronizzate il ${date}',
			'impostazioni.syncCycleFailed' => 'Impostazioni non sincronizzate',
			'impostazioni.syncCycleReason' => ({required Object reason}) => 'Motivo: ${reason}',
			'impostazioni.syncPairOther' => 'Abbina un altro dispositivo',
			'impostazioni.syncPairOtherSubtitle' => 'Mostra il codice da inserire sul nuovo dispositivo',
			'impostazioni.syncPairShowBody' => 'Sul nuovo dispositivo apri «Sincronizza su…» e collega questo stesso spazio, con lo stesso account, poi inquadra questo QR, oppure digita o incolla il codice. Chi ha il codice può leggere le Impostazioni sincronizzate: non condividerlo.',
			'impostazioni.syncPairQrLabel' => 'QR del codice di abbinamento',
			'impostazioni.syncPairCodeLabel' => 'Codice di abbinamento',
			'impostazioni.syncPairClosesIn' => ({required Object time}) => 'Si chiude tra ${time}',
			'impostazioni.syncPairClosesInSeconds' => ({required Object seconds}) => 'Il codice si chiude tra ${seconds} secondi',
			'impostazioni.syncPairCaptured' => 'Il codice è nascosto mentre lo schermo viene registrato o duplicato.',
			'impostazioni.syncPairClose' => 'Chiudi',
			'impostazioni.syncPairNoKey' => 'Non c\'è ancora nulla da abbinare: le Impostazioni di questo dispositivo non sono ancora state sincronizzate.',
			'impostazioni.syncPairEnter' => 'Inserisci il codice',
			'impostazioni.syncPairEnterTitle' => 'Abbina questo dispositivo',
			'impostazioni.syncPairEnterBody' => 'Su un dispositivo già abbinato apri «Sincronizza su…» › «Abbina un altro dispositivo», poi digita o incolla qui il codice. I due dispositivi devono sincronizzare sullo stesso spazio.',
			'impostazioni.syncPairEnterField' => 'Codice di abbinamento',
			'impostazioni.syncPairEnterHelper' => 'Inizia con P1. Spazi e trattini non contano.',
			'impostazioni.syncPairEnterConfirm' => 'Abbina',
			'impostazioni.syncPairEnterCancel' => 'Annulla',
			'impostazioni.syncPairScan' => 'Inquadra il QR',
			'impostazioni.syncPairScanBody' => 'Inquadra il QR che mostra il dispositivo già abbinato in «Sincronizza su…» › «Abbina un altro dispositivo».',
			'impostazioni.syncPairScanPreview' => 'Inquadratura della fotocamera',
			'impostazioni.syncPairScanInvalid' => 'Questo QR non è un codice di abbinamento valido. Inquadra quello di «Abbina un altro dispositivo», su un dispositivo che sincronizza sullo stesso spazio in «Sincronizza su…».',
			'impostazioni.syncPairCameraDenied' => 'Postino non ha il permesso di usare la fotocamera. Consentilo nelle impostazioni di sistema, oppure digita il codice.',
			'impostazioni.syncPairCameraUnavailable' => 'La fotocamera non è disponibile. Digita il codice.',
			'impostazioni.syncPairType' => 'Digita il codice',
			'impostazioni.syncPairBusy' => 'Verifica del codice in corso…',
			'impostazioni.syncPairInvalid' => 'Codice non valido. Controlla di averlo copiato per intero, e che i due dispositivi sincronizzino sullo stesso spazio in «Sincronizza su…».',
			'impostazioni.syncPairNothing' => 'Nello spazio non ci sono ancora Impostazioni cifrate da abbinare: questo dispositivo crea la sua chiave alla prima sincronizzazione.',
			'impostazioni.syncPairFailed' => ({required Object reason}) => 'Abbinamento non riuscito. Motivo: ${reason}',
			'impostazioni.syncPairNeededTitle' => 'Questo dispositivo non è abbinato',
			'impostazioni.syncPairNeededBody' => 'Le Impostazioni nello spazio sono cifrate. Abbinalo con il codice di un dispositivo che sincronizza su questo spazio: fino ad allora le modifiche restano qui.',
			'impostazioni.syncKeyInvalidTitle' => 'Chiave di sincronizzazione non più valida',
			'impostazioni.syncKeyInvalidBody' => 'Le Impostazioni nello spazio sono cifrate con un\'altra chiave. Abbina di nuovo questo dispositivo: le modifiche fatte qui restano e si caricano dopo.',
			'impostazioni.syncRegenerate' => 'Rigenera la chiave',
			'impostazioni.syncRegenerateSubtitle' => 'Gli altri dispositivi andranno abbinati di nuovo',
			'impostazioni.syncRegenerateTitle' => 'Rigenerare la chiave di sincronizzazione?',
			'impostazioni.syncRegenerateMessage' => 'Postino crea una chiave nuova e cifra con quella le Impostazioni nello spazio. Gli altri dispositivi dovranno essere abbinati di nuovo.',
			'impostazioni.syncRegenerateNote' => 'Se le Impostazioni nello spazio si leggono, prima vengono unite a quelle di questo dispositivo. Se non si leggono (chiave persa o file danneggiato), vengono sostituite da quelle di questo dispositivo: quello che c\'era nello spazio e non è qui va perso.',
			'impostazioni.syncRegenerateConfirm' => 'Rigenera',
			'impostazioni.syncRegenerateCancel' => 'Annulla',
			'impostazioni.fileSection' => 'Esporta e importa',
			'impostazioni.fileExport' => 'Esporta Impostazioni…',
			'impostazioni.fileExportSubtitle' => 'Salva le Impostazioni di Postino in un file',
			'impostazioni.fileImport' => 'Importa Impostazioni…',
			'impostazioni.fileImportSubtitle' => 'Unisce un file esportato alle Impostazioni di questo dispositivo',
			'impostazioni.fileBody' => 'Il file non è cifrato: contiene gli indirizzi degli Account e le Etichette automatiche, mai password o accessi. Dopo l\'importazione gli Account nuovi vanno ricollegati.',
			'impostazioni.fileExported' => 'Impostazioni esportate',
			'impostazioni.fileExportFailed' => 'Esportazione non riuscita. Riprova.',
			'impostazioni.fileImported' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, zero: 'Nessuna voce da importare: le Impostazioni qui sono già aggiornate', one: 'Importata ${n} voce', other: 'Importate ${n} voci', ), 
			'impostazioni.fileImportFailed' => 'Importazione non riuscita',
			'impostazioni.fileImportFailedBody' => 'Il file non è leggibile o non contiene Impostazioni di Postino. Le Impostazioni di questo dispositivo non sono cambiate.',
			'impostazioni.deletesCopiedCode' => 'Elimina il messaggio dopo la copia del codice',
			'impostazioni.deletesCopiedCodeBody' => 'Quando copi un codice di accesso, il suo messaggio va nel Cestino. Spento, il messaggio resta.',
			'bucket.title' => 'Object storage S3',
			'bucket.body' => 'Serve un bucket privato, con chiavi che aprono solo quello. Con Cloudflare R2 crea un token «Object Read & Write» limitato al bucket.',
			'bucket.endpoint' => 'Endpoint',
			'bucket.endpointHelper' => 'Per esempio https://<account>.r2.cloudflarestorage.com',
			'bucket.name' => 'Bucket',
			'bucket.accessKeyId' => 'Access Key ID',
			'bucket.secretAccessKey' => 'Secret Access Key',
			'bucket.showSecret' => 'Mostra la chiave',
			'bucket.hideSecret' => 'Nascondi la chiave',
			'bucket.advanced' => 'Avanzate',
			'bucket.region' => 'Regione',
			'bucket.regionHelper' => 'Con Cloudflare R2 lascia auto.',
			'bucket.connect' => 'Prova e collega',
			'bucket.connecting' => 'Prova del bucket in corso…',
			'bucket.cancel' => 'Annulla',
			'bucket.invalidEndpoint' => 'Scrivi l\'indirizzo del servizio, senza altro dopo il nome del bucket.',
			'bucket.insecureEndpoint' => 'Serve un indirizzo https://: Postino non usa connessioni in chiaro.',
			'bucket.otherBucket' => 'L\'indirizzo finisce con un bucket diverso da quello scritto sotto.',
			'bucket.invalidName' => 'Scrivi il nome del bucket: da 3 a 63 lettere, cifre, punti e trattini.',
			'bucket.invalidRegion' => 'Scrivi la regione, per esempio auto o eu-west-1.',
			'bucket.invalidKey' => 'Incolla la chiave per intero, senza spazi.',
			'bucket.wrongKeys' => 'Il servizio non accetta queste chiavi. Controlla Access Key ID e Secret Access Key.',
			'bucket.missing' => 'Questo bucket non esiste. Controlla il nome e l\'endpoint.',
			'bucket.denied' => 'Queste chiavi non possono leggere e scrivere nel bucket. Con Cloudflare R2 serve un token «Object Read & Write» che comprenda questo bucket.',
			'bucket.wrongRegion' => 'La regione non è quella del bucket. Correggila in «Avanzate».',
			'bucket.clock' => 'L\'ora di questo dispositivo è sbagliata, quindi il servizio rifiuta le richieste. Correggila nelle impostazioni di sistema, poi riprova.',
			'bucket.unconditional' => 'Questo servizio non impedisce a due dispositivi di sovrascriversi a vicenda: Postino non può usarlo.',
			'bucket.unreachable' => 'L\'endpoint non risponde. Controlla l\'indirizzo e la rete, poi riprova.',
			'bucket.failed' => 'La prova del bucket non è riuscita. Controlla che l\'endpoint sia quello dell\'API S3, poi riprova.',
			'segnalazione.action' => 'Segnala un problema',
			'segnalazione.subject' => 'Problema in Postino',
			'segnalazione.intro' => 'Descrivi qui cosa è andato storto. Sotto trovi il log degli errori di Postino: senza password né token, rileggilo prima di inviare.',
			'segnalazione.crashTitle' => 'Postino si è chiuso in modo imprevisto',
			'segnalazione.crashBody' => 'Vuoi segnalare il problema? Si apre una bozza con il log degli errori: la rileggi e decidi tu se inviarla.',
			'segnalazione.crashConfirm' => 'Segnala',
			'segnalazione.crashDismiss' => 'Non ora',
			'tray.open' => 'Apri Postino',
			'tray.quit' => 'Esci',
			'selettoreEtichette.button' => 'Etichette',
			'selettoreEtichette.menuItem' => 'Etichette…',
			'selettoreEtichette.close' => 'Chiudi le Etichette',
			'selettoreEtichette.search' => 'Cerca o crea un\'Etichetta',
			'selettoreEtichette.nestHelp' => 'Usa «/» per annidarla, es. Progetti/Postino.',
			'selettoreEtichette.create' => ({required Object name}) => 'Crea «${name}»',
			'selettoreEtichette.selected' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, zero: 'Etichette, nessuna selezionata', one: 'Etichette, ${n} selezionata', other: 'Etichette, ${n} selezionate', ), 
			'selettoreEtichette.empty' => 'Nessuna Etichetta',
			'selettoreEtichette.removed' => ({required Object name}) => 'Etichetta «${name}» tolta',
			'selettoreEtichette.undo' => 'Annulla',
			'selettoreEtichette.remove' => ({required Object name}) => 'Togli Etichetta ${name}',
			'selettoreEtichette.errorEmpty' => 'Scrivi un nome per l\'Etichetta.',
			'selettoreEtichette.errorEmptyLevel' => 'Ogni livello ha bisogno di un nome: niente «/» all\'inizio, alla fine o doppie.',
			'selettoreEtichette.errorDuplicate' => 'Esiste già un\'Etichetta con questo nome.',
			'notificheEtichette.title' => 'Notifiche',
			'notificheEtichette.page' => ({required Object account}) => 'Impostazioni · ${account}',
			'notificheEtichette.intro' => 'Scegli per quali Etichette ricevere una notifica quando arriva posta nuova su questo dispositivo.',
			'notificheEtichette.labels' => 'Etichette',
			'notificheEtichette.spam' => 'Spam',
			'notificheEtichette.semantics' => ({required Object label, required Object account}) => '${label}, ${account}',
			'etichetteAutomatiche.title' => 'Etichette automatiche',
			'etichetteAutomatiche.page' => ({required Object account}) => 'Impostazioni · ${account}',
			'etichetteAutomatiche.intro' => 'Un modello che gira sul tuo dispositivo assegna le Etichette alle email in arrivo.\nVale solo per le email nuove arrivate dopo l\'attivazione.\nOgni email riceve al massimo un\'Etichetta, e quelle che ne hanno già una vengono saltate.\nL\'Etichetta viene scritta su Gmail.',
			'etichetteAutomatiche.labels' => 'Etichette',
			'etichetteAutomatiche.empty' => 'Nessuna Etichetta: creane una per iniziare.',
			'etichetteAutomatiche.automatic' => 'Automatica',
			'etichetteAutomatiche.description' => 'Descrizione (facoltativa)',
			'etichetteAutomatiche.descriptionHelp' => 'Descrivi che email ci vanno, es. fatture e ricevute dei fornitori',
			'etichetteAutomatiche.descriptionSaved' => 'Descrizione salvata',
			'etichetteAutomatiche.create' => 'Crea Etichetta',
			'etichetteAutomatiche.createTitle' => 'Crea Etichetta',
			'etichetteAutomatiche.createName' => 'Nome dell\'Etichetta',
			'etichetteAutomatiche.createHelp' => 'Usa «/» per annidarla, es. Progetti/Postino.',
			'etichetteAutomatiche.createAction' => 'Crea',
			'etichetteAutomatiche.createCancel' => 'Annulla',
			'etichetteAutomatiche.createFailed' => 'Non è stato possibile creare l\'Etichetta. Controlla la connessione e riprova.',
			'etichetteAutomatiche.errorEmpty' => 'Scrivi un nome per l\'Etichetta.',
			'etichetteAutomatiche.errorEmptyLevel' => 'Ogni livello ha bisogno di un nome: niente «/» all\'inizio, alla fine o doppie.',
			'etichetteAutomatiche.errorDuplicate' => 'Esiste già un\'Etichetta con questo nome.',
			'etichetteAutomatiche.model.preparing' => 'Preparazione del modello',
			'etichetteAutomatiche.model.waitingTitle' => 'In attesa del Wi-Fi',
			'etichetteAutomatiche.model.waitingBody' => ({required Object size}) => 'Il modello (${size}) si scarica quando sei in Wi-Fi.',
			'etichetteAutomatiche.model.downloadNow' => 'Scarica ora',
			'etichetteAutomatiche.model.downloading' => 'Download del modello',
			'etichetteAutomatiche.model.progress' => ({required Object received, required Object total, required Object percent}) => '${received} di ${total} · ${percent}%',
			'etichetteAutomatiche.model.failedTitle' => 'Download del modello non riuscito',
			'etichetteAutomatiche.model.failedOffline' => 'Connessione interrotta.',
			'etichetteAutomatiche.model.failedOther' => 'Errore imprevisto.',
			'etichetteAutomatiche.model.retry' => 'Riprova',
			'etichetteAutomatiche.model.ready' => 'Modello pronto',
			'etichetteAutomatiche.model.readyBody' => 'Le email nuove ricevono le Etichette automatiche.',
			'etichetteAutomatiche.model.readySnackbar' => 'Etichette automatiche pronte',
			'etichetteAutomatiche.model.dismiss' => 'Ok',
			'etichetteAutomatiche.model.confirmTitle' => ({required Object size}) => 'Scaricare ${size} su rete cellulare?',
			'etichetteAutomatiche.model.confirmWait' => 'Aspetta il Wi-Fi',
			'notifiche.channel' => 'Posta nuova',
			'notifiche.open' => 'Apri',
			'notifiche.permissionTitle' => 'Notifiche della posta nuova',
			'notifiche.permissionBody' => 'Postino ti avvisa quando arriva un messaggio, con mittente, oggetto e anteprima. Il sistema ti chiederà il permesso.',
			'notifiche.permissionAllow' => 'Continua',
			'notifiche.permissionLater' => 'Non ora',
			'notifiche.newMessages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} nuovo messaggio', other: '${n} nuovi messaggi', ), 
			'notifiche.listeningChannel' => 'Postino in ascolto',
			'notifiche.listeningTitle' => 'Postino in ascolto',
			'notifiche.listeningText' => 'La posta nuova arriva in tempo reale. Tocca per aprire la Posta unificata.',
			'cerca.open' => 'Cerca',
			'cerca.title' => 'Cerca',
			'cerca.field' => 'Cerca nella posta',
			'cerca.fieldTrash' => 'Cerca nel Cestino',
			'cerca.scopeAll' => 'Tutti gli Account',
			'cerca.idleTitle' => 'Cerca nella posta',
			'cerca.idleBody' => 'Scrivi una parola, o usa da:, a: e oggetto: per mittente, destinatari e oggetto. Le virgolette cercano una frase. Restringi con è:nonletto, è:stella, ha:allegato, dopo:2026-01-31, prima:2026-02-28 e account:nome.',
			'cerca.emptyTitle' => 'Nessun risultato',
			'cerca.emptyBody' => 'Prova con altre parole o con l\'inizio di una parola.',
			'cerca.results' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} risultato', other: '${n} risultati', ), 
			'cerca.provider.searching' => ({required Object name}) => 'Cerco anche su ${name}…',
			'cerca.provider.unreachable' => ({required Object name}) => 'Risultati solo locali: ${name} non è raggiungibile',
			'cerca.provider.capped' => ({required Object n, required Object name}) => 'Mostrati i primi ${n} risultati di ${name}',
			'cerca.provider.retry' => 'Premi Invio nel campo per riprovare.',
			'cerca.provider.more' => 'Mostra altri',
			'cerca.provider.reconnect' => 'Va ricollegato: accedi di nuovo dall\'avviso nella lista della posta.',
			'cerca.provider.later' => 'Il Provider ha chiesto una pausa: riprova tra qualche minuto.',
			'conflitti.bannerTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: '${n} conflitto', other: '${n} conflitti', ), 
			'conflitti.bannerMessage' => 'Hai cambiato dei messaggi offline e nel frattempo sono cambiati anche altrove.',
			'conflitti.open' => 'Vedi',
			'conflitti.title' => 'Conflitti',
			'conflitti.emptyTitle' => 'Nessun conflitto',
			'conflitti.emptyBody' => 'Quando un messaggio cambia in due posti, lo trovi qui.',
			'conflitti.keepMine' => 'La tua',
			'conflitti.keepProvider' => 'Del Provider',
			'conflitti.mine' => ({required Object value}) => 'La tua: ${value}',
			'conflitti.provider' => ({required Object value}) => 'Provider: ${value}',
			'conflitti.sign' => 'In conflitto',
			'conflitti.signFor' => ({required Object sender, required Object time}) => 'In conflitto: ${sender}, ${time}',
			'conflitti.signMessage' => 'Questo messaggio è cambiato anche altrove. Qui vedi la tua versione.',
			'conflitti.account' => ({required Object name}) => 'account ${name}',
			'conflitti.noSubject' => '(senza oggetto)',
			'conflitti.draft' => 'Bozza',
			'conflitti.draftMine' => ({required Object subject, required Object body}) => 'La tua versione: oggetto ${subject}, testo ${body}',
			'conflitti.draftProvider' => ({required Object subject, required Object body}) => 'Versione del Provider: oggetto ${subject}, testo ${body}',
			'conflitti.values.read' => 'letto',
			'conflitti.values.unread' => 'da leggere',
			'conflitti.values.starred' => 'con Stella',
			'conflitti.values.unstarred' => 'senza Stella',
			'conflitti.values.inbox' => 'in posta in arrivo',
			'conflitti.values.archive' => 'archiviato',
			'conflitti.values.trash' => 'nel Cestino',
			'conflitti.values.labeled' => ({required Object name}) => 'con l\'etichetta ${name}',
			_ => null,
		} ?? switch (path) {
			'conflitti.values.unlabeled' => ({required Object name}) => 'senza l\'etichetta ${name}',
			'conflitti.values.snoozed' => 'posticipato',
			'azioni.archive' => 'Archivia',
			'azioni.delete' => 'Elimina',
			'azioni.restore' => 'Ripristina',
			'azioni.star' => 'Aggiungi Stella',
			'azioni.unstar' => 'Togli Stella',
			'azioni.markRead' => 'Segna come letto',
			'azioni.markUnread' => 'Segna come non letto',
			'azioni.archived' => 'Conversazione archiviata',
			'azioni.deleted' => 'Conversazione spostata nel Cestino',
			'azioni.restored' => 'Conversazione ripristinata',
			'azioni.labelApplied' => ({required Object name}) => 'Etichetta «${name}» applicata',
			'azioni.undo' => 'Annulla',
			'azioni.more' => 'Altre azioni',
			'azioni.applyLabel' => 'Applica Etichetta',
			'azioni.shiftKey' => 'Maiusc',
			'azioni.snooze' => 'Posticipa',
			'azioni.snoozeChange' => 'Cambia momento',
			'azioni.snoozeTomorrow' => 'Posticipa a domani',
			'azioni.cancel' => 'Annulla',
			'azioni.dismiss' => 'Chiudi',
			'azioni.deletePermanently' => 'Elimina definitivamente',
			'azioni.deletedPermanently' => 'Conversazione eliminata definitivamente',
			'azioni.deletePermanentlyTitle' => 'Eliminare definitivamente questa Conversazione?',
			'azioni.deletePermanentlyBody' => 'I suoi messaggi nel Cestino spariscono anche dal Provider. Non si può annullare.',
			'svuotaCestino.action' => 'Svuota Cestino',
			'svuotaCestino.title' => ({required Object account}) => 'Svuotare il Cestino di ${account}?',
			'svuotaCestino.body' => 'Tutti i messaggi nel Cestino vengono eliminati per sempre, anche quelli più vecchi che Postino non mostra. Non si può annullare.',
			'svuotaCestino.confirm' => 'Svuota',
			'svuotaCestino.running' => 'Svuotamento del Cestino in corso…',
			'svuotaCestino.done' => 'Cestino svuotato',
			'svuotaCestino.interrupted' => 'Il Cestino non è del tutto vuoto. Riprova.',
			'svuotaCestino.offline' => 'Serve la connessione per svuotare il Cestino.',
			'scorrimento.title' => 'Azioni per scorrimento',
			'scorrimento.intro' => 'Scorrendo una riga della lista, o una scheda dello smistamento, si esegue un\'Azione. La scelta vale per tutti gli Account.',
			'scorrimento.left' => 'Scorrimento a sinistra',
			'scorrimento.right' => 'Scorrimento a destra',
			'scorrimento.up' => 'Scorrimento in alto (solo nello smistamento)',
			'scorrimento.down' => 'Scorrimento in basso (solo nello smistamento)',
			'scorrimento.markRead' => 'Segna come letto/non letto',
			'scorrimento.star' => 'Stella',
			'passwordForm.icloudTitle' => 'Collega iCloud',
			'passwordForm.imapTitle' => 'Collega un Account IMAP',
			'passwordForm.reconnectTitle' => 'Ricollega l\'Account',
			'passwordForm.address' => 'Indirizzo email',
			'passwordForm.password' => 'Password',
			'passwordForm.appPassword' => 'Password per app',
			'passwordForm.icloudHelp' => 'iCloud chiede una password per app, non la password del tuo Apple Account.',
			'passwordForm.appleLink' => 'Come creare una password per app',
			'passwordForm.manual' => 'Impostazione manuale dei server',
			'passwordForm.imapServer' => 'Server IMAP (posta in arrivo)',
			'passwordForm.smtpServer' => 'Server SMTP (posta in uscita)',
			'passwordForm.host' => 'Host',
			'passwordForm.port' => 'Porta',
			'passwordForm.ssl' => 'SSL/TLS',
			'passwordForm.starttls' => 'STARTTLS',
			'passwordForm.connect' => 'Collega',
			'passwordForm.cancel' => 'Annulla',
			'passwordForm.connecting' => 'Verifica della connessione in corso',
			'passwordForm.invalidAddress' => 'Scrivi un indirizzo email completo.',
			'passwordForm.emptyPassword' => 'Scrivi la password.',
			'passwordForm.invalidHost' => 'Scrivi l\'host del server.',
			'passwordForm.invalidPort' => 'Scrivi una porta tra 1 e 65535.',
			'passwordForm.authRejected' => 'Il server ha rifiutato indirizzo o password.',
			'passwordForm.serverNotFound' => 'Non ho trovato i server di questo indirizzo: inseriscili qui sotto.',
			'passwordForm.unreachable' => 'Server non raggiungibile: controlla la connessione, l\'host e la porta.',
			'passwordForm.alreadyConnected' => 'Questo Account è già collegato.',
			'passwordForm.useGmail' => 'Per un indirizzo Gmail usa «Collega Gmail».',
			'passwordForm.useMicrosoft' => 'Per un indirizzo Outlook.com, Hotmail, Live, MSN o di un account di lavoro o scuola Microsoft 365 usa «Collega Outlook».',
			'accounts.section' => 'Account',
			'accounts.add' => 'Aggiungi Account',
			'accounts.gmail' => 'Gmail',
			'accounts.icloud' => 'iCloud',
			'accounts.imap' => 'IMAP',
			'accounts.microsoft' => 'Microsoft',
			'accounts.remove' => ({required Object address}) => 'Rimuovi l\'Account ${address}',
			'accounts.removeTitle' => ({required Object name}) => 'Rimuovere l\'Account ${name}?',
			'accounts.removeMessage' => 'Le email scaricate su questo dispositivo vengono eliminate; sul server restano come sono.',
			'accounts.removeNote' => 'Le modifiche non ancora inviate al server vanno perse.',
			'accounts.removeGmailNote' => 'Postino resta tra le app autorizzate del tuo account Google: puoi toglierlo dalle impostazioni dell\'account Google.',
			'accounts.removeSpaceNote' => 'La sincronizzazione resta attiva su Google Drive e conserva su questo dispositivo anche il permesso per questa posta. Per toglierlo, in «Sincronizza su…» scegli di nuovo Google Drive: Postino chiederà solo il permesso di Drive.',
			'accounts.removeSyncedNote' => 'L\'Account e il suo accesso vengono rimossi da tutti i dispositivi abbinati.',
			'accounts.removeConfirm' => 'Rimuovi',
			'accounts.removeCancel' => 'Annulla',
			'posticipa.label' => 'Posticipati',
			'posticipa.emptyTitle' => 'Nessuna Conversazione posticipata',
			'posticipa.emptyBody' => 'Quando ne posticipi una, aspetta qui fino al suo momento.',
			'posticipa.title' => 'Posticipa fino a…',
			'posticipa.close' => 'Chiudi senza posticipare',
			'posticipa.tonight' => 'Stasera',
			'posticipa.tomorrowNight' => 'Domani sera',
			'posticipa.tomorrow' => 'Domani',
			'posticipa.monday' => 'Lunedì',
			'posticipa.pick' => 'Scegli data…',
			'posticipa.pickTitle' => 'Scegli data e ora',
			'posticipa.confirm' => 'Posticipa',
			'posticipa.cancel' => 'Annulla',
			'posticipa.past' => 'Questo momento è già passato: scegline uno futuro.',
			'posticipa.noMessageId' => 'Non puoi posticipare questo messaggio: non ha un identificativo, quindi Postino non potrebbe riportarlo.',
			'posticipa.notInInbox' => 'Puoi posticipare solo una Conversazione che è nella posta in arrivo.',
			'posticipa.today' => ({required Object time}) => 'oggi alle ${time}',
			'posticipa.tomorrowAt' => ({required Object time}) => 'domani alle ${time}',
			'posticipa.dayAt' => ({required Object day, required Object time}) => '${day} alle ${time}',
			'posticipa.done' => ({required Object when}) => 'Posticipata a ${when}',
			'posticipa.until' => ({required Object when}) => 'Torna ${when}',
			'posticipa.returned' => 'Posticipata',
			'posticipa.settingsTitle' => 'Orari di Posticipa',
			'posticipa.settingsIntro' => 'Quando torna una Conversazione posticipata. Gli orari valgono per tutti gli Account, anche per il pulsante della notifica. Quelle già posticipate tengono il loro momento.',
			'posticipa.morning' => 'Mattina',
			'posticipa.morningUse' => ({required Object time}) => '${time} · Domani e Lunedì',
			'posticipa.evening' => 'Sera',
			'posticipa.eveningUse' => ({required Object time}) => '${time} · Stasera e Domani sera',
			'posticipa.dismiss' => 'Chiudi',
			'regole.title' => 'Regole',
			'regole.page' => ({required Object account, required Object provider}) => '${account} · ${provider}',
			'regole.intro' => 'Sono filtri di Gmail: funzionano anche a dispositivi spenti e la webmail vede lo stesso.',
			'regole.listTitle' => ({required Object account}) => 'Regole di ${account}',
			'regole.empty' => 'Nessuna Regola: creane una per iniziare.',
			'regole.loading' => 'Lettura delle Regole',
			'regole.webTitle' => ({required Object webmail}) => 'Modificabili solo in ${webmail}',
			'regole.webHint' => ({required Object webmail}) => 'Modificabile solo in ${webmail}: si apre nel browser',
			'regole.create' => 'Nuova Regola',
			'regole.edit' => 'Modifica Regola',
			'regole.offlineTitle' => 'Sei offline',
			'regole.offlineBody' => ({required Object webmail}) => 'Vedi l\'ultimo elenco. Per modificare le Regole serve la rete; su ${webmail} continuano a funzionare.',
			'regole.offlineEmptyBody' => ({required Object webmail}) => 'Per leggere e modificare le Regole serve la rete; su ${webmail} continuano a funzionare.',
			'regole.loadFailedTitle' => 'Elenco non aggiornato',
			'regole.loadFailedBody' => ({required Object reason}) => 'Vedi l\'ultimo elenco, in sola lettura. ${reason}',
			'regole.retry' => 'Riprova',
			'regole.oldKeptTitle' => 'La Regola di prima può esserci ancora',
			'regole.oldKeptBody' => 'La Regola modificata è attiva, ma Gmail non ha confermato di aver cancellato quella di prima. Se è ancora nell\'elenco, aprila ed eliminala.',
			'regole.mailFailedTitle' => 'Posta già arrivata non completata',
			'regole.mailFailedBody' => 'La Regola è salvata e vale per i messaggi nuovi. Le Azioni non sono arrivate a tutta la posta già arrivata.',
			'regole.gone' => 'Questa Regola non c\'è più.',
			'regole.when' => 'Quando arriva un messaggio',
			'regole.whenBody' => 'Valgono tutte le condizioni che compili.',
			'regole.from' => 'Da',
			'regole.fromHelp' => 'nome@dominio.it o @dominio.it',
			'regole.to' => 'A',
			'regole.toHelp' => 'uno dei tuoi indirizzi',
			'regole.subject' => 'Oggetto contiene',
			'regole.subjectHelp' => 'parole nell\'oggetto',
			'regole.hasAttachment' => 'Ha allegato',
			'regole.then' => 'Allora',
			'regole.applyLabel' => 'Applica Etichetta',
			'regole.noLabel' => 'Nessuna',
			'regole.chooseLabel' => 'Scegli l\'Etichetta',
			'regole.createLabel' => 'Crea Etichetta',
			'regole.unknownLabel' => 'eliminata',
			'regole.archive' => 'Archivia',
			'regole.star' => 'Stella',
			'regole.markRead' => 'Segna come letto',
			'regole.delete' => 'Elimina',
			'regole.deleteBody' => ({required Object account}) => 'I messaggi vanno nel Cestino di ${account}. Esclude le altre Azioni.',
			'regole.existing' => 'Posta già arrivata',
			'regole.existingSwitch' => 'Applica anche alla posta in arrivo',
			'regole.existingBody' => 'Una volta sola, quando salvi. Prima vedi quanti messaggi sono.',
			'regole.note' => 'Diventa un filtro di Gmail: funziona anche a dispositivi spenti. La prima volta Google chiede il permesso di modificare i filtri.',
			'regole.cancel' => 'Annulla',
			'regole.save' => 'Salva Regola',
			'regole.saving' => 'Salvataggio della Regola',
			'regole.deleting' => 'Eliminazione della Regola',
			'regole.counting' => 'Conteggio dei messaggi',
			'regole.errorAddress' => 'Scrivi un solo indirizzo o dominio.',
			'regole.errorSubject' => 'Scrivi solo parole: niente virgolette, parentesi, OR, AND o un meno davanti a una parola.',
			'regole.errorNoCondition' => 'Compila almeno una condizione.',
			'regole.errorNoAction' => 'Scegli almeno un\'Azione.',
			'regole.errorDuplicate' => 'C\'è già una Regola uguale.',
			'regole.failedTitle' => 'Regola non salvata',
			'regole.deleteFailedTitle' => 'Regola non eliminata',
			'regole.failedDenied' => ({required Object company, required Object webmail}) => '${company} non ha dato il permesso di modificare le Regole di ${webmail}. Riprova e consenti l\'accesso.',
			'regole.failedCancelled' => ({required Object company}) => 'Il consenso di ${company} non è stato completato.',
			'regole.failedWrongAccount' => ({required Object company, required Object address}) => 'Hai scelto un altro account ${company}: serve ${address}.',
			'regole.failedOffline' => 'Serve la rete. Controlla la connessione e riprova.',
			'regole.failedUnsure' => ({required Object webmail}) => '${webmail} non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l\'elenco.',
			'regole.failedAuth' => ({required Object webmail}) => '${webmail} non accetta più l\'accesso: ricollega l\'Account.',
			'regole.failedOther' => ({required Object webmail, required Object reason}) => '${webmail} non ha accettato la richiesta. Motivo: ${reason}',
			'regole.discardTitle' => 'Scartare le modifiche?',
			'regole.discardBody' => 'Le modifiche a questa Regola non sono salvate.',
			'regole.discard' => 'Scarta',
			'regole.keepEditing' => 'Continua a modificare',
			'regole.remove' => 'Elimina Regola',
			'regole.removeTitle' => 'Eliminare questa Regola?',
			'regole.removeBody' => 'I messaggi nuovi non la seguono più. Quelli già arrivati restano come sono.',
			'regole.removeConfirm' => 'Elimina',
			'regole.applyTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('it'))(n, one: 'Applicare a ${n} messaggio?', other: 'Applicare a ${n} messaggi?', ), 
			'regole.applyBody' => ({required Object account, required Object actions}) => 'Nella posta in arrivo di ${account}: ${actions}. Non c\'è «Annulla».',
			'regole.applyConfirm' => ({required Object n}) => 'Applica a ${n}',
			'regole.applyOnlyNew' => 'Solo i nuovi',
			'regole.introOutlook' => 'Sono regole di Outlook: funzionano anche a dispositivi spenti e la webmail vede lo stesso.',
			'regole.consentTitle' => 'Serve un permesso di Microsoft',
			'regole.consentBody' => 'Outlook chiede un permesso anche per leggere le Regole. «Consenti» apre il browser: Postino usa il permesso solo per le Regole.',
			'regole.consentAction' => 'Consenti',
			'regole.disabled' => 'Disattivata',
			'regole.noteOutlook' => 'Diventa una regola di Outlook: funziona anche a dispositivi spenti.',
			'regole.starOutlook' => 'La mette Postino quando sincronizza. Fino ad allora su Outlook vedi la categoria «Postino: Stella».',
			'regole.folderOutlook' => 'Su Outlook l\'Etichetta è una cartella e sposta già il messaggio: scegli o l\'Etichetta o «Archivia».',
			'regole.stopsTitle' => 'Una regola precedente interrompe le altre',
			'regole.stopsBody' => 'In Outlook una regola attiva ferma quelle che vengono dopo: questa potrebbe non agire sugli stessi messaggi.',
			'regole.failedGone' => ({required Object webmail}) => 'Qualcuno ha cambiato o eliminato questa Regola in ${webmail}. Torna all\'elenco e riaprila.',
			'regole.failedScopeOutlook' => 'Manca il permesso di Microsoft per le Regole. Torna all\'elenco e scegli «Consenti».',
			'regole.failedAdmin' => 'La tua organizzazione richiede l\'approvazione di un amministratore per le Regole. Chiedi all\'amministratore di approvare Postino, poi riprova.',
			'regole.introSieve' => 'Le esegue il server della tua posta: funzionano anche a dispositivi spenti.',
			'regole.noteSieve' => 'La esegue il server della tua posta: funziona anche a dispositivi spenti.',
			'regole.folderSieve' => 'In questo Account l\'Etichetta è una cartella e sposta già il messaggio: scegli o l\'Etichetta o «Archivia».',
			'regole.offlineBodySieve' => 'Vedi l\'ultimo elenco. Per modificare le Regole serve la rete.',
			'regole.offlineEmptyBodySieve' => 'Per leggere e modificare le Regole serve la rete.',
			'regole.failedAuthSieve' => 'Il server della posta non accetta più l\'accesso: ricollega l\'Account.',
			'regole.failedUnsureSieve' => 'Il server non ha risposto: la Regola potrebbe essere già attiva. Quando torna la rete, controlla l\'elenco.',
			'regole.failedGoneSieve' => 'Qualcuno ha cambiato o eliminato questa Regola sul server. Torna all\'elenco e riaprila.',
			'regole.failedOtherSieve' => ({required Object reason}) => 'Il server non ha accettato la richiesta. Motivo: ${reason}',
			'regole.failedConfirm' => 'Il server esegue le Regole di Postino solo dopo la tua conferma. Salva di nuovo la Regola e conferma.',
			'regole.elsewhereTitle' => 'Fatte altrove',
			'regole.elsewhereRule' => 'Altre regole sul server',
			'regole.elsewhereBody' => 'Scritte con un altro programma, per esempio la webmail. Postino non le interpreta, non le modifica e non le elimina.',
			'regole.unsupportedCondition' => 'Il server della posta non supporta questa condizione.',
			'regole.unsupportedAction' => 'Il server della posta non supporta questa Azione.',
			'regole.errorUnsupportedCondition' => 'Il server della posta non supporta una condizione che hai scelto: toglila.',
			'regole.errorUnsupportedAction' => 'Il server della posta non supporta un\'Azione che hai scelto: toglila.',
			'regole.confirmTitle' => 'Cambiare lo script attivo sul server?',
			'regole.confirmBody' => 'Sul server è già attivo uno script che non è di Postino. Postino vi aggiunge solo il richiamo (include) al proprio script «postino», dove stanno le Regole: il resto del testo non cambia. Le Regole di Postino agiscono prima delle regole che ci sono già.',
			'regole.confirmSave' => 'Aggiungi e salva',
			'regole.confirmActivate' => 'Aggiungi il richiamo',
			'regole.restartTitle' => 'Riattivare le Regole di Postino?',
			'regole.restartBody' => 'Sul server non è attivo nessuno script. Con questa Regola ripartono anche le altre Regole di Postino.',
			'regole.restartSave' => 'Riattiva e salva',
			'regole.offTitle' => 'Le Regole di Postino non sono attive',
			'regole.offBodyElsewhere' => 'Il server esegue un altro script, che non richiama quello di Postino: i messaggi nuovi non seguono le tue Regole.',
			'regole.offBody' => 'Sul server non è attivo nessuno script: i messaggi nuovi non seguono le tue Regole.',
			'regole.offAction' => 'Riattiva',
			'regole.activating' => 'Riattivazione delle Regole',
			'regole.activateFailedTitle' => 'Regole non riattivate',
			'regole.activateChanged' => 'Nel frattempo lo script attivo sul server è cambiato: scegli di nuovo «Riattiva».',
			'regole.blockedTitle' => 'Non puoi creare Regole in questo Account',
			'regole.blockedIdle' => 'I messaggi nuovi non seguono le tue Regole, e non puoi crearne altre.',
			'regole.blockedNoInclude' => 'Il server esegue un solo script alla volta, e quello attivo non è di Postino. Per usare le Regole di Postino, disattiva quello script nel programma che lo ha scritto, per esempio la webmail.',
			'regole.blockedUnreadable' => 'Sul server è attivo uno script che non è di Postino e che Postino non sa leggere, quindi non vi aggiunge il richiamo alle proprie Regole. Per usarle, correggi o disattiva quello script nel programma che lo ha scritto, per esempio la webmail.',
			'regole.unreadableTitle' => 'Lo script di Postino è stato cambiato altrove',
			'regole.unreadableBody' => 'Postino non lo sa più leggere e non lo sovrascrive: da qui non puoi creare né modificare Regole. Per ricominciare, elimina lo script «postino» dal programma che lo ha cambiato, per esempio la webmail.',
			'regole.serverFailedTitle' => 'Regole non disponibili',
			'regole.serverMissing' => 'Su questo server non risponde nessun servizio per le Regole (ManageSieve): alcuni Provider non lo offrono. Se il tuo Provider ti indica server e porta, puoi inserirli.',
			'regole.serverNotEncrypted' => 'Il servizio per le Regole non offre una connessione cifrata, quindi Postino non gli manda la password. Se il tuo Provider indica un altro server, puoi inserirlo.',
			'regole.serverUntrusted' => 'Il certificato del servizio per le Regole non è valido per questo server, quindi Postino non gli manda la password. Chiedi al tuo Provider il nome giusto del server e inseriscilo.',
			'regole.serverReferred' => 'Il servizio per le Regole rimanda a un altro server, e Postino non gli manda la password da solo. Chiedi al tuo Provider quale server usare e inseriscilo.',
			'regole.serverLogin' => 'Il servizio per le Regole non accetta l\'accesso, anche se la posta funziona. Chiedi al tuo Provider se le Regole sono attive per la tua casella.',
			'regole.serverTitle' => 'Server delle Regole',
			'regole.serverAutomatic' => ({required Object port}) => 'Quello della posta, porta ${port}',
			'regole.serverByHand' => ({required Object host, required Object port}) => '${host}, porta ${port}',
			'regole.serverRow' => 'Server e porta',
			'regole.serverEnter' => 'Inserisci il server',
			'regole.serverHelp' => ({required Object port}) => 'Postino cerca il servizio per le Regole (ManageSieve) sul server della posta, porta ${port}. Se il tuo Provider ne indica un altro, scrivilo qui: riceverà la password dell\'Account, sempre su una connessione cifrata. Vale solo su questo dispositivo.',
			'regole.serverReset' => 'Usa quello della posta',
			'regole.serverSave' => 'Salva server',
			'regole.trait.from' => ({required Object value}) => 'da: ${value}',
			'regole.trait.to' => ({required Object value}) => 'a: ${value}',
			'regole.trait.subject' => ({required Object value}) => 'oggetto contiene «${value}»',
			'regole.trait.hasAttachment' => 'ha allegato',
			'regole.trait.words' => ({required Object value}) => 'contiene le parole «${value}»',
			'regole.trait.withoutWords' => ({required Object value}) => 'non contiene le parole «${value}»',
			'regole.trait.otherCondition' => 'altra condizione',
			'regole.trait.applyLabel' => ({required Object value}) => 'applica Etichetta ${value}',
			'regole.trait.archive' => 'archivia',
			'regole.trait.star' => 'Stella',
			'regole.trait.markRead' => 'segna come letto',
			'regole.trait.delete' => 'elimina',
			'regole.trait.forward' => ({required Object value}) => 'inoltra a ${value}',
			'regole.trait.otherAction' => 'altra Azione',
			'regole.trait.everyMessage' => 'ogni messaggio',
			'codice.title' => 'Codice di accesso',
			'codice.copy' => ({required Object code}) => 'Copia ${code}',
			'codice.copyGeneric' => 'Copia codice',
			'codice.copyAndDelete' => 'Copia ed elimina',
			'codice.copyMenu' => 'Copia il codice di accesso',
			'codice.copyLabel' => ({required Object code}) => 'Copia il codice ${code}',
			'codice.copyAndDeleteLabel' => ({required Object code}) => 'Copia il codice ${code} ed elimina il messaggio',
			'codice.sign' => ({required Object code}) => 'codice di accesso ${code}',
			'codice.copied' => 'Codice copiato.',
			'codice.copiedAndDeleted' => 'Codice copiato, messaggio eliminato.',
			'codice.failed' => 'Il sistema non ha copiato il codice. Il messaggio resta qui.',
			'codice.dismiss' => 'Chiudi',
			_ => null,
		};
	}
}
