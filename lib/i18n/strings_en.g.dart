///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsEn extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEn _root = this; // ignore: unused_field

	@override 
	TranslationsEn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEn(meta: meta ?? this.$meta);

	// Translations
	@override String get appTitle => 'Postino';
	@override String get postaUnificata => 'All inboxes';
	@override String get postaInArrivo => 'Inbox';
	@override String get account => 'Accounts';
	@override String accountCount({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} account',
		other: '${n} accounts',
	);
	@override late final _Translations$sidebar$en sidebar = _Translations$sidebar$en._(_root);
	@override late final _Translations$listWidth$en listWidth = _Translations$listWidth$en._(_root);
	@override String drawerAccount({required Object address}) => 'Account ${address}';
	@override String get cestino => 'Trash';
	@override late final _Translations$onboarding$en onboarding = _Translations$onboarding$en._(_root);
	@override late final _Translations$daRicollegare$en daRicollegare = _Translations$daRicollegare$en._(_root);
	@override late final _Translations$connect$en connect = _Translations$connect$en._(_root);
	@override late final _Translations$aggiornamenti$en aggiornamenti = _Translations$aggiornamenti$en._(_root);
	@override late final _Translations$offline$en offline = _Translations$offline$en._(_root);
	@override late final _Translations$syncStatus$en syncStatus = _Translations$syncStatus$en._(_root);
	@override late final _Translations$list$en list = _Translations$list$en._(_root);
	@override late final _Translations$sezioni$en sezioni = _Translations$sezioni$en._(_root);
	@override late final _Translations$smistamento$en smistamento = _Translations$smistamento$en._(_root);
	@override late final _Translations$conversazione$en conversazione = _Translations$conversazione$en._(_root);
	@override late final _Translations$composizione$en composizione = _Translations$composizione$en._(_root);
	@override late final _Translations$bozze$en bozze = _Translations$bozze$en._(_root);
	@override late final _Translations$inviati$en inviati = _Translations$inviati$en._(_root);
	@override late final _Translations$impostazioni$en impostazioni = _Translations$impostazioni$en._(_root);
	@override late final _Translations$bucket$en bucket = _Translations$bucket$en._(_root);
	@override late final _Translations$segnalazione$en segnalazione = _Translations$segnalazione$en._(_root);
	@override late final _Translations$tray$en tray = _Translations$tray$en._(_root);
	@override late final _Translations$selettoreEtichette$en selettoreEtichette = _Translations$selettoreEtichette$en._(_root);
	@override late final _Translations$notificheEtichette$en notificheEtichette = _Translations$notificheEtichette$en._(_root);
	@override late final _Translations$etichetteAutomatiche$en etichetteAutomatiche = _Translations$etichetteAutomatiche$en._(_root);
	@override late final _Translations$notifiche$en notifiche = _Translations$notifiche$en._(_root);
	@override late final _Translations$cerca$en cerca = _Translations$cerca$en._(_root);
	@override late final _Translations$conflitti$en conflitti = _Translations$conflitti$en._(_root);
	@override late final _Translations$azioni$en azioni = _Translations$azioni$en._(_root);
	@override late final _Translations$svuotaCestino$en svuotaCestino = _Translations$svuotaCestino$en._(_root);
	@override late final _Translations$scorrimento$en scorrimento = _Translations$scorrimento$en._(_root);
	@override late final _Translations$passwordForm$en passwordForm = _Translations$passwordForm$en._(_root);
	@override late final _Translations$accounts$en accounts = _Translations$accounts$en._(_root);
	@override late final _Translations$posticipa$en posticipa = _Translations$posticipa$en._(_root);
	@override late final _Translations$regole$en regole = _Translations$regole$en._(_root);
	@override late final _Translations$codice$en codice = _Translations$codice$en._(_root);
}

// Path: sidebar
class _Translations$sidebar$en extends Translations$sidebar$it {
	_Translations$sidebar$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get close => 'Close the sidebar';
	@override String get open => 'Open the sidebar';
}

// Path: listWidth
class _Translations$listWidth$en extends Translations$listWidth$it {
	_Translations$listWidth$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get label => 'List width';
	@override String value({required Object px}) => '${px} pixels';
	@override String get reset => 'Back to the initial width';
}

// Path: onboarding
class _Translations$onboarding$en extends Translations$onboarding$it {
	_Translations$onboarding$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get body => 'All your mailboxes in one place.';
	@override String get connectGmail => 'Connect Gmail';
	@override String get connectOutlook => 'Connect Outlook';
	@override String get connectIcloud => 'Connect iCloud';
	@override String get connectImap => 'Other IMAP';
	@override String get back => 'Back';
	@override String get resume => 'I already use Postino';
	@override String get resumeTitle => 'Pick up from another device';
	@override String get resumeBody => 'Choose the same space and the same account as on the other device. You\'ll then need its pairing code.\n\nNot sure which? On the other device open Settings › “Sync to…”.\n\nPostino does not ask for access to your mail.';
	@override String get resumeAccounts => 'Getting your accounts…';
	@override String resumePlain({required Object service}) => 'The settings on ${service} come from a version of Postino that is too old. Update Postino on the other device, then try again.';
	@override String resumeNewer({required Object service}) => 'The settings on ${service} come from a newer version of Postino. Update Postino on this device, then try again.';
	@override String resumeDamaged({required Object service}) => 'The settings on ${service} cannot be read: the file is damaged. On a device already paired choose “Regenerate the key”, then try again.';
	@override String get emptyTitle => 'Nothing here';
	@override String emptyBody({required Object service, required Object address}) => 'There are no Postino settings on ${service} for the account ${address}.\n\nYou may use another account, or another space, on the other device.';
	@override String emptyBucketBody({required Object address}) => 'There are no Postino Settings in ${address}.\n\nMaybe the other device uses another bucket, or another space.';
	@override String get emptyRetry => 'Use another account';
	@override String get emptyBucketRetry => 'Use another bucket';
	@override String get emptyOtherSpace => 'Choose another space';
	@override String spaceActive({required Object space}) => 'Sync: ${space}';
	@override String get spaceTitle => 'Sync';
	@override String spaceBody({required Object space}) => 'This device syncs its settings to ${space}. If you disconnect the space, the file stays there for your other devices.';
	@override String get spaceDisconnect => 'Disconnect';
	@override String spaceOtherAccount({required Object address}) => 'You chose another account: this space belongs to ${address}. To change it, disconnect the space, then choose “I already use Postino”.';
}

// Path: daRicollegare
class _Translations$daRicollegare$en extends Translations$daRicollegare$it {
	_Translations$daRicollegare$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String title({required Object name}) => '${name} needs signing in again';
	@override String get message => 'Google no longer accepts the sign-in. Mail stays readable but won\'t update until you sign in.';
	@override String get signIn => 'Sign in';
	@override String get status => 'Needs signing in';
	@override String get microsoftMessage => 'Microsoft no longer accepts the sign-in. Mail stays readable but won\'t update until you sign in.';
	@override String get passwordMessage => 'The server no longer accepts the password. Your mail stays readable but won\'t update until you sign in.';
}

// Path: connect
class _Translations$connect$en extends Translations$connect$it {
	_Translations$connect$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Couldn\'t connect';
	@override String missingSetting({required Object setting}) => '${setting} is missing: start Postino with --dart-define=${setting}=… (see README).';
	@override String get offline => 'No connection: try again when you are online.';
	@override String get missingPermission => 'Gmail access is required: try again and keep the permission to read and manage your mail ticked.';
	@override String get missingPermissionMicrosoft => 'Permission to read and send your mail is required: try again and keep it ticked.';
	@override String wrongAccount({required Object address}) => 'You picked a different account: to reconnect ${address}, pick that account.';
	@override String get failed => 'Something went wrong: try again.';
	@override String get alreadyConnected => 'This Account is already connected.';
	@override String get adminConsent => 'Your organization requires an administrator\'s approval to use Postino.';
	@override String get organizationPolicy => 'Your organization does not allow sign-in from this app or this device.';
}

// Path: aggiornamenti
class _Translations$aggiornamenti$en extends Translations$aggiornamenti$it {
	_Translations$aggiornamenti$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String available({required Object version}) => 'Postino ${version} is available';
	@override String get update => 'Update';
	@override String get dismiss => 'Dismiss';
}

// Path: offline
class _Translations$offline$en extends Translations$offline$it {
	_Translations$offline$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'You\'re offline';
	@override String get message => 'Mail will update when the network is back.';
}

// Path: syncStatus
class _Translations$syncStatus$en extends Translations$syncStatus$it {
	_Translations$syncStatus$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get running => 'Syncing…';
	@override String get now => 'Updated just now';
	@override String minutesAgo({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Updated ${n} minute ago',
		other: 'Updated ${n} minutes ago',
	);
	@override String at({required Object time}) => 'Updated at ${time}';
	@override String on({required Object date}) => 'Updated on ${date}';
	@override String get offline => 'Offline';
	@override String offlineAt({required Object time}) => 'Offline · updated at ${time}';
	@override String offlineOn({required Object date}) => 'Offline · updated on ${date}';
	@override String get failed => 'Couldn\'t update';
	@override String get retry => 'Retry';
	@override String get refresh => 'Refresh mail';
	@override String get done => 'Mail updated';
}

// Path: list
class _Translations$list$en extends Translations$list$it {
	_Translations$list$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get loading => 'Loading messages';
	@override String get emptyTitle => 'Nothing new';
	@override String get emptyBody => 'Messages show up here as they arrive.';
	@override String get yesterday => 'Yesterday';
	@override String get unread => 'Unread';
	@override String get starred => 'starred';
	@override String account({required Object name}) => 'account ${name}';
	@override String messages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} message',
		other: '${n} messages',
	);
}

// Path: sezioni
class _Translations$sezioni$en extends Translations$sezioni$it {
	_Translations$sezioni$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get starred => 'Starred';
	@override String get unread => 'Unread';
	@override String get read => 'Read';
	@override String heading({required num n, required Object title}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${title}, ${n} conversation',
		other: '${title}, ${n} conversations',
	);
	@override String get showAll => 'Show all';
	@override String showAllLabel({required Object n, required Object title}) => 'Show all ${n} ${title}';
	@override String get scopeAll => 'all';
}

// Path: smistamento
class _Translations$smistamento$en extends Translations$smistamento$it {
	_Translations$smistamento$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get start => 'Sort';
	@override String startLabel({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Sort ${n} unread conversation',
		other: 'Sort ${n} unread conversations',
	);
	@override String progress({required Object n, required Object total}) => '${n} of ${total}';
	@override String get progressBar => 'Conversations sorted';
	@override String get exit => 'Leave sorting';
	@override String get undo => 'Undo last action';
	@override String get undone => 'Undone';
	@override String get undoFailed => 'Couldn\'t undo: the conversation is still in the Trash. Check your connection.';
	@override String get undoRetry => 'Retry';
	@override String get skip => 'Skip';
	@override String get reply => 'Reply now';
	@override String get open => 'Tap to read it all';
	@override String get attachments => 'With attachments';
	@override String get loading => 'Loading unread conversations';
	@override String card({required Object progress, required Object card}) => '${progress}: ${card}';
	@override String get done => 'Done for today';
	@override String get emptyTitle => 'Nothing to sort';
	@override String get emptyBody => 'There are no unread conversations.';
	@override String get back => 'Back to mail';
	@override String summary({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} conversation sorted.',
		other: '${n} conversations sorted.',
	);
	@override String summaryTime({required num n, required Object minutes}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} conversation sorted in ${minutes} minutes.',
		other: '${n} conversations sorted in ${minutes} minutes.',
	);
	@override late final _Translations$smistamento$outcomes$en outcomes = _Translations$smistamento$outcomes$en._(_root);
	@override late final _Translations$smistamento$announce$en announce = _Translations$smistamento$announce$en._(_root);
	@override String get next => 'Conversation left the inbox';
	@override late final _Translations$smistamento$rule$en rule = _Translations$smistamento$rule$en._(_root);
}

// Path: conversazione
class _Translations$conversazione$en extends Translations$conversazione$it {
	_Translations$conversazione$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get selectTitle => 'Select a conversation';
	@override String get selectBody => 'Pick a conversation from the list to read it here.';
	@override String to({required Object recipients}) => 'to ${recipients}';
	@override String get loading => 'Loading…';
	@override String get offline => 'Body not available offline';
	@override String get failed => 'Body not available';
	@override String get retry => 'Retry';
	@override String get imagesBlocked => 'Remote images blocked';
	@override String get showImages => 'Show images';
	@override String get alwaysFromSender => 'Always from this sender';
	@override String get me => 'me';
	@override String get from => 'From';
	@override String get toLabel => 'To';
	@override String get date => 'Date';
	@override String get receivedOn => 'Received on';
	@override String get imagesBlockedBody => 'Loading them would tell the sender you opened the message.';
	@override String toCc({required Object recipients, required Object cc}) => 'to ${recipients}, cc ${cc}';
	@override String get cc => 'Cc';
	@override String get showQuoted => 'Show quoted text';
	@override String get blockedImage => 'Blocked image';
	@override String announcement({required num n, required Object subject}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${subject}, ${n} message',
		other: '${subject}, ${n} messages',
	);
	@override String get important => 'Important';
	@override String get attachmentOpen => 'Open';
	@override String attachmentDownloading({required Object percent}) => 'Downloading… ${percent}%';
	@override String get attachmentCancel => 'Cancel download';
	@override String get attachmentOffline => 'Offline: attachment not downloaded yet';
	@override String get attachmentFailed => 'Download failed';
	@override String get attachmentMore => 'More actions';
	@override String get attachmentSave => 'Save…';
	@override String get attachmentSaveFailed => 'Save failed';
	@override String get attachmentExecutable => 'Executable: Postino won\'t open it. Save it only if you trust the sender';
	@override String get attachmentUntitled => 'Untitled attachment';
	@override String get reply => 'Reply';
	@override String get replyAll => 'Reply all';
	@override String get forward => 'Forward';
	@override String get forwardUnavailable => 'Cannot forward: message not downloaded';
	@override String get messageActions => 'Message actions';
	@override String get viewOriginal => 'View original';
	@override String get originalTitle => 'Original message';
	@override String get linkWarningTitle => 'This link goes to a different site';
	@override String linkWarningBody({required Object domain}) => 'The link\'s text shows an address other than the real one. If you open it, you go to ${domain}.';
	@override String linkUnverifiedBody({required Object domain}) => 'Where this link goes cannot be verified. If you open it, you go to ${domain}.';
	@override String get linkWarningPunycode => 'The site\'s name uses special characters (punycode): it may imitate another one.';
	@override String get linkOpen => 'Open the link';
	@override String get linkCancel => 'Don\'t open';
}

// Path: composizione
class _Translations$composizione$en extends Translations$composizione$it {
	_Translations$composizione$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'New message';
	@override String get write => 'Compose';
	@override String get from => 'From';
	@override String get to => 'To';
	@override String get cc => 'Cc';
	@override String get bcc => 'Bcc';
	@override String get subject => 'Subject';
	@override String get body => 'Write your message';
	@override String get close => 'Close';
	@override String get bold => 'Bold';
	@override String get italic => 'Italic';
	@override String get underline => 'Underline';
	@override String get strikethrough => 'Strikethrough';
	@override String get link => 'Link';
	@override String get bulletList => 'Bulleted list';
	@override String get numberedList => 'Numbered list';
	@override String get linkUrl => 'Link address';
	@override String get insert => 'Insert';
	@override String get cancel => 'Cancel';
	@override String get editor => 'Message body';
	@override String get draftNotFound => 'Draft not found';
	@override String get draftWithAttachments => 'This draft has attachments: edit it from the client that created it';
	@override String get draftReply => 'This Draft is a reply: edit it from the client that created it';
	@override String get send => 'Send';
	@override String get queued => 'Waiting to send';
	@override String get undo => 'Undo';
	@override String tooLarge({required Object mb}) => 'The message exceeds the ${mb} MB limit of the Provider';
	@override String get sendFailed => 'Sending failed: try again';
	@override String get offlineAttachments => 'You are offline: the forwarded attachments are not downloaded yet, try again online';
	@override String get noRecipient => 'Add at least one recipient';
	@override String get forwardedAttachments => 'Attachments';
	@override String get attach => 'Attach file';
	@override String get removeAttachment => 'Remove';
	@override String quotedName({required Object name}) => '“${name}”';
	@override String attachmentTooLarge({required num n, required Object names, required Object mb}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${names} not attached: the message would exceed the ${mb} MB limit of the Provider',
		other: '${names} not attached: the message would exceed the ${mb} MB limit of the Provider',
	);
	@override String attachFailed({required Object name}) => '“${name}” not attached: the file could not be read';
	@override String get attachPickFailed => 'The file picker could not be opened';
	@override String suggestions({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} suggestion',
		other: '${n} suggestions',
	);
	@override String get draftSaved => 'Draft saved';
	@override String get reopen => 'Reopen';
	@override String get draftNotSaved => 'Draft not saved: keep it open, or the text is lost';
	@override late final _Translations$composizione$panel$en panel = _Translations$composizione$panel$en._(_root);
}

// Path: bozze
class _Translations$bozze$en extends Translations$bozze$it {
	_Translations$bozze$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Drafts';
	@override String get emptyTitle => 'No drafts';
	@override String get emptyBody => 'Drafts you write stay here until you send them.';
}

// Path: inviati
class _Translations$inviati$en extends Translations$inviati$it {
	_Translations$inviati$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Sent';
	@override String get waiting => 'Waiting to send';
	@override String get offline => 'Outgoing, waiting for network';
	@override String get failed => 'Sending failed';
	@override String get retry => 'Retry';
	@override String get emptyTitle => 'No sent messages';
	@override String get emptyBody => 'Messages you send show up here.';
}

// Path: impostazioni
class _Translations$impostazioni$en extends Translations$impostazioni$it {
	_Translations$impostazioni$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Settings';
	@override String get deviceSection => 'Device';
	@override String get device => 'Device settings';
	@override String get launchAtLogin => 'Launch at login';
	@override String get launchAtLoginBody => 'Postino opens when you log in and stays in the tray, so mail keeps arriving.';
	@override String get launchAtLoginFailed => 'The system did not accept the change. Try again, or check the login items in the system settings.';
	@override String get immediateNotifications => 'Immediate notifications';
	@override String get immediateNotificationsBody => 'New mail arrives in real time, even with Postino closed. In exchange a fixed notification stays and Postino asks not to be limited by battery optimization: it uses more battery. Off, new mail is checked about every 15 minutes.';
	@override String get immediateNotificationsBodySettings => 'New mail arrives in real time, even with Postino closed. In exchange a fixed notification stays and Postino opens the battery optimization settings, where you choose not to optimize Postino: it uses more battery. Off, new mail is checked about every 15 minutes.';
	@override String get immediateNotificationsFailed => 'The system did not start the immediate notifications. Try again.';
	@override String get checkForUpdates => 'Check for updates';
	@override String get checkForUpdatesBody => 'Look for a new version of Postino now.';
	@override String get privacy => 'Privacy policy';
	@override String versionLabel({required Object version, required Object build}) => 'Postino ${version} (build ${build})';
	@override String get versionDevelopment => 'Postino · development';
	@override String get upToDate => 'Postino is up to date.';
	@override String get checkFound => 'A new version of Postino is available.';
	@override String get notifications => 'Notifications';
	@override String get notificationsAllowed => 'Allowed';
	@override String get notificationsDenied => 'Not allowed: new mail arrives without an alert.';
	@override String get notificationsAllow => 'Allow';
	@override String get notificationActionFirst => 'First notification action';
	@override String get notificationActionSecond => 'Second notification action';
	@override String get notificationActionNone => 'None';
	@override String get syncSection => 'Sync';
	@override String get syncTitle => 'Sync to…';
	@override String get syncNone => 'None';
	@override String get syncDrive => 'Google Drive';
	@override String get syncDropbox => 'Dropbox';
	@override String get syncS3 => 'S3 object storage';
	@override String get syncDriveWhere => 'In a hidden folder';
	@override String get syncDropboxWhere => 'In a visible folder, for Postino only';
	@override String get syncS3Where => 'For experts: a bucket of yours, for example on Cloudflare R2';
	@override String get syncNoneWhere => 'Settings stay on this device';
	@override String get syncRowReconnect => 'Reconnect or change account';
	@override String get syncRowReconnectS3 => 'Reconnect or change bucket';
	@override String get syncRowBusy => 'Continue in the browser…';
	@override String get syncRowOpens => 'Opens in the browser';
	@override String get syncRowOpensForm => 'Opens a form';
	@override String get syncBody => 'Postino\'s settings (for example the automatic labels) and the Accounts\' credentials are saved encrypted in a file in the cloud space you choose. The key stays on your devices.';
	@override String get syncNoneAbout => 'Any account will do, even one whose mail you do not use in Postino.';
	@override String get syncDriveAbout => 'The file is hidden in your Google Drive. Postino asks Google only for access to that hidden space, not to your files nor your mail.';
	@override String get syncDropboxAbout => 'The file postino-settings.json is in Postino\'s folder in your Dropbox: do not move or delete it. Postino can open only that folder, not your other files.';
	@override String get syncS3About => 'The file postino-settings.json is in your bucket: do not delete it. The keys of the bucket stay in this device\'s keychain: on every other device you enter them again.';
	@override String get syncChooserTitle => 'Sync to';
	@override String get syncCancel => 'Cancel';
	@override String syncBusy({required Object service}) => 'Connecting to ${service}…';
	@override String get syncDenied => 'Google did not grant access to the hidden Drive space. Syncing stays as it was.';
	@override String get syncOffline => 'You are offline. Try again when the network is back.';
	@override String syncNoAnswer({required Object service}) => '${service} is not answering. Check the network, then try again.';
	@override String syncFailed({required Object service}) => 'Could not connect ${service}. Try again.';
	@override String syncFull({required Object service}) => 'Your ${service} is full. Free some space, then try again: until then the changes stay here.';
	@override String syncUnreachable({required Object service}) => '${service} is not answering. Postino tries again by itself shortly.';
	@override String syncRateLimited({required Object service}) => '${service} got too many requests. Postino tries again by itself shortly.';
	@override String get syncConflict => 'Another device is saving the settings. Postino tries again by itself shortly.';
	@override String syncBusyService({required Object service}) => '${service} got too many requests. Try again shortly.';
	@override String syncDamaged({required Object service}) => 'The file on ${service} is not encrypted or is damaged: Postino does not use it. If it is there by mistake, choose “Regenerate the key” to replace it with this device\'s settings.';
	@override String get syncDisconnectFailed => 'Could not disconnect the space. Try again.';
	@override String get syncReconnectTitle => 'Sync space to reconnect';
	@override String syncReconnectBody({required Object service}) => 'Postino has no access to its file on ${service}. Reconnect the space: until then the changes stay here. Your mail keeps working.';
	@override String get syncReconnect => 'Reconnect';
	@override String get syncChangeTitle => 'Change the sync space?';
	@override String syncChangeMessage({required Object from, required Object to}) => 'This device moves from ${from} to ${to}. Its settings are merged with those it finds in the new space.';
	@override String get syncChangeNote => 'The other devices stay on the previous space until you move them too. The file in the previous space stays there, encrypted.';
	@override String get syncChangeConfirm => 'Change space';
	@override String syncDoneAt({required Object time}) => 'Settings synced at ${time}';
	@override String syncDoneOn({required Object date}) => 'Settings synced on ${date}';
	@override String get syncCycleFailed => 'Settings not synced';
	@override String syncCycleReason({required Object reason}) => 'Reason: ${reason}';
	@override String get syncPairOther => 'Pair another device';
	@override String get syncPairOtherSubtitle => 'Shows the code to enter on the new device';
	@override String get syncPairShowBody => 'On the new device open “Sync to…” and connect this same space, with the same account, then scan this QR, or type or paste the code. Whoever has the code can read the synced settings: do not share it.';
	@override String get syncPairQrLabel => 'QR of the pairing code';
	@override String get syncPairCodeLabel => 'Pairing code';
	@override String syncPairClosesIn({required Object time}) => 'Closes in ${time}';
	@override String syncPairClosesInSeconds({required Object seconds}) => 'The code closes in ${seconds} seconds';
	@override String get syncPairCaptured => 'The code is hidden while the screen is recorded or mirrored.';
	@override String get syncPairClose => 'Close';
	@override String get syncPairNoKey => 'Nothing to pair yet: this device\'s settings have not been synced yet.';
	@override String get syncPairEnter => 'Enter the code';
	@override String get syncPairEnterTitle => 'Pair this device';
	@override String get syncPairEnterBody => 'On a device already paired open “Sync to…” › “Pair another device”, then type or paste the code here. Both devices must sync to the same space.';
	@override String get syncPairEnterField => 'Pairing code';
	@override String get syncPairEnterHelper => 'It starts with P1. Spaces and dashes do not matter.';
	@override String get syncPairEnterConfirm => 'Pair';
	@override String get syncPairEnterCancel => 'Cancel';
	@override String get syncPairScan => 'Scan the QR';
	@override String get syncPairScanBody => 'Point the camera at the QR the paired device shows in “Sync to…” › “Pair another device”.';
	@override String get syncPairScanPreview => 'Camera viewfinder';
	@override String get syncPairScanInvalid => 'This QR is not a valid pairing code. Scan the one in “Pair another device”, on a device that syncs to the same space in “Sync to…”.';
	@override String get syncPairCameraDenied => 'Postino may not use the camera. Allow it in the system settings, or type the code.';
	@override String get syncPairCameraUnavailable => 'The camera is not available. Type the code.';
	@override String get syncPairType => 'Type the code';
	@override String get syncPairBusy => 'Checking the code…';
	@override String get syncPairInvalid => 'Invalid code. Check you copied all of it, and that both devices sync to the same space in “Sync to…”.';
	@override String get syncPairNothing => 'There are no encrypted settings in the space to pair with yet: this device makes its own key at its first sync.';
	@override String syncPairFailed({required Object reason}) => 'Pairing failed. Reason: ${reason}';
	@override String get syncPairNeededTitle => 'This device is not paired';
	@override String get syncPairNeededBody => 'The settings in the space are encrypted. Pair it with the code of a device that syncs to this space: until then the changes stay here.';
	@override String get syncKeyInvalidTitle => 'Sync key no longer valid';
	@override String get syncKeyInvalidBody => 'The settings in the space are encrypted with another key. Pair this device again: the changes made here stay and upload afterwards.';
	@override String get syncRegenerate => 'Regenerate the key';
	@override String get syncRegenerateSubtitle => 'The other devices will have to be paired again';
	@override String get syncRegenerateTitle => 'Regenerate the sync key?';
	@override String get syncRegenerateMessage => 'Postino makes a new key and encrypts the settings in the space with it. The other devices will have to be paired again.';
	@override String get syncRegenerateNote => 'If the settings in the space can be read, they are merged with this device\'s first. If they cannot (key lost or file damaged), they are replaced by this device\'s: what was in the space and is not here is lost.';
	@override String get syncRegenerateConfirm => 'Regenerate';
	@override String get syncRegenerateCancel => 'Cancel';
	@override String get fileSection => 'Export and import';
	@override String get fileExport => 'Export settings…';
	@override String get fileExportSubtitle => 'Save Postino\'s settings to a file';
	@override String get fileImport => 'Import settings…';
	@override String get fileImportSubtitle => 'Merges an exported file into this device\'s settings';
	@override String get fileBody => 'The file is not encrypted: it holds the Accounts\' addresses and the automatic labels, never passwords or sign-ins. After the import, new Accounts must be reconnected.';
	@override String get fileExported => 'Settings exported';
	@override String get fileExportFailed => 'Export failed. Try again.';
	@override String fileImported({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		zero: 'Nothing to import: the settings here are already up to date',
		one: '${n} entry imported',
		other: '${n} entries imported',
	);
	@override String get fileImportFailed => 'Import failed';
	@override String get fileImportFailedBody => 'The file cannot be read or holds no Postino settings. This device\'s settings have not changed.';
	@override String get deletesCopiedCode => 'Delete the message after copying its code';
	@override String get deletesCopiedCodeBody => 'When you copy an access code, its message goes to the Trash. Off, the message stays.';
}

// Path: bucket
class _Translations$bucket$en extends Translations$bucket$it {
	_Translations$bucket$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'S3 object storage';
	@override String get body => 'You need a private bucket, with keys that open only that one. With Cloudflare R2, create an «Object Read & Write» token limited to the bucket.';
	@override String get endpoint => 'Endpoint';
	@override String get endpointHelper => 'For example https://<account>.r2.cloudflarestorage.com';
	@override String get name => 'Bucket';
	@override String get accessKeyId => 'Access Key ID';
	@override String get secretAccessKey => 'Secret Access Key';
	@override String get showSecret => 'Show the key';
	@override String get hideSecret => 'Hide the key';
	@override String get advanced => 'Advanced';
	@override String get region => 'Region';
	@override String get regionHelper => 'With Cloudflare R2, leave auto.';
	@override String get connect => 'Test and connect';
	@override String get connecting => 'Testing the bucket…';
	@override String get cancel => 'Cancel';
	@override String get invalidEndpoint => 'Enter the address of the service, with nothing after the bucket name.';
	@override String get insecureEndpoint => 'An https:// address is needed: Postino does not use unencrypted connections.';
	@override String get otherBucket => 'The address ends with a different bucket from the one below.';
	@override String get invalidName => 'Enter the bucket name: 3 to 63 letters, digits, dots and hyphens.';
	@override String get invalidRegion => 'Enter the region, for example auto or eu-west-1.';
	@override String get invalidKey => 'Paste the whole key, without spaces.';
	@override String get wrongKeys => 'The service does not accept these keys. Check the Access Key ID and the Secret Access Key.';
	@override String get missing => 'This bucket does not exist. Check the name and the endpoint.';
	@override String get denied => 'These keys cannot read and write in the bucket. With Cloudflare R2 you need an «Object Read & Write» token that includes this bucket.';
	@override String get wrongRegion => 'The region is not the bucket\'s. Correct it in «Advanced».';
	@override String get clock => 'The time on this device is wrong, so the service refuses the requests. Correct it in the system settings, then try again.';
	@override String get unconditional => 'This service does not stop two devices from overwriting each other: Postino cannot use it.';
	@override String get unreachable => 'The endpoint does not answer. Check the address and the network, then try again.';
	@override String get failed => 'The bucket test failed. Check that the endpoint is the one of the S3 API, then try again.';
}

// Path: segnalazione
class _Translations$segnalazione$en extends Translations$segnalazione$it {
	_Translations$segnalazione$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get action => 'Report a problem';
	@override String get subject => 'Problem in Postino';
	@override String get intro => 'Describe here what went wrong. Below is Postino\'s error log: it has no passwords or tokens, read it before sending.';
	@override String get crashTitle => 'Postino closed unexpectedly';
	@override String get crashBody => 'Do you want to report the problem? A draft opens with the error log: you read it and decide whether to send it.';
	@override String get crashConfirm => 'Report';
	@override String get crashDismiss => 'Not now';
}

// Path: tray
class _Translations$tray$en extends Translations$tray$it {
	_Translations$tray$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get open => 'Open Postino';
	@override String get quit => 'Quit';
}

// Path: selettoreEtichette
class _Translations$selettoreEtichette$en extends Translations$selettoreEtichette$it {
	_Translations$selettoreEtichette$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get button => 'Labels';
	@override String get menuItem => 'Labels…';
	@override String get close => 'Close labels';
	@override String get search => 'Search or create a label';
	@override String get nestHelp => 'Use “/” to nest it, e.g. Projects/Postino.';
	@override String create({required Object name}) => 'Create “${name}”';
	@override String selected({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		zero: 'Labels, none selected',
		one: 'Labels, ${n} selected',
		other: 'Labels, ${n} selected',
	);
	@override String get empty => 'No labels';
	@override String removed({required Object name}) => 'Label “${name}” removed';
	@override String get undo => 'Undo';
	@override String remove({required Object name}) => 'Remove label ${name}';
	@override String get errorEmpty => 'Type a name for the label.';
	@override String get errorEmptyLevel => 'Every level needs a name: no “/” at the start, at the end or doubled.';
	@override String get errorDuplicate => 'A label with this name already exists.';
}

// Path: notificheEtichette
class _Translations$notificheEtichette$en extends Translations$notificheEtichette$it {
	_Translations$notificheEtichette$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Notifications';
	@override String page({required Object account}) => 'Settings · ${account}';
	@override String get intro => 'Choose the labels that notify you of new mail on this device.';
	@override String get labels => 'Labels';
	@override String get spam => 'Spam';
	@override String semantics({required Object label, required Object account}) => '${label}, ${account}';
}

// Path: etichetteAutomatiche
class _Translations$etichetteAutomatiche$en extends Translations$etichetteAutomatiche$it {
	_Translations$etichetteAutomatiche$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Automatic labels';
	@override String page({required Object account}) => 'Settings · ${account}';
	@override String get intro => 'A model running on your device assigns labels to incoming email.\nIt only applies to new email that arrives after you turn it on.\nEach email gets at most one label, and email that already has one is skipped.\nThe label is written to Gmail.';
	@override String get labels => 'Labels';
	@override String get empty => 'No labels: create one to start.';
	@override String get automatic => 'Automatic';
	@override String get description => 'Description (optional)';
	@override String get descriptionHelp => 'Describe which email goes here, e.g. invoices and receipts from suppliers';
	@override String get descriptionSaved => 'Description saved';
	@override String get create => 'Create label';
	@override String get createTitle => 'Create label';
	@override String get createName => 'Label name';
	@override String get createHelp => 'Use “/” to nest it, e.g. Projects/Postino.';
	@override String get createAction => 'Create';
	@override String get createCancel => 'Cancel';
	@override String get createFailed => 'The label could not be created. Check your connection and try again.';
	@override String get errorEmpty => 'Type a name for the label.';
	@override String get errorEmptyLevel => 'Every level needs a name: no “/” at the start, at the end or doubled.';
	@override String get errorDuplicate => 'A label with this name already exists.';
	@override late final _Translations$etichetteAutomatiche$model$en model = _Translations$etichetteAutomatiche$model$en._(_root);
}

// Path: notifiche
class _Translations$notifiche$en extends Translations$notifiche$it {
	_Translations$notifiche$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get channel => 'New mail';
	@override String get open => 'Open';
	@override String get permissionTitle => 'New mail notifications';
	@override String get permissionBody => 'Postino lets you know when a message arrives, with its sender, subject and preview. The system will ask for your permission.';
	@override String get permissionAllow => 'Continue';
	@override String get permissionLater => 'Not now';
	@override String newMessages({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} new message',
		other: '${n} new messages',
	);
	@override String get listeningChannel => 'Postino listening';
	@override String get listeningTitle => 'Postino is listening';
	@override String get listeningText => 'New mail arrives in real time. Tap to open All inboxes.';
}

// Path: cerca
class _Translations$cerca$en extends Translations$cerca$it {
	_Translations$cerca$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get open => 'Search';
	@override String get title => 'Search';
	@override String get field => 'Search mail';
	@override String get fieldTrash => 'Search the Trash';
	@override String get scopeAll => 'All Accounts';
	@override String get idleTitle => 'Search your mail';
	@override String get idleBody => 'Type a word, or use from:, to: and subject: for sender, recipients and subject. Quotes search for a phrase. Narrow down with is:unread, is:starred, has:attachment, after:2026-01-31, before:2026-02-28 and account:name.';
	@override String get emptyTitle => 'No results';
	@override String get emptyBody => 'Try other words, or just the start of a word.';
	@override String results({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} result',
		other: '${n} results',
	);
	@override late final _Translations$cerca$provider$en provider = _Translations$cerca$provider$en._(_root);
}

// Path: conflitti
class _Translations$conflitti$en extends Translations$conflitti$it {
	_Translations$conflitti$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String bannerTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${n} conflict',
		other: '${n} conflicts',
	);
	@override String get bannerMessage => 'You changed some messages offline, and they changed somewhere else too.';
	@override String get open => 'Review';
	@override String get title => 'Conflicts';
	@override String get emptyTitle => 'No conflicts';
	@override String get emptyBody => 'When a message changes in two places, you\'ll find it here.';
	@override String get keepMine => 'Yours';
	@override String get keepProvider => 'Provider\'s';
	@override String mine({required Object value}) => 'Yours: ${value}';
	@override String provider({required Object value}) => 'Provider: ${value}';
	@override String get sign => 'Conflict';
	@override String signFor({required Object sender, required Object time}) => 'Conflict: ${sender}, ${time}';
	@override String get signMessage => 'This message changed somewhere else too. You see your version here.';
	@override String account({required Object name}) => 'account ${name}';
	@override String get noSubject => '(no subject)';
	@override String get draft => 'Draft';
	@override String draftMine({required Object subject, required Object body}) => 'Your version: subject ${subject}, text ${body}';
	@override String draftProvider({required Object subject, required Object body}) => 'Provider\'s version: subject ${subject}, text ${body}';
	@override late final _Translations$conflitti$values$en values = _Translations$conflitti$values$en._(_root);
}

// Path: azioni
class _Translations$azioni$en extends Translations$azioni$it {
	_Translations$azioni$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get archive => 'Archive';
	@override String get delete => 'Delete';
	@override String get restore => 'Restore';
	@override String get star => 'Star';
	@override String get unstar => 'Remove star';
	@override String get markRead => 'Mark as read';
	@override String get markUnread => 'Mark as unread';
	@override String get archived => 'Conversation archived';
	@override String get deleted => 'Conversation moved to Trash';
	@override String get restored => 'Conversation restored';
	@override String labelApplied({required Object name}) => 'Label “${name}” applied';
	@override String get undo => 'Undo';
	@override String get more => 'More actions';
	@override String get applyLabel => 'Apply Label';
	@override String get shiftKey => 'Shift';
	@override String get snooze => 'Snooze';
	@override String get snoozeChange => 'Change time';
	@override String get snoozeTomorrow => 'Snooze until tomorrow';
	@override String get cancel => 'Cancel';
	@override String get dismiss => 'Close';
	@override String get deletePermanently => 'Delete permanently';
	@override String get deletedPermanently => 'Conversation deleted permanently';
	@override String get deletePermanentlyTitle => 'Delete this conversation permanently?';
	@override String get deletePermanentlyBody => 'Its messages in the Trash also disappear from the Provider. This can\'t be undone.';
}

// Path: svuotaCestino
class _Translations$svuotaCestino$en extends Translations$svuotaCestino$it {
	_Translations$svuotaCestino$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get action => 'Empty Trash';
	@override String title({required Object account}) => 'Empty the Trash of ${account}?';
	@override String get body => 'All messages in the Trash are deleted forever, even the older ones Postino doesn\'t show. This can\'t be undone.';
	@override String get confirm => 'Empty';
	@override String get running => 'Emptying the Trash…';
	@override String get done => 'Trash emptied';
	@override String get interrupted => 'The Trash is not completely empty. Try again.';
	@override String get offline => 'Emptying the Trash needs a connection.';
}

// Path: scorrimento
class _Translations$scorrimento$en extends Translations$scorrimento$it {
	_Translations$scorrimento$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Swipe actions';
	@override String get intro => 'Swiping a row of the list, or a card while sorting, runs an Action. The choice applies to all Accounts.';
	@override String get left => 'Swipe left';
	@override String get right => 'Swipe right';
	@override String get up => 'Swipe up (sorting only)';
	@override String get down => 'Swipe down (sorting only)';
	@override String get markRead => 'Mark as read/unread';
	@override String get star => 'Star';
}

// Path: passwordForm
class _Translations$passwordForm$en extends Translations$passwordForm$it {
	_Translations$passwordForm$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get icloudTitle => 'Connect iCloud';
	@override String get imapTitle => 'Connect an IMAP Account';
	@override String get reconnectTitle => 'Reconnect the Account';
	@override String get address => 'Email address';
	@override String get password => 'Password';
	@override String get appPassword => 'App-specific password';
	@override String get icloudHelp => 'iCloud needs an app-specific password, not your Apple Account password.';
	@override String get appleLink => 'How to create an app-specific password';
	@override String get manual => 'Set up the servers manually';
	@override String get imapServer => 'IMAP server (incoming mail)';
	@override String get smtpServer => 'SMTP server (outgoing mail)';
	@override String get host => 'Host';
	@override String get port => 'Port';
	@override String get ssl => 'SSL/TLS';
	@override String get starttls => 'STARTTLS';
	@override String get connect => 'Connect';
	@override String get cancel => 'Cancel';
	@override String get connecting => 'Checking the connection';
	@override String get invalidAddress => 'Enter a full email address.';
	@override String get emptyPassword => 'Enter the password.';
	@override String get invalidHost => 'Enter the server host.';
	@override String get invalidPort => 'Enter a port between 1 and 65535.';
	@override String get authRejected => 'The server refused the address or the password.';
	@override String get serverNotFound => 'Couldn\'t find the servers for this address: enter them below.';
	@override String get unreachable => 'Server unreachable: check the connection, the host and the port.';
	@override String get alreadyConnected => 'This Account is already connected.';
	@override String get useGmail => 'For a Gmail address use «Connect Gmail».';
	@override String get useMicrosoft => 'For an Outlook.com, Hotmail, Live, MSN or Microsoft 365 work or school address use «Connect Outlook».';
}

// Path: accounts
class _Translations$accounts$en extends Translations$accounts$it {
	_Translations$accounts$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get section => 'Accounts';
	@override String get add => 'Add Account';
	@override String get gmail => 'Gmail';
	@override String get icloud => 'iCloud';
	@override String get imap => 'IMAP';
	@override String get microsoft => 'Microsoft';
	@override String remove({required Object address}) => 'Remove the Account ${address}';
	@override String removeTitle({required Object name}) => 'Remove the Account ${name}?';
	@override String get removeMessage => 'The emails downloaded on this device are deleted; on the server they stay as they are.';
	@override String get removeNote => 'Changes not yet sent to the server are lost.';
	@override String get removeGmailNote => 'Postino stays among the apps authorized in your Google account: you can remove it in your Google account settings.';
	@override String get removeSpaceNote => 'Syncing stays on in Google Drive and also keeps, on this device, the permission for this mail. To drop it, pick Google Drive again in “Sync to…”: Postino will ask for the Drive permission only.';
	@override String get removeSyncedNote => 'The Account and its access are removed from all paired devices.';
	@override String get removeConfirm => 'Remove';
	@override String get removeCancel => 'Cancel';
}

// Path: posticipa
class _Translations$posticipa$en extends Translations$posticipa$it {
	_Translations$posticipa$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get label => 'Snoozed';
	@override String get emptyTitle => 'No snoozed conversations';
	@override String get emptyBody => 'When you snooze one, it waits here until its time.';
	@override String get title => 'Snooze until…';
	@override String get close => 'Close without snoozing';
	@override String get tonight => 'This evening';
	@override String get tomorrowNight => 'Tomorrow evening';
	@override String get tomorrow => 'Tomorrow';
	@override String get monday => 'Monday';
	@override String get pick => 'Pick a date…';
	@override String get pickTitle => 'Pick a date and time';
	@override String get confirm => 'Snooze';
	@override String get cancel => 'Cancel';
	@override String get past => 'That time has already passed: pick a later one.';
	@override String get noMessageId => 'You can\'t snooze this message: it has no identifier, so Postino could not bring it back.';
	@override String get notInInbox => 'You can snooze only a conversation that is in the inbox.';
	@override String today({required Object time}) => 'today at ${time}';
	@override String tomorrowAt({required Object time}) => 'tomorrow at ${time}';
	@override String dayAt({required Object day, required Object time}) => '${day} at ${time}';
	@override String done({required Object when}) => 'Snoozed until ${when}';
	@override String until({required Object when}) => 'Back ${when}';
	@override String get returned => 'Snoozed';
	@override String get settingsTitle => 'Snooze times';
	@override String get settingsIntro => 'When a snoozed conversation comes back. The times apply to every account, and to the notification button too. The ones already snoozed keep their time.';
	@override String get morning => 'Morning';
	@override String morningUse({required Object time}) => '${time} · Tomorrow and Monday';
	@override String get evening => 'Evening';
	@override String eveningUse({required Object time}) => '${time} · This evening and Tomorrow evening';
	@override String get dismiss => 'Close';
}

// Path: regole
class _Translations$regole$en extends Translations$regole$it {
	_Translations$regole$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Rules';
	@override String page({required Object account, required Object provider}) => '${account} · ${provider}';
	@override String get intro => 'They are Gmail filters: they work with your devices off too, and the webmail shows the same.';
	@override String listTitle({required Object account}) => 'Rules of ${account}';
	@override String get empty => 'No rules yet: create one to start.';
	@override String get loading => 'Reading the rules';
	@override String webTitle({required Object webmail}) => 'Editable only in ${webmail}';
	@override String webHint({required Object webmail}) => 'Editable only in ${webmail}: opens in the browser';
	@override String get create => 'New rule';
	@override String get edit => 'Edit rule';
	@override String get offlineTitle => 'You\'re offline';
	@override String offlineBody({required Object webmail}) => 'This is the latest list. Changing rules needs the network; on ${webmail} they keep working.';
	@override String offlineEmptyBody({required Object webmail}) => 'Reading and changing rules needs the network; they keep working in ${webmail}.';
	@override String get loadFailedTitle => 'List not updated';
	@override String loadFailedBody({required Object reason}) => 'This is the latest list, read-only. ${reason}';
	@override String get retry => 'Try again';
	@override String get oldKeptTitle => 'The previous rule may still be there';
	@override String get oldKeptBody => 'The edited rule is active, but Gmail did not confirm that it deleted the previous one. If it is still in the list, open it and delete it.';
	@override String get mailFailedTitle => 'Mail already received not completed';
	@override String get mailFailedBody => 'The rule is saved and works for new messages. Its actions did not reach all the mail already received.';
	@override String get gone => 'This rule is no longer there.';
	@override String get when => 'When a message arrives';
	@override String get whenBody => 'All the conditions you fill in must match.';
	@override String get from => 'From';
	@override String get fromHelp => 'name@domain.com or @domain.com';
	@override String get to => 'To';
	@override String get toHelp => 'one of your addresses';
	@override String get subject => 'Subject contains';
	@override String get subjectHelp => 'words in the subject';
	@override String get hasAttachment => 'Has an attachment';
	@override String get then => 'Then';
	@override String get applyLabel => 'Apply label';
	@override String get noLabel => 'None';
	@override String get chooseLabel => 'Choose the label';
	@override String get createLabel => 'Create label';
	@override String get unknownLabel => 'deleted';
	@override String get archive => 'Archive';
	@override String get star => 'Star';
	@override String get markRead => 'Mark as read';
	@override String get delete => 'Delete';
	@override String deleteBody({required Object account}) => 'Messages go to the Trash of ${account}. Excludes the other actions.';
	@override String get existing => 'Mail already received';
	@override String get existingSwitch => 'Apply to the inbox too';
	@override String get existingBody => 'Only once, when you save. First you see how many messages they are.';
	@override String get note => 'It becomes a Gmail filter: it works with your devices off too. The first time, Google asks for permission to change filters.';
	@override String get cancel => 'Cancel';
	@override String get save => 'Save rule';
	@override String get saving => 'Saving the rule';
	@override String get deleting => 'Deleting the rule';
	@override String get counting => 'Counting the messages';
	@override String get errorAddress => 'Enter a single address or domain.';
	@override String get errorSubject => 'Enter plain words: no quotes, brackets, OR, AND, or a minus before a word.';
	@override String get errorNoCondition => 'Fill in at least one condition.';
	@override String get errorNoAction => 'Choose at least one action.';
	@override String get errorDuplicate => 'There is already an identical rule.';
	@override String get failedTitle => 'Rule not saved';
	@override String get deleteFailedTitle => 'Rule not deleted';
	@override String failedDenied({required Object company, required Object webmail}) => '${company} did not give permission to change the rules of ${webmail}. Try again and allow access.';
	@override String failedCancelled({required Object company}) => '${company}\'s consent was not completed.';
	@override String failedWrongAccount({required Object company, required Object address}) => 'You chose another ${company} account: it must be ${address}.';
	@override String get failedOffline => 'The network is needed. Check the connection and try again.';
	@override String failedUnsure({required Object webmail}) => '${webmail} did not answer: the rule may already be active. When the network is back, check the list.';
	@override String failedAuth({required Object webmail}) => '${webmail} no longer accepts the sign-in: reconnect the account.';
	@override String failedOther({required Object webmail, required Object reason}) => '${webmail} did not accept the request. Reason: ${reason}';
	@override String get discardTitle => 'Discard changes?';
	@override String get discardBody => 'The changes to this rule are not saved.';
	@override String get discard => 'Discard';
	@override String get keepEditing => 'Keep editing';
	@override String get remove => 'Delete rule';
	@override String get removeTitle => 'Delete this rule?';
	@override String get removeBody => 'New messages no longer follow it. Those already received stay as they are.';
	@override String get removeConfirm => 'Delete';
	@override String applyTitle({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'Apply to ${n} message?',
		other: 'Apply to ${n} messages?',
	);
	@override String applyBody({required Object account, required Object actions}) => 'In the inbox of ${account}: ${actions}. This can\'t be undone.';
	@override String applyConfirm({required Object n}) => 'Apply to ${n}';
	@override String get applyOnlyNew => 'New ones only';
	@override String get introOutlook => 'They are Outlook rules: they work with your devices off too, and the webmail shows the same.';
	@override String get consentTitle => 'Microsoft\'s permission is needed';
	@override String get consentBody => 'Outlook asks for permission even to read the rules. “Allow” opens the browser: Postino uses the permission only for rules.';
	@override String get consentAction => 'Allow';
	@override String get disabled => 'Turned off';
	@override String get noteOutlook => 'It becomes an Outlook rule: it works with your devices off too.';
	@override String get starOutlook => 'Postino adds it when it syncs. Until then, Outlook shows the category “Postino: Stella”.';
	@override String get folderOutlook => 'In Outlook a label is a folder and already moves the message: choose either the label or “Archive”.';
	@override String get stopsTitle => 'An earlier rule stops the others';
	@override String get stopsBody => 'In Outlook an active rule stops those that come after it: this one may not act on the same messages.';
	@override String failedGone({required Object webmail}) => 'This rule was changed or deleted in ${webmail}. Go back to the list and open it again.';
	@override String get failedScopeOutlook => 'Microsoft\'s permission for rules is missing. Go back to the list and choose “Allow”.';
	@override String get failedAdmin => 'Your organization requires an administrator to approve the rules. Ask the administrator to approve Postino, then try again.';
	@override String get introSieve => 'Your mail server runs them: they work with your devices off too.';
	@override String get noteSieve => 'Your mail server runs it: it works with your devices off too.';
	@override String get folderSieve => 'In this account a label is a folder and already moves the message: choose either the label or “Archive”.';
	@override String get offlineBodySieve => 'This is the latest list. Changing rules needs the network.';
	@override String get offlineEmptyBodySieve => 'Reading and changing rules needs the network.';
	@override String get failedAuthSieve => 'The mail server no longer accepts the sign-in: reconnect the account.';
	@override String get failedUnsureSieve => 'The server did not answer: the rule may already be active. When the network is back, check the list.';
	@override String get failedGoneSieve => 'This rule was changed or deleted on the server. Go back to the list and open it again.';
	@override String failedOtherSieve({required Object reason}) => 'The server did not accept the request. Reason: ${reason}';
	@override String get failedConfirm => 'The server runs Postino\'s rules only after you confirm. Save the rule again and confirm.';
	@override String get elsewhereTitle => 'Made elsewhere';
	@override String get elsewhereRule => 'Other rules on the server';
	@override String get elsewhereBody => 'Written with another program, such as the webmail. Postino does not interpret, change or delete them.';
	@override String get unsupportedCondition => 'The mail server does not support this condition.';
	@override String get unsupportedAction => 'The mail server does not support this action.';
	@override String get errorUnsupportedCondition => 'The mail server does not support a condition you chose: remove it.';
	@override String get errorUnsupportedAction => 'The mail server does not support an action you chose: remove it.';
	@override String get confirmTitle => 'Change the active script on the server?';
	@override String get confirmBody => 'A script that is not Postino\'s is already active on the server. Postino only adds the call (include) to its own script “postino”, where the rules are: the rest of the text does not change. Postino\'s rules act before the rules already there.';
	@override String get confirmSave => 'Add and save';
	@override String get confirmActivate => 'Add the call';
	@override String get restartTitle => 'Turn Postino\'s rules back on?';
	@override String get restartBody => 'No script is active on the server. With this rule, Postino\'s other rules start again too.';
	@override String get restartSave => 'Turn on and save';
	@override String get offTitle => 'Postino\'s rules are not active';
	@override String get offBodyElsewhere => 'The server runs another script, which does not call Postino\'s: new messages do not follow your rules.';
	@override String get offBody => 'No script is active on the server: new messages do not follow your rules.';
	@override String get offAction => 'Turn back on';
	@override String get activating => 'Turning the rules back on';
	@override String get activateFailedTitle => 'Rules not turned back on';
	@override String get activateChanged => 'Meanwhile the active script on the server changed: choose “Turn back on” again.';
	@override String get blockedTitle => 'You can\'t create rules in this account';
	@override String get blockedIdle => 'New messages do not follow your rules, and you can\'t create more.';
	@override String get blockedNoInclude => 'The server runs one script at a time, and the active one is not Postino\'s. To use Postino\'s rules, turn that script off in the program that wrote it, such as the webmail.';
	@override String get blockedUnreadable => 'The server runs a script that is not Postino\'s and that Postino cannot read, so it does not add the call to its own rules. To use them, fix or turn off that script in the program that wrote it, such as the webmail.';
	@override String get unreadableTitle => 'Postino\'s script was changed elsewhere';
	@override String get unreadableBody => 'Postino can no longer read it and does not overwrite it: you can\'t create or edit rules from here. To start over, delete the script “postino” in the program that changed it, such as the webmail.';
	@override String get serverFailedTitle => 'Rules not available';
	@override String get serverMissing => 'No service for rules (ManageSieve) answers on this server: some providers do not offer it. If your provider gives you a server and port, you can enter them.';
	@override String get serverNotEncrypted => 'The service for rules offers no encrypted connection, so Postino does not send it the password. If your provider names another server, you can enter it.';
	@override String get serverUntrusted => 'The certificate of the service for rules is not valid for this server, so Postino does not send it the password. Ask your provider for the right server name and enter it.';
	@override String get serverReferred => 'The service for rules points to another server, and Postino does not send it the password by itself. Ask your provider which server to use and enter it.';
	@override String get serverLogin => 'The service for rules does not accept the sign-in, even though the mail works. Ask your provider whether rules are active for your mailbox.';
	@override String get serverTitle => 'Rules server';
	@override String serverAutomatic({required Object port}) => 'The mail server, port ${port}';
	@override String serverByHand({required Object host, required Object port}) => '${host}, port ${port}';
	@override String get serverRow => 'Server and port';
	@override String get serverEnter => 'Enter the server';
	@override String serverHelp({required Object port}) => 'Postino looks for the service for rules (ManageSieve) on the mail server, port ${port}. If your provider names another one, enter it here: it will receive the account\'s password, always over an encrypted connection. It applies to this device only.';
	@override String get serverReset => 'Use the mail server';
	@override String get serverSave => 'Save server';
	@override late final _Translations$regole$trait$en trait = _Translations$regole$trait$en._(_root);
}

// Path: codice
class _Translations$codice$en extends Translations$codice$it {
	_Translations$codice$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Access code';
	@override String copy({required Object code}) => 'Copy ${code}';
	@override String get copyGeneric => 'Copy code';
	@override String get copyAndDelete => 'Copy and delete';
	@override String get copyMenu => 'Copy the access code';
	@override String copyLabel({required Object code}) => 'Copy the code ${code}';
	@override String copyAndDeleteLabel({required Object code}) => 'Copy the code ${code} and delete the message';
	@override String sign({required Object code}) => 'access code ${code}';
	@override String get copied => 'Code copied.';
	@override String get copiedAndDeleted => 'Code copied, message deleted.';
	@override String get failed => 'The system did not copy the code. The message stays here.';
	@override String get dismiss => 'Close';
}

// Path: smistamento.outcomes
class _Translations$smistamento$outcomes$en extends Translations$smistamento$outcomes$it {
	_Translations$smistamento$outcomes$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get archived => 'Archived';
	@override String get read => 'Marked as read';
	@override String get starred => 'Starred';
	@override String get unstarred => 'Unstarred';
	@override String get labelled => 'Labeled';
	@override String get deleted => 'Deleted';
	@override String get replied => 'Replied';
	@override String get skipped => 'Skipped';
	@override String get snoozed => 'Snoozed';
}

// Path: smistamento.announce
class _Translations$smistamento$announce$en extends Translations$smistamento$announce$it {
	_Translations$smistamento$announce$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get archived => 'Archived';
	@override String get read => 'Marked as read';
	@override String get starred => 'Star added';
	@override String get unstarred => 'Star removed';
	@override String get labelled => 'Labels changed';
	@override String get deleted => 'Deleted';
	@override String get replied => 'Reply sent';
	@override String get skipped => 'Skipped';
	@override String get snoozed => 'Snoozed';
}

// Path: smistamento.rule
class _Translations$smistamento$rule$en extends Translations$smistamento$rule$it {
	_Translations$smistamento$rule$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get offer => 'Create a rule for this sender?';
	@override String get offerAction => 'Create rule';
	@override String get offerDismiss => 'Not now';
	@override String sentence({required Object sender, required Object actions}) => 'When a message arrives from ${sender}: ${actions}.';
	@override String futureDeleted({required Object sender}) => 'Future messages from ${sender} go to the Trash too.';
	@override String cards({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: 'It applies now to ${n} conversation still to sort, which leaves this session.',
		other: 'It applies now to ${n} conversations still to sort, which leave this session.',
	);
	@override String get noCards => 'None of the conversations still to sort match it: it works for new messages.';
	@override String get create => 'Create';
	@override String get edit => 'Edit';
	@override String get created => 'Rule created';
	@override String get createdLate => 'Rule created: it works for new messages, no conversation was moved.';
	@override String failedLate({required Object reason}) => 'Rule not saved. ${reason}';
	@override String staysTitle({required Object webmail}) => 'The rule stays on ${webmail}';
	@override String get staysTitleSieve => 'The rule stays on the server';
	@override String get staysBody => 'The conversations are back to sort. You find the rule in the account\'s Settings.';
	@override String get dismiss => 'Close';
	@override String count({required num n, required Object progress}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n,
		one: '${progress} · ${n} rule created',
		other: '${progress} · ${n} rules created',
	);
	@override String get listTitle => 'Rules created';
}

// Path: composizione.panel
class _Translations$composizione$panel$en extends Translations$composizione$panel$it {
	_Translations$composizione$panel$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get label => 'Message being written';
	@override String get reduce => 'Minimize';
	@override String get restore => 'Restore';
	@override String get enlarge => 'Enlarge';
	@override String get reduced => 'Message minimized';
	@override String get restored => 'Message restored';
	@override String get enlarged => 'Message enlarged';
}

// Path: etichetteAutomatiche.model
class _Translations$etichetteAutomatiche$model$en extends Translations$etichetteAutomatiche$model$it {
	_Translations$etichetteAutomatiche$model$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get preparing => 'Preparing the model';
	@override String get waitingTitle => 'Waiting for Wi-Fi';
	@override String waitingBody({required Object size}) => 'The model (${size}) downloads when you are on Wi-Fi.';
	@override String get downloadNow => 'Download now';
	@override String get downloading => 'Downloading the model';
	@override String progress({required Object received, required Object total, required Object percent}) => '${received} of ${total} · ${percent}%';
	@override String get failedTitle => 'Model download failed';
	@override String get failedOffline => 'Connection lost.';
	@override String get failedOther => 'Unexpected error.';
	@override String get retry => 'Retry';
	@override String get ready => 'Model ready';
	@override String get readyBody => 'New email gets automatic labels.';
	@override String get readySnackbar => 'Automatic labels ready';
	@override String get dismiss => 'OK';
	@override String confirmTitle({required Object size}) => 'Download ${size} over cellular?';
	@override String get confirmWait => 'Wait for Wi-Fi';
}

// Path: cerca.provider
class _Translations$cerca$provider$en extends Translations$cerca$provider$it {
	_Translations$cerca$provider$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String searching({required Object name}) => 'Also searching ${name}…';
	@override String unreachable({required Object name}) => 'Local results only: ${name} can\'t be reached';
	@override String capped({required Object n, required Object name}) => 'Showing the first ${n} results from ${name}';
	@override String get retry => 'Press Enter in the field to try again.';
	@override String get more => 'Show more';
	@override String get reconnect => 'It needs to be reconnected: sign in again from the notice in the mail list.';
	@override String get later => 'The provider asked for a pause: try again in a few minutes.';
}

// Path: conflitti.values
class _Translations$conflitti$values$en extends Translations$conflitti$values$it {
	_Translations$conflitti$values$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get read => 'read';
	@override String get unread => 'unread';
	@override String get starred => 'starred';
	@override String get unstarred => 'not starred';
	@override String get inbox => 'in the inbox';
	@override String get archive => 'archived';
	@override String get trash => 'in the Trash';
	@override String labeled({required Object name}) => 'labelled ${name}';
	@override String unlabeled({required Object name}) => 'not labelled ${name}';
	@override String get snoozed => 'snoozed';
}

// Path: regole.trait
class _Translations$regole$trait$en extends Translations$regole$trait$it {
	_Translations$regole$trait$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String from({required Object value}) => 'from: ${value}';
	@override String to({required Object value}) => 'to: ${value}';
	@override String subject({required Object value}) => 'subject contains “${value}”';
	@override String get hasAttachment => 'has an attachment';
	@override String words({required Object value}) => 'contains the words “${value}”';
	@override String withoutWords({required Object value}) => 'does not contain the words “${value}”';
	@override String get otherCondition => 'another condition';
	@override String applyLabel({required Object value}) => 'apply label ${value}';
	@override String get archive => 'archive';
	@override String get star => 'star';
	@override String get markRead => 'mark as read';
	@override String get delete => 'delete';
	@override String forward({required Object value}) => 'forward to ${value}';
	@override String get otherAction => 'another action';
	@override String get everyMessage => 'every message';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appTitle' => 'Postino',
			'postaUnificata' => 'All inboxes',
			'postaInArrivo' => 'Inbox',
			'account' => 'Accounts',
			'accountCount' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} account', other: '${n} accounts', ), 
			'sidebar.close' => 'Close the sidebar',
			'sidebar.open' => 'Open the sidebar',
			'listWidth.label' => 'List width',
			'listWidth.value' => ({required Object px}) => '${px} pixels',
			'listWidth.reset' => 'Back to the initial width',
			'drawerAccount' => ({required Object address}) => 'Account ${address}',
			'cestino' => 'Trash',
			'onboarding.body' => 'All your mailboxes in one place.',
			'onboarding.connectGmail' => 'Connect Gmail',
			'onboarding.connectOutlook' => 'Connect Outlook',
			'onboarding.connectIcloud' => 'Connect iCloud',
			'onboarding.connectImap' => 'Other IMAP',
			'onboarding.back' => 'Back',
			'onboarding.resume' => 'I already use Postino',
			'onboarding.resumeTitle' => 'Pick up from another device',
			'onboarding.resumeBody' => 'Choose the same space and the same account as on the other device. You\'ll then need its pairing code.\n\nNot sure which? On the other device open Settings › “Sync to…”.\n\nPostino does not ask for access to your mail.',
			'onboarding.resumeAccounts' => 'Getting your accounts…',
			'onboarding.resumePlain' => ({required Object service}) => 'The settings on ${service} come from a version of Postino that is too old. Update Postino on the other device, then try again.',
			'onboarding.resumeNewer' => ({required Object service}) => 'The settings on ${service} come from a newer version of Postino. Update Postino on this device, then try again.',
			'onboarding.resumeDamaged' => ({required Object service}) => 'The settings on ${service} cannot be read: the file is damaged. On a device already paired choose “Regenerate the key”, then try again.',
			'onboarding.emptyTitle' => 'Nothing here',
			'onboarding.emptyBody' => ({required Object service, required Object address}) => 'There are no Postino settings on ${service} for the account ${address}.\n\nYou may use another account, or another space, on the other device.',
			'onboarding.emptyBucketBody' => ({required Object address}) => 'There are no Postino Settings in ${address}.\n\nMaybe the other device uses another bucket, or another space.',
			'onboarding.emptyRetry' => 'Use another account',
			'onboarding.emptyBucketRetry' => 'Use another bucket',
			'onboarding.emptyOtherSpace' => 'Choose another space',
			'onboarding.spaceActive' => ({required Object space}) => 'Sync: ${space}',
			'onboarding.spaceTitle' => 'Sync',
			'onboarding.spaceBody' => ({required Object space}) => 'This device syncs its settings to ${space}. If you disconnect the space, the file stays there for your other devices.',
			'onboarding.spaceDisconnect' => 'Disconnect',
			'onboarding.spaceOtherAccount' => ({required Object address}) => 'You chose another account: this space belongs to ${address}. To change it, disconnect the space, then choose “I already use Postino”.',
			'daRicollegare.title' => ({required Object name}) => '${name} needs signing in again',
			'daRicollegare.message' => 'Google no longer accepts the sign-in. Mail stays readable but won\'t update until you sign in.',
			'daRicollegare.signIn' => 'Sign in',
			'daRicollegare.status' => 'Needs signing in',
			'daRicollegare.microsoftMessage' => 'Microsoft no longer accepts the sign-in. Mail stays readable but won\'t update until you sign in.',
			'daRicollegare.passwordMessage' => 'The server no longer accepts the password. Your mail stays readable but won\'t update until you sign in.',
			'connect.title' => 'Couldn\'t connect',
			'connect.missingSetting' => ({required Object setting}) => '${setting} is missing: start Postino with --dart-define=${setting}=… (see README).',
			'connect.offline' => 'No connection: try again when you are online.',
			'connect.missingPermission' => 'Gmail access is required: try again and keep the permission to read and manage your mail ticked.',
			'connect.missingPermissionMicrosoft' => 'Permission to read and send your mail is required: try again and keep it ticked.',
			'connect.wrongAccount' => ({required Object address}) => 'You picked a different account: to reconnect ${address}, pick that account.',
			'connect.failed' => 'Something went wrong: try again.',
			'connect.alreadyConnected' => 'This Account is already connected.',
			'connect.adminConsent' => 'Your organization requires an administrator\'s approval to use Postino.',
			'connect.organizationPolicy' => 'Your organization does not allow sign-in from this app or this device.',
			'aggiornamenti.available' => ({required Object version}) => 'Postino ${version} is available',
			'aggiornamenti.update' => 'Update',
			'aggiornamenti.dismiss' => 'Dismiss',
			'offline.title' => 'You\'re offline',
			'offline.message' => 'Mail will update when the network is back.',
			'syncStatus.running' => 'Syncing…',
			'syncStatus.now' => 'Updated just now',
			'syncStatus.minutesAgo' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Updated ${n} minute ago', other: 'Updated ${n} minutes ago', ), 
			'syncStatus.at' => ({required Object time}) => 'Updated at ${time}',
			'syncStatus.on' => ({required Object date}) => 'Updated on ${date}',
			'syncStatus.offline' => 'Offline',
			'syncStatus.offlineAt' => ({required Object time}) => 'Offline · updated at ${time}',
			'syncStatus.offlineOn' => ({required Object date}) => 'Offline · updated on ${date}',
			'syncStatus.failed' => 'Couldn\'t update',
			'syncStatus.retry' => 'Retry',
			'syncStatus.refresh' => 'Refresh mail',
			'syncStatus.done' => 'Mail updated',
			'list.loading' => 'Loading messages',
			'list.emptyTitle' => 'Nothing new',
			'list.emptyBody' => 'Messages show up here as they arrive.',
			'list.yesterday' => 'Yesterday',
			'list.unread' => 'Unread',
			'list.starred' => 'starred',
			'list.account' => ({required Object name}) => 'account ${name}',
			'list.messages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} message', other: '${n} messages', ), 
			'sezioni.starred' => 'Starred',
			'sezioni.unread' => 'Unread',
			'sezioni.read' => 'Read',
			'sezioni.heading' => ({required num n, required Object title}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${title}, ${n} conversation', other: '${title}, ${n} conversations', ), 
			'sezioni.showAll' => 'Show all',
			'sezioni.showAllLabel' => ({required Object n, required Object title}) => 'Show all ${n} ${title}',
			'sezioni.scopeAll' => 'all',
			'smistamento.start' => 'Sort',
			'smistamento.startLabel' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Sort ${n} unread conversation', other: 'Sort ${n} unread conversations', ), 
			'smistamento.progress' => ({required Object n, required Object total}) => '${n} of ${total}',
			'smistamento.progressBar' => 'Conversations sorted',
			'smistamento.exit' => 'Leave sorting',
			'smistamento.undo' => 'Undo last action',
			'smistamento.undone' => 'Undone',
			'smistamento.undoFailed' => 'Couldn\'t undo: the conversation is still in the Trash. Check your connection.',
			'smistamento.undoRetry' => 'Retry',
			'smistamento.skip' => 'Skip',
			'smistamento.reply' => 'Reply now',
			'smistamento.open' => 'Tap to read it all',
			'smistamento.attachments' => 'With attachments',
			'smistamento.loading' => 'Loading unread conversations',
			'smistamento.card' => ({required Object progress, required Object card}) => '${progress}: ${card}',
			'smistamento.done' => 'Done for today',
			'smistamento.emptyTitle' => 'Nothing to sort',
			'smistamento.emptyBody' => 'There are no unread conversations.',
			'smistamento.back' => 'Back to mail',
			'smistamento.summary' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} conversation sorted.', other: '${n} conversations sorted.', ), 
			'smistamento.summaryTime' => ({required num n, required Object minutes}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} conversation sorted in ${minutes} minutes.', other: '${n} conversations sorted in ${minutes} minutes.', ), 
			'smistamento.outcomes.archived' => 'Archived',
			'smistamento.outcomes.read' => 'Marked as read',
			'smistamento.outcomes.starred' => 'Starred',
			'smistamento.outcomes.unstarred' => 'Unstarred',
			'smistamento.outcomes.labelled' => 'Labeled',
			'smistamento.outcomes.deleted' => 'Deleted',
			'smistamento.outcomes.replied' => 'Replied',
			'smistamento.outcomes.skipped' => 'Skipped',
			'smistamento.outcomes.snoozed' => 'Snoozed',
			'smistamento.announce.archived' => 'Archived',
			'smistamento.announce.read' => 'Marked as read',
			'smistamento.announce.starred' => 'Star added',
			'smistamento.announce.unstarred' => 'Star removed',
			'smistamento.announce.labelled' => 'Labels changed',
			'smistamento.announce.deleted' => 'Deleted',
			'smistamento.announce.replied' => 'Reply sent',
			'smistamento.announce.skipped' => 'Skipped',
			'smistamento.announce.snoozed' => 'Snoozed',
			'smistamento.next' => 'Conversation left the inbox',
			'smistamento.rule.offer' => 'Create a rule for this sender?',
			'smistamento.rule.offerAction' => 'Create rule',
			'smistamento.rule.offerDismiss' => 'Not now',
			'smistamento.rule.sentence' => ({required Object sender, required Object actions}) => 'When a message arrives from ${sender}: ${actions}.',
			'smistamento.rule.futureDeleted' => ({required Object sender}) => 'Future messages from ${sender} go to the Trash too.',
			'smistamento.rule.cards' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'It applies now to ${n} conversation still to sort, which leaves this session.', other: 'It applies now to ${n} conversations still to sort, which leave this session.', ), 
			'smistamento.rule.noCards' => 'None of the conversations still to sort match it: it works for new messages.',
			'smistamento.rule.create' => 'Create',
			'smistamento.rule.edit' => 'Edit',
			'smistamento.rule.created' => 'Rule created',
			'smistamento.rule.createdLate' => 'Rule created: it works for new messages, no conversation was moved.',
			'smistamento.rule.failedLate' => ({required Object reason}) => 'Rule not saved. ${reason}',
			'smistamento.rule.staysTitle' => ({required Object webmail}) => 'The rule stays on ${webmail}',
			'smistamento.rule.staysTitleSieve' => 'The rule stays on the server',
			'smistamento.rule.staysBody' => 'The conversations are back to sort. You find the rule in the account\'s Settings.',
			'smistamento.rule.dismiss' => 'Close',
			'smistamento.rule.count' => ({required num n, required Object progress}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${progress} · ${n} rule created', other: '${progress} · ${n} rules created', ), 
			'smistamento.rule.listTitle' => 'Rules created',
			'conversazione.selectTitle' => 'Select a conversation',
			'conversazione.selectBody' => 'Pick a conversation from the list to read it here.',
			'conversazione.to' => ({required Object recipients}) => 'to ${recipients}',
			'conversazione.loading' => 'Loading…',
			'conversazione.offline' => 'Body not available offline',
			'conversazione.failed' => 'Body not available',
			'conversazione.retry' => 'Retry',
			'conversazione.imagesBlocked' => 'Remote images blocked',
			'conversazione.showImages' => 'Show images',
			'conversazione.alwaysFromSender' => 'Always from this sender',
			'conversazione.me' => 'me',
			'conversazione.from' => 'From',
			'conversazione.toLabel' => 'To',
			'conversazione.date' => 'Date',
			'conversazione.receivedOn' => 'Received on',
			'conversazione.imagesBlockedBody' => 'Loading them would tell the sender you opened the message.',
			'conversazione.toCc' => ({required Object recipients, required Object cc}) => 'to ${recipients}, cc ${cc}',
			'conversazione.cc' => 'Cc',
			'conversazione.showQuoted' => 'Show quoted text',
			'conversazione.blockedImage' => 'Blocked image',
			'conversazione.announcement' => ({required num n, required Object subject}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${subject}, ${n} message', other: '${subject}, ${n} messages', ), 
			'conversazione.important' => 'Important',
			'conversazione.attachmentOpen' => 'Open',
			'conversazione.attachmentDownloading' => ({required Object percent}) => 'Downloading… ${percent}%',
			'conversazione.attachmentCancel' => 'Cancel download',
			'conversazione.attachmentOffline' => 'Offline: attachment not downloaded yet',
			'conversazione.attachmentFailed' => 'Download failed',
			'conversazione.attachmentMore' => 'More actions',
			'conversazione.attachmentSave' => 'Save…',
			'conversazione.attachmentSaveFailed' => 'Save failed',
			'conversazione.attachmentExecutable' => 'Executable: Postino won\'t open it. Save it only if you trust the sender',
			'conversazione.attachmentUntitled' => 'Untitled attachment',
			'conversazione.reply' => 'Reply',
			'conversazione.replyAll' => 'Reply all',
			'conversazione.forward' => 'Forward',
			'conversazione.forwardUnavailable' => 'Cannot forward: message not downloaded',
			'conversazione.messageActions' => 'Message actions',
			'conversazione.viewOriginal' => 'View original',
			'conversazione.originalTitle' => 'Original message',
			'conversazione.linkWarningTitle' => 'This link goes to a different site',
			'conversazione.linkWarningBody' => ({required Object domain}) => 'The link\'s text shows an address other than the real one. If you open it, you go to ${domain}.',
			'conversazione.linkUnverifiedBody' => ({required Object domain}) => 'Where this link goes cannot be verified. If you open it, you go to ${domain}.',
			'conversazione.linkWarningPunycode' => 'The site\'s name uses special characters (punycode): it may imitate another one.',
			'conversazione.linkOpen' => 'Open the link',
			'conversazione.linkCancel' => 'Don\'t open',
			'composizione.title' => 'New message',
			'composizione.write' => 'Compose',
			'composizione.from' => 'From',
			'composizione.to' => 'To',
			'composizione.cc' => 'Cc',
			'composizione.bcc' => 'Bcc',
			'composizione.subject' => 'Subject',
			'composizione.body' => 'Write your message',
			'composizione.close' => 'Close',
			'composizione.bold' => 'Bold',
			'composizione.italic' => 'Italic',
			'composizione.underline' => 'Underline',
			'composizione.strikethrough' => 'Strikethrough',
			'composizione.link' => 'Link',
			'composizione.bulletList' => 'Bulleted list',
			'composizione.numberedList' => 'Numbered list',
			'composizione.linkUrl' => 'Link address',
			'composizione.insert' => 'Insert',
			'composizione.cancel' => 'Cancel',
			'composizione.editor' => 'Message body',
			'composizione.draftNotFound' => 'Draft not found',
			'composizione.draftWithAttachments' => 'This draft has attachments: edit it from the client that created it',
			'composizione.draftReply' => 'This Draft is a reply: edit it from the client that created it',
			'composizione.send' => 'Send',
			'composizione.queued' => 'Waiting to send',
			'composizione.undo' => 'Undo',
			'composizione.tooLarge' => ({required Object mb}) => 'The message exceeds the ${mb} MB limit of the Provider',
			'composizione.sendFailed' => 'Sending failed: try again',
			'composizione.offlineAttachments' => 'You are offline: the forwarded attachments are not downloaded yet, try again online',
			'composizione.noRecipient' => 'Add at least one recipient',
			'composizione.forwardedAttachments' => 'Attachments',
			'composizione.attach' => 'Attach file',
			'composizione.removeAttachment' => 'Remove',
			'composizione.quotedName' => ({required Object name}) => '“${name}”',
			'composizione.attachmentTooLarge' => ({required num n, required Object names, required Object mb}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${names} not attached: the message would exceed the ${mb} MB limit of the Provider', other: '${names} not attached: the message would exceed the ${mb} MB limit of the Provider', ), 
			'composizione.attachFailed' => ({required Object name}) => '“${name}” not attached: the file could not be read',
			'composizione.attachPickFailed' => 'The file picker could not be opened',
			'composizione.suggestions' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} suggestion', other: '${n} suggestions', ), 
			'composizione.draftSaved' => 'Draft saved',
			'composizione.reopen' => 'Reopen',
			'composizione.draftNotSaved' => 'Draft not saved: keep it open, or the text is lost',
			'composizione.panel.label' => 'Message being written',
			'composizione.panel.reduce' => 'Minimize',
			'composizione.panel.restore' => 'Restore',
			'composizione.panel.enlarge' => 'Enlarge',
			'composizione.panel.reduced' => 'Message minimized',
			'composizione.panel.restored' => 'Message restored',
			'composizione.panel.enlarged' => 'Message enlarged',
			'bozze.title' => 'Drafts',
			'bozze.emptyTitle' => 'No drafts',
			'bozze.emptyBody' => 'Drafts you write stay here until you send them.',
			'inviati.title' => 'Sent',
			'inviati.waiting' => 'Waiting to send',
			'inviati.offline' => 'Outgoing, waiting for network',
			'inviati.failed' => 'Sending failed',
			'inviati.retry' => 'Retry',
			'inviati.emptyTitle' => 'No sent messages',
			'inviati.emptyBody' => 'Messages you send show up here.',
			'impostazioni.title' => 'Settings',
			'impostazioni.deviceSection' => 'Device',
			'impostazioni.device' => 'Device settings',
			'impostazioni.launchAtLogin' => 'Launch at login',
			'impostazioni.launchAtLoginBody' => 'Postino opens when you log in and stays in the tray, so mail keeps arriving.',
			'impostazioni.launchAtLoginFailed' => 'The system did not accept the change. Try again, or check the login items in the system settings.',
			'impostazioni.immediateNotifications' => 'Immediate notifications',
			'impostazioni.immediateNotificationsBody' => 'New mail arrives in real time, even with Postino closed. In exchange a fixed notification stays and Postino asks not to be limited by battery optimization: it uses more battery. Off, new mail is checked about every 15 minutes.',
			'impostazioni.immediateNotificationsBodySettings' => 'New mail arrives in real time, even with Postino closed. In exchange a fixed notification stays and Postino opens the battery optimization settings, where you choose not to optimize Postino: it uses more battery. Off, new mail is checked about every 15 minutes.',
			'impostazioni.immediateNotificationsFailed' => 'The system did not start the immediate notifications. Try again.',
			'impostazioni.checkForUpdates' => 'Check for updates',
			'impostazioni.checkForUpdatesBody' => 'Look for a new version of Postino now.',
			'impostazioni.privacy' => 'Privacy policy',
			'impostazioni.versionLabel' => ({required Object version, required Object build}) => 'Postino ${version} (build ${build})',
			'impostazioni.versionDevelopment' => 'Postino · development',
			'impostazioni.upToDate' => 'Postino is up to date.',
			'impostazioni.checkFound' => 'A new version of Postino is available.',
			'impostazioni.notifications' => 'Notifications',
			'impostazioni.notificationsAllowed' => 'Allowed',
			'impostazioni.notificationsDenied' => 'Not allowed: new mail arrives without an alert.',
			'impostazioni.notificationsAllow' => 'Allow',
			'impostazioni.notificationActionFirst' => 'First notification action',
			'impostazioni.notificationActionSecond' => 'Second notification action',
			'impostazioni.notificationActionNone' => 'None',
			'impostazioni.syncSection' => 'Sync',
			'impostazioni.syncTitle' => 'Sync to…',
			'impostazioni.syncNone' => 'None',
			'impostazioni.syncDrive' => 'Google Drive',
			'impostazioni.syncDropbox' => 'Dropbox',
			'impostazioni.syncS3' => 'S3 object storage',
			'impostazioni.syncDriveWhere' => 'In a hidden folder',
			'impostazioni.syncDropboxWhere' => 'In a visible folder, for Postino only',
			'impostazioni.syncS3Where' => 'For experts: a bucket of yours, for example on Cloudflare R2',
			'impostazioni.syncNoneWhere' => 'Settings stay on this device',
			'impostazioni.syncRowReconnect' => 'Reconnect or change account',
			'impostazioni.syncRowReconnectS3' => 'Reconnect or change bucket',
			'impostazioni.syncRowBusy' => 'Continue in the browser…',
			'impostazioni.syncRowOpens' => 'Opens in the browser',
			'impostazioni.syncRowOpensForm' => 'Opens a form',
			'impostazioni.syncBody' => 'Postino\'s settings (for example the automatic labels) and the Accounts\' credentials are saved encrypted in a file in the cloud space you choose. The key stays on your devices.',
			'impostazioni.syncNoneAbout' => 'Any account will do, even one whose mail you do not use in Postino.',
			'impostazioni.syncDriveAbout' => 'The file is hidden in your Google Drive. Postino asks Google only for access to that hidden space, not to your files nor your mail.',
			'impostazioni.syncDropboxAbout' => 'The file postino-settings.json is in Postino\'s folder in your Dropbox: do not move or delete it. Postino can open only that folder, not your other files.',
			'impostazioni.syncS3About' => 'The file postino-settings.json is in your bucket: do not delete it. The keys of the bucket stay in this device\'s keychain: on every other device you enter them again.',
			'impostazioni.syncChooserTitle' => 'Sync to',
			'impostazioni.syncCancel' => 'Cancel',
			'impostazioni.syncBusy' => ({required Object service}) => 'Connecting to ${service}…',
			'impostazioni.syncDenied' => 'Google did not grant access to the hidden Drive space. Syncing stays as it was.',
			'impostazioni.syncOffline' => 'You are offline. Try again when the network is back.',
			'impostazioni.syncNoAnswer' => ({required Object service}) => '${service} is not answering. Check the network, then try again.',
			'impostazioni.syncFailed' => ({required Object service}) => 'Could not connect ${service}. Try again.',
			'impostazioni.syncFull' => ({required Object service}) => 'Your ${service} is full. Free some space, then try again: until then the changes stay here.',
			'impostazioni.syncUnreachable' => ({required Object service}) => '${service} is not answering. Postino tries again by itself shortly.',
			'impostazioni.syncRateLimited' => ({required Object service}) => '${service} got too many requests. Postino tries again by itself shortly.',
			'impostazioni.syncConflict' => 'Another device is saving the settings. Postino tries again by itself shortly.',
			'impostazioni.syncBusyService' => ({required Object service}) => '${service} got too many requests. Try again shortly.',
			'impostazioni.syncDamaged' => ({required Object service}) => 'The file on ${service} is not encrypted or is damaged: Postino does not use it. If it is there by mistake, choose “Regenerate the key” to replace it with this device\'s settings.',
			'impostazioni.syncDisconnectFailed' => 'Could not disconnect the space. Try again.',
			'impostazioni.syncReconnectTitle' => 'Sync space to reconnect',
			'impostazioni.syncReconnectBody' => ({required Object service}) => 'Postino has no access to its file on ${service}. Reconnect the space: until then the changes stay here. Your mail keeps working.',
			'impostazioni.syncReconnect' => 'Reconnect',
			'impostazioni.syncChangeTitle' => 'Change the sync space?',
			'impostazioni.syncChangeMessage' => ({required Object from, required Object to}) => 'This device moves from ${from} to ${to}. Its settings are merged with those it finds in the new space.',
			'impostazioni.syncChangeNote' => 'The other devices stay on the previous space until you move them too. The file in the previous space stays there, encrypted.',
			'impostazioni.syncChangeConfirm' => 'Change space',
			'impostazioni.syncDoneAt' => ({required Object time}) => 'Settings synced at ${time}',
			'impostazioni.syncDoneOn' => ({required Object date}) => 'Settings synced on ${date}',
			'impostazioni.syncCycleFailed' => 'Settings not synced',
			'impostazioni.syncCycleReason' => ({required Object reason}) => 'Reason: ${reason}',
			'impostazioni.syncPairOther' => 'Pair another device',
			'impostazioni.syncPairOtherSubtitle' => 'Shows the code to enter on the new device',
			'impostazioni.syncPairShowBody' => 'On the new device open “Sync to…” and connect this same space, with the same account, then scan this QR, or type or paste the code. Whoever has the code can read the synced settings: do not share it.',
			'impostazioni.syncPairQrLabel' => 'QR of the pairing code',
			'impostazioni.syncPairCodeLabel' => 'Pairing code',
			'impostazioni.syncPairClosesIn' => ({required Object time}) => 'Closes in ${time}',
			'impostazioni.syncPairClosesInSeconds' => ({required Object seconds}) => 'The code closes in ${seconds} seconds',
			'impostazioni.syncPairCaptured' => 'The code is hidden while the screen is recorded or mirrored.',
			'impostazioni.syncPairClose' => 'Close',
			'impostazioni.syncPairNoKey' => 'Nothing to pair yet: this device\'s settings have not been synced yet.',
			'impostazioni.syncPairEnter' => 'Enter the code',
			'impostazioni.syncPairEnterTitle' => 'Pair this device',
			'impostazioni.syncPairEnterBody' => 'On a device already paired open “Sync to…” › “Pair another device”, then type or paste the code here. Both devices must sync to the same space.',
			'impostazioni.syncPairEnterField' => 'Pairing code',
			'impostazioni.syncPairEnterHelper' => 'It starts with P1. Spaces and dashes do not matter.',
			'impostazioni.syncPairEnterConfirm' => 'Pair',
			'impostazioni.syncPairEnterCancel' => 'Cancel',
			'impostazioni.syncPairScan' => 'Scan the QR',
			'impostazioni.syncPairScanBody' => 'Point the camera at the QR the paired device shows in “Sync to…” › “Pair another device”.',
			'impostazioni.syncPairScanPreview' => 'Camera viewfinder',
			'impostazioni.syncPairScanInvalid' => 'This QR is not a valid pairing code. Scan the one in “Pair another device”, on a device that syncs to the same space in “Sync to…”.',
			'impostazioni.syncPairCameraDenied' => 'Postino may not use the camera. Allow it in the system settings, or type the code.',
			'impostazioni.syncPairCameraUnavailable' => 'The camera is not available. Type the code.',
			'impostazioni.syncPairType' => 'Type the code',
			'impostazioni.syncPairBusy' => 'Checking the code…',
			'impostazioni.syncPairInvalid' => 'Invalid code. Check you copied all of it, and that both devices sync to the same space in “Sync to…”.',
			'impostazioni.syncPairNothing' => 'There are no encrypted settings in the space to pair with yet: this device makes its own key at its first sync.',
			'impostazioni.syncPairFailed' => ({required Object reason}) => 'Pairing failed. Reason: ${reason}',
			'impostazioni.syncPairNeededTitle' => 'This device is not paired',
			'impostazioni.syncPairNeededBody' => 'The settings in the space are encrypted. Pair it with the code of a device that syncs to this space: until then the changes stay here.',
			'impostazioni.syncKeyInvalidTitle' => 'Sync key no longer valid',
			'impostazioni.syncKeyInvalidBody' => 'The settings in the space are encrypted with another key. Pair this device again: the changes made here stay and upload afterwards.',
			'impostazioni.syncRegenerate' => 'Regenerate the key',
			'impostazioni.syncRegenerateSubtitle' => 'The other devices will have to be paired again',
			'impostazioni.syncRegenerateTitle' => 'Regenerate the sync key?',
			'impostazioni.syncRegenerateMessage' => 'Postino makes a new key and encrypts the settings in the space with it. The other devices will have to be paired again.',
			'impostazioni.syncRegenerateNote' => 'If the settings in the space can be read, they are merged with this device\'s first. If they cannot (key lost or file damaged), they are replaced by this device\'s: what was in the space and is not here is lost.',
			'impostazioni.syncRegenerateConfirm' => 'Regenerate',
			'impostazioni.syncRegenerateCancel' => 'Cancel',
			'impostazioni.fileSection' => 'Export and import',
			'impostazioni.fileExport' => 'Export settings…',
			'impostazioni.fileExportSubtitle' => 'Save Postino\'s settings to a file',
			'impostazioni.fileImport' => 'Import settings…',
			'impostazioni.fileImportSubtitle' => 'Merges an exported file into this device\'s settings',
			'impostazioni.fileBody' => 'The file is not encrypted: it holds the Accounts\' addresses and the automatic labels, never passwords or sign-ins. After the import, new Accounts must be reconnected.',
			'impostazioni.fileExported' => 'Settings exported',
			'impostazioni.fileExportFailed' => 'Export failed. Try again.',
			'impostazioni.fileImported' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, zero: 'Nothing to import: the settings here are already up to date', one: '${n} entry imported', other: '${n} entries imported', ), 
			'impostazioni.fileImportFailed' => 'Import failed',
			'impostazioni.fileImportFailedBody' => 'The file cannot be read or holds no Postino settings. This device\'s settings have not changed.',
			'impostazioni.deletesCopiedCode' => 'Delete the message after copying its code',
			'impostazioni.deletesCopiedCodeBody' => 'When you copy an access code, its message goes to the Trash. Off, the message stays.',
			'bucket.title' => 'S3 object storage',
			'bucket.body' => 'You need a private bucket, with keys that open only that one. With Cloudflare R2, create an «Object Read & Write» token limited to the bucket.',
			'bucket.endpoint' => 'Endpoint',
			'bucket.endpointHelper' => 'For example https://<account>.r2.cloudflarestorage.com',
			'bucket.name' => 'Bucket',
			'bucket.accessKeyId' => 'Access Key ID',
			'bucket.secretAccessKey' => 'Secret Access Key',
			'bucket.showSecret' => 'Show the key',
			'bucket.hideSecret' => 'Hide the key',
			'bucket.advanced' => 'Advanced',
			'bucket.region' => 'Region',
			'bucket.regionHelper' => 'With Cloudflare R2, leave auto.',
			'bucket.connect' => 'Test and connect',
			'bucket.connecting' => 'Testing the bucket…',
			'bucket.cancel' => 'Cancel',
			'bucket.invalidEndpoint' => 'Enter the address of the service, with nothing after the bucket name.',
			'bucket.insecureEndpoint' => 'An https:// address is needed: Postino does not use unencrypted connections.',
			'bucket.otherBucket' => 'The address ends with a different bucket from the one below.',
			'bucket.invalidName' => 'Enter the bucket name: 3 to 63 letters, digits, dots and hyphens.',
			'bucket.invalidRegion' => 'Enter the region, for example auto or eu-west-1.',
			'bucket.invalidKey' => 'Paste the whole key, without spaces.',
			'bucket.wrongKeys' => 'The service does not accept these keys. Check the Access Key ID and the Secret Access Key.',
			'bucket.missing' => 'This bucket does not exist. Check the name and the endpoint.',
			'bucket.denied' => 'These keys cannot read and write in the bucket. With Cloudflare R2 you need an «Object Read & Write» token that includes this bucket.',
			'bucket.wrongRegion' => 'The region is not the bucket\'s. Correct it in «Advanced».',
			'bucket.clock' => 'The time on this device is wrong, so the service refuses the requests. Correct it in the system settings, then try again.',
			'bucket.unconditional' => 'This service does not stop two devices from overwriting each other: Postino cannot use it.',
			'bucket.unreachable' => 'The endpoint does not answer. Check the address and the network, then try again.',
			'bucket.failed' => 'The bucket test failed. Check that the endpoint is the one of the S3 API, then try again.',
			'segnalazione.action' => 'Report a problem',
			'segnalazione.subject' => 'Problem in Postino',
			'segnalazione.intro' => 'Describe here what went wrong. Below is Postino\'s error log: it has no passwords or tokens, read it before sending.',
			'segnalazione.crashTitle' => 'Postino closed unexpectedly',
			'segnalazione.crashBody' => 'Do you want to report the problem? A draft opens with the error log: you read it and decide whether to send it.',
			'segnalazione.crashConfirm' => 'Report',
			'segnalazione.crashDismiss' => 'Not now',
			'tray.open' => 'Open Postino',
			'tray.quit' => 'Quit',
			'selettoreEtichette.button' => 'Labels',
			'selettoreEtichette.menuItem' => 'Labels…',
			'selettoreEtichette.close' => 'Close labels',
			'selettoreEtichette.search' => 'Search or create a label',
			'selettoreEtichette.nestHelp' => 'Use “/” to nest it, e.g. Projects/Postino.',
			'selettoreEtichette.create' => ({required Object name}) => 'Create “${name}”',
			'selettoreEtichette.selected' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, zero: 'Labels, none selected', one: 'Labels, ${n} selected', other: 'Labels, ${n} selected', ), 
			'selettoreEtichette.empty' => 'No labels',
			'selettoreEtichette.removed' => ({required Object name}) => 'Label “${name}” removed',
			'selettoreEtichette.undo' => 'Undo',
			'selettoreEtichette.remove' => ({required Object name}) => 'Remove label ${name}',
			'selettoreEtichette.errorEmpty' => 'Type a name for the label.',
			'selettoreEtichette.errorEmptyLevel' => 'Every level needs a name: no “/” at the start, at the end or doubled.',
			'selettoreEtichette.errorDuplicate' => 'A label with this name already exists.',
			'notificheEtichette.title' => 'Notifications',
			'notificheEtichette.page' => ({required Object account}) => 'Settings · ${account}',
			'notificheEtichette.intro' => 'Choose the labels that notify you of new mail on this device.',
			'notificheEtichette.labels' => 'Labels',
			'notificheEtichette.spam' => 'Spam',
			'notificheEtichette.semantics' => ({required Object label, required Object account}) => '${label}, ${account}',
			'etichetteAutomatiche.title' => 'Automatic labels',
			'etichetteAutomatiche.page' => ({required Object account}) => 'Settings · ${account}',
			'etichetteAutomatiche.intro' => 'A model running on your device assigns labels to incoming email.\nIt only applies to new email that arrives after you turn it on.\nEach email gets at most one label, and email that already has one is skipped.\nThe label is written to Gmail.',
			'etichetteAutomatiche.labels' => 'Labels',
			'etichetteAutomatiche.empty' => 'No labels: create one to start.',
			'etichetteAutomatiche.automatic' => 'Automatic',
			'etichetteAutomatiche.description' => 'Description (optional)',
			'etichetteAutomatiche.descriptionHelp' => 'Describe which email goes here, e.g. invoices and receipts from suppliers',
			'etichetteAutomatiche.descriptionSaved' => 'Description saved',
			'etichetteAutomatiche.create' => 'Create label',
			'etichetteAutomatiche.createTitle' => 'Create label',
			'etichetteAutomatiche.createName' => 'Label name',
			'etichetteAutomatiche.createHelp' => 'Use “/” to nest it, e.g. Projects/Postino.',
			'etichetteAutomatiche.createAction' => 'Create',
			'etichetteAutomatiche.createCancel' => 'Cancel',
			'etichetteAutomatiche.createFailed' => 'The label could not be created. Check your connection and try again.',
			'etichetteAutomatiche.errorEmpty' => 'Type a name for the label.',
			'etichetteAutomatiche.errorEmptyLevel' => 'Every level needs a name: no “/” at the start, at the end or doubled.',
			'etichetteAutomatiche.errorDuplicate' => 'A label with this name already exists.',
			'etichetteAutomatiche.model.preparing' => 'Preparing the model',
			'etichetteAutomatiche.model.waitingTitle' => 'Waiting for Wi-Fi',
			'etichetteAutomatiche.model.waitingBody' => ({required Object size}) => 'The model (${size}) downloads when you are on Wi-Fi.',
			'etichetteAutomatiche.model.downloadNow' => 'Download now',
			'etichetteAutomatiche.model.downloading' => 'Downloading the model',
			'etichetteAutomatiche.model.progress' => ({required Object received, required Object total, required Object percent}) => '${received} of ${total} · ${percent}%',
			'etichetteAutomatiche.model.failedTitle' => 'Model download failed',
			'etichetteAutomatiche.model.failedOffline' => 'Connection lost.',
			'etichetteAutomatiche.model.failedOther' => 'Unexpected error.',
			'etichetteAutomatiche.model.retry' => 'Retry',
			'etichetteAutomatiche.model.ready' => 'Model ready',
			'etichetteAutomatiche.model.readyBody' => 'New email gets automatic labels.',
			'etichetteAutomatiche.model.readySnackbar' => 'Automatic labels ready',
			'etichetteAutomatiche.model.dismiss' => 'OK',
			'etichetteAutomatiche.model.confirmTitle' => ({required Object size}) => 'Download ${size} over cellular?',
			'etichetteAutomatiche.model.confirmWait' => 'Wait for Wi-Fi',
			'notifiche.channel' => 'New mail',
			'notifiche.open' => 'Open',
			'notifiche.permissionTitle' => 'New mail notifications',
			'notifiche.permissionBody' => 'Postino lets you know when a message arrives, with its sender, subject and preview. The system will ask for your permission.',
			'notifiche.permissionAllow' => 'Continue',
			'notifiche.permissionLater' => 'Not now',
			'notifiche.newMessages' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} new message', other: '${n} new messages', ), 
			'notifiche.listeningChannel' => 'Postino listening',
			'notifiche.listeningTitle' => 'Postino is listening',
			'notifiche.listeningText' => 'New mail arrives in real time. Tap to open All inboxes.',
			'cerca.open' => 'Search',
			'cerca.title' => 'Search',
			'cerca.field' => 'Search mail',
			'cerca.fieldTrash' => 'Search the Trash',
			'cerca.scopeAll' => 'All Accounts',
			'cerca.idleTitle' => 'Search your mail',
			'cerca.idleBody' => 'Type a word, or use from:, to: and subject: for sender, recipients and subject. Quotes search for a phrase. Narrow down with is:unread, is:starred, has:attachment, after:2026-01-31, before:2026-02-28 and account:name.',
			'cerca.emptyTitle' => 'No results',
			'cerca.emptyBody' => 'Try other words, or just the start of a word.',
			'cerca.results' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} result', other: '${n} results', ), 
			'cerca.provider.searching' => ({required Object name}) => 'Also searching ${name}…',
			'cerca.provider.unreachable' => ({required Object name}) => 'Local results only: ${name} can\'t be reached',
			'cerca.provider.capped' => ({required Object n, required Object name}) => 'Showing the first ${n} results from ${name}',
			'cerca.provider.retry' => 'Press Enter in the field to try again.',
			'cerca.provider.more' => 'Show more',
			'cerca.provider.reconnect' => 'It needs to be reconnected: sign in again from the notice in the mail list.',
			'cerca.provider.later' => 'The provider asked for a pause: try again in a few minutes.',
			'conflitti.bannerTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: '${n} conflict', other: '${n} conflicts', ), 
			'conflitti.bannerMessage' => 'You changed some messages offline, and they changed somewhere else too.',
			'conflitti.open' => 'Review',
			'conflitti.title' => 'Conflicts',
			'conflitti.emptyTitle' => 'No conflicts',
			'conflitti.emptyBody' => 'When a message changes in two places, you\'ll find it here.',
			'conflitti.keepMine' => 'Yours',
			'conflitti.keepProvider' => 'Provider\'s',
			'conflitti.mine' => ({required Object value}) => 'Yours: ${value}',
			'conflitti.provider' => ({required Object value}) => 'Provider: ${value}',
			'conflitti.sign' => 'Conflict',
			'conflitti.signFor' => ({required Object sender, required Object time}) => 'Conflict: ${sender}, ${time}',
			'conflitti.signMessage' => 'This message changed somewhere else too. You see your version here.',
			'conflitti.account' => ({required Object name}) => 'account ${name}',
			'conflitti.noSubject' => '(no subject)',
			'conflitti.draft' => 'Draft',
			'conflitti.draftMine' => ({required Object subject, required Object body}) => 'Your version: subject ${subject}, text ${body}',
			'conflitti.draftProvider' => ({required Object subject, required Object body}) => 'Provider\'s version: subject ${subject}, text ${body}',
			'conflitti.values.read' => 'read',
			'conflitti.values.unread' => 'unread',
			'conflitti.values.starred' => 'starred',
			'conflitti.values.unstarred' => 'not starred',
			'conflitti.values.inbox' => 'in the inbox',
			'conflitti.values.archive' => 'archived',
			'conflitti.values.trash' => 'in the Trash',
			'conflitti.values.labeled' => ({required Object name}) => 'labelled ${name}',
			_ => null,
		} ?? switch (path) {
			'conflitti.values.unlabeled' => ({required Object name}) => 'not labelled ${name}',
			'conflitti.values.snoozed' => 'snoozed',
			'azioni.archive' => 'Archive',
			'azioni.delete' => 'Delete',
			'azioni.restore' => 'Restore',
			'azioni.star' => 'Star',
			'azioni.unstar' => 'Remove star',
			'azioni.markRead' => 'Mark as read',
			'azioni.markUnread' => 'Mark as unread',
			'azioni.archived' => 'Conversation archived',
			'azioni.deleted' => 'Conversation moved to Trash',
			'azioni.restored' => 'Conversation restored',
			'azioni.labelApplied' => ({required Object name}) => 'Label “${name}” applied',
			'azioni.undo' => 'Undo',
			'azioni.more' => 'More actions',
			'azioni.applyLabel' => 'Apply Label',
			'azioni.shiftKey' => 'Shift',
			'azioni.snooze' => 'Snooze',
			'azioni.snoozeChange' => 'Change time',
			'azioni.snoozeTomorrow' => 'Snooze until tomorrow',
			'azioni.cancel' => 'Cancel',
			'azioni.dismiss' => 'Close',
			'azioni.deletePermanently' => 'Delete permanently',
			'azioni.deletedPermanently' => 'Conversation deleted permanently',
			'azioni.deletePermanentlyTitle' => 'Delete this conversation permanently?',
			'azioni.deletePermanentlyBody' => 'Its messages in the Trash also disappear from the Provider. This can\'t be undone.',
			'svuotaCestino.action' => 'Empty Trash',
			'svuotaCestino.title' => ({required Object account}) => 'Empty the Trash of ${account}?',
			'svuotaCestino.body' => 'All messages in the Trash are deleted forever, even the older ones Postino doesn\'t show. This can\'t be undone.',
			'svuotaCestino.confirm' => 'Empty',
			'svuotaCestino.running' => 'Emptying the Trash…',
			'svuotaCestino.done' => 'Trash emptied',
			'svuotaCestino.interrupted' => 'The Trash is not completely empty. Try again.',
			'svuotaCestino.offline' => 'Emptying the Trash needs a connection.',
			'scorrimento.title' => 'Swipe actions',
			'scorrimento.intro' => 'Swiping a row of the list, or a card while sorting, runs an Action. The choice applies to all Accounts.',
			'scorrimento.left' => 'Swipe left',
			'scorrimento.right' => 'Swipe right',
			'scorrimento.up' => 'Swipe up (sorting only)',
			'scorrimento.down' => 'Swipe down (sorting only)',
			'scorrimento.markRead' => 'Mark as read/unread',
			'scorrimento.star' => 'Star',
			'passwordForm.icloudTitle' => 'Connect iCloud',
			'passwordForm.imapTitle' => 'Connect an IMAP Account',
			'passwordForm.reconnectTitle' => 'Reconnect the Account',
			'passwordForm.address' => 'Email address',
			'passwordForm.password' => 'Password',
			'passwordForm.appPassword' => 'App-specific password',
			'passwordForm.icloudHelp' => 'iCloud needs an app-specific password, not your Apple Account password.',
			'passwordForm.appleLink' => 'How to create an app-specific password',
			'passwordForm.manual' => 'Set up the servers manually',
			'passwordForm.imapServer' => 'IMAP server (incoming mail)',
			'passwordForm.smtpServer' => 'SMTP server (outgoing mail)',
			'passwordForm.host' => 'Host',
			'passwordForm.port' => 'Port',
			'passwordForm.ssl' => 'SSL/TLS',
			'passwordForm.starttls' => 'STARTTLS',
			'passwordForm.connect' => 'Connect',
			'passwordForm.cancel' => 'Cancel',
			'passwordForm.connecting' => 'Checking the connection',
			'passwordForm.invalidAddress' => 'Enter a full email address.',
			'passwordForm.emptyPassword' => 'Enter the password.',
			'passwordForm.invalidHost' => 'Enter the server host.',
			'passwordForm.invalidPort' => 'Enter a port between 1 and 65535.',
			'passwordForm.authRejected' => 'The server refused the address or the password.',
			'passwordForm.serverNotFound' => 'Couldn\'t find the servers for this address: enter them below.',
			'passwordForm.unreachable' => 'Server unreachable: check the connection, the host and the port.',
			'passwordForm.alreadyConnected' => 'This Account is already connected.',
			'passwordForm.useGmail' => 'For a Gmail address use «Connect Gmail».',
			'passwordForm.useMicrosoft' => 'For an Outlook.com, Hotmail, Live, MSN or Microsoft 365 work or school address use «Connect Outlook».',
			'accounts.section' => 'Accounts',
			'accounts.add' => 'Add Account',
			'accounts.gmail' => 'Gmail',
			'accounts.icloud' => 'iCloud',
			'accounts.imap' => 'IMAP',
			'accounts.microsoft' => 'Microsoft',
			'accounts.remove' => ({required Object address}) => 'Remove the Account ${address}',
			'accounts.removeTitle' => ({required Object name}) => 'Remove the Account ${name}?',
			'accounts.removeMessage' => 'The emails downloaded on this device are deleted; on the server they stay as they are.',
			'accounts.removeNote' => 'Changes not yet sent to the server are lost.',
			'accounts.removeGmailNote' => 'Postino stays among the apps authorized in your Google account: you can remove it in your Google account settings.',
			'accounts.removeSpaceNote' => 'Syncing stays on in Google Drive and also keeps, on this device, the permission for this mail. To drop it, pick Google Drive again in “Sync to…”: Postino will ask for the Drive permission only.',
			'accounts.removeSyncedNote' => 'The Account and its access are removed from all paired devices.',
			'accounts.removeConfirm' => 'Remove',
			'accounts.removeCancel' => 'Cancel',
			'posticipa.label' => 'Snoozed',
			'posticipa.emptyTitle' => 'No snoozed conversations',
			'posticipa.emptyBody' => 'When you snooze one, it waits here until its time.',
			'posticipa.title' => 'Snooze until…',
			'posticipa.close' => 'Close without snoozing',
			'posticipa.tonight' => 'This evening',
			'posticipa.tomorrowNight' => 'Tomorrow evening',
			'posticipa.tomorrow' => 'Tomorrow',
			'posticipa.monday' => 'Monday',
			'posticipa.pick' => 'Pick a date…',
			'posticipa.pickTitle' => 'Pick a date and time',
			'posticipa.confirm' => 'Snooze',
			'posticipa.cancel' => 'Cancel',
			'posticipa.past' => 'That time has already passed: pick a later one.',
			'posticipa.noMessageId' => 'You can\'t snooze this message: it has no identifier, so Postino could not bring it back.',
			'posticipa.notInInbox' => 'You can snooze only a conversation that is in the inbox.',
			'posticipa.today' => ({required Object time}) => 'today at ${time}',
			'posticipa.tomorrowAt' => ({required Object time}) => 'tomorrow at ${time}',
			'posticipa.dayAt' => ({required Object day, required Object time}) => '${day} at ${time}',
			'posticipa.done' => ({required Object when}) => 'Snoozed until ${when}',
			'posticipa.until' => ({required Object when}) => 'Back ${when}',
			'posticipa.returned' => 'Snoozed',
			'posticipa.settingsTitle' => 'Snooze times',
			'posticipa.settingsIntro' => 'When a snoozed conversation comes back. The times apply to every account, and to the notification button too. The ones already snoozed keep their time.',
			'posticipa.morning' => 'Morning',
			'posticipa.morningUse' => ({required Object time}) => '${time} · Tomorrow and Monday',
			'posticipa.evening' => 'Evening',
			'posticipa.eveningUse' => ({required Object time}) => '${time} · This evening and Tomorrow evening',
			'posticipa.dismiss' => 'Close',
			'regole.title' => 'Rules',
			'regole.page' => ({required Object account, required Object provider}) => '${account} · ${provider}',
			'regole.intro' => 'They are Gmail filters: they work with your devices off too, and the webmail shows the same.',
			'regole.listTitle' => ({required Object account}) => 'Rules of ${account}',
			'regole.empty' => 'No rules yet: create one to start.',
			'regole.loading' => 'Reading the rules',
			'regole.webTitle' => ({required Object webmail}) => 'Editable only in ${webmail}',
			'regole.webHint' => ({required Object webmail}) => 'Editable only in ${webmail}: opens in the browser',
			'regole.create' => 'New rule',
			'regole.edit' => 'Edit rule',
			'regole.offlineTitle' => 'You\'re offline',
			'regole.offlineBody' => ({required Object webmail}) => 'This is the latest list. Changing rules needs the network; on ${webmail} they keep working.',
			'regole.offlineEmptyBody' => ({required Object webmail}) => 'Reading and changing rules needs the network; they keep working in ${webmail}.',
			'regole.loadFailedTitle' => 'List not updated',
			'regole.loadFailedBody' => ({required Object reason}) => 'This is the latest list, read-only. ${reason}',
			'regole.retry' => 'Try again',
			'regole.oldKeptTitle' => 'The previous rule may still be there',
			'regole.oldKeptBody' => 'The edited rule is active, but Gmail did not confirm that it deleted the previous one. If it is still in the list, open it and delete it.',
			'regole.mailFailedTitle' => 'Mail already received not completed',
			'regole.mailFailedBody' => 'The rule is saved and works for new messages. Its actions did not reach all the mail already received.',
			'regole.gone' => 'This rule is no longer there.',
			'regole.when' => 'When a message arrives',
			'regole.whenBody' => 'All the conditions you fill in must match.',
			'regole.from' => 'From',
			'regole.fromHelp' => 'name@domain.com or @domain.com',
			'regole.to' => 'To',
			'regole.toHelp' => 'one of your addresses',
			'regole.subject' => 'Subject contains',
			'regole.subjectHelp' => 'words in the subject',
			'regole.hasAttachment' => 'Has an attachment',
			'regole.then' => 'Then',
			'regole.applyLabel' => 'Apply label',
			'regole.noLabel' => 'None',
			'regole.chooseLabel' => 'Choose the label',
			'regole.createLabel' => 'Create label',
			'regole.unknownLabel' => 'deleted',
			'regole.archive' => 'Archive',
			'regole.star' => 'Star',
			'regole.markRead' => 'Mark as read',
			'regole.delete' => 'Delete',
			'regole.deleteBody' => ({required Object account}) => 'Messages go to the Trash of ${account}. Excludes the other actions.',
			'regole.existing' => 'Mail already received',
			'regole.existingSwitch' => 'Apply to the inbox too',
			'regole.existingBody' => 'Only once, when you save. First you see how many messages they are.',
			'regole.note' => 'It becomes a Gmail filter: it works with your devices off too. The first time, Google asks for permission to change filters.',
			'regole.cancel' => 'Cancel',
			'regole.save' => 'Save rule',
			'regole.saving' => 'Saving the rule',
			'regole.deleting' => 'Deleting the rule',
			'regole.counting' => 'Counting the messages',
			'regole.errorAddress' => 'Enter a single address or domain.',
			'regole.errorSubject' => 'Enter plain words: no quotes, brackets, OR, AND, or a minus before a word.',
			'regole.errorNoCondition' => 'Fill in at least one condition.',
			'regole.errorNoAction' => 'Choose at least one action.',
			'regole.errorDuplicate' => 'There is already an identical rule.',
			'regole.failedTitle' => 'Rule not saved',
			'regole.deleteFailedTitle' => 'Rule not deleted',
			'regole.failedDenied' => ({required Object company, required Object webmail}) => '${company} did not give permission to change the rules of ${webmail}. Try again and allow access.',
			'regole.failedCancelled' => ({required Object company}) => '${company}\'s consent was not completed.',
			'regole.failedWrongAccount' => ({required Object company, required Object address}) => 'You chose another ${company} account: it must be ${address}.',
			'regole.failedOffline' => 'The network is needed. Check the connection and try again.',
			'regole.failedUnsure' => ({required Object webmail}) => '${webmail} did not answer: the rule may already be active. When the network is back, check the list.',
			'regole.failedAuth' => ({required Object webmail}) => '${webmail} no longer accepts the sign-in: reconnect the account.',
			'regole.failedOther' => ({required Object webmail, required Object reason}) => '${webmail} did not accept the request. Reason: ${reason}',
			'regole.discardTitle' => 'Discard changes?',
			'regole.discardBody' => 'The changes to this rule are not saved.',
			'regole.discard' => 'Discard',
			'regole.keepEditing' => 'Keep editing',
			'regole.remove' => 'Delete rule',
			'regole.removeTitle' => 'Delete this rule?',
			'regole.removeBody' => 'New messages no longer follow it. Those already received stay as they are.',
			'regole.removeConfirm' => 'Delete',
			'regole.applyTitle' => ({required num n}) => (_root.$meta.cardinalResolver ?? PluralResolvers.cardinal('en'))(n, one: 'Apply to ${n} message?', other: 'Apply to ${n} messages?', ), 
			'regole.applyBody' => ({required Object account, required Object actions}) => 'In the inbox of ${account}: ${actions}. This can\'t be undone.',
			'regole.applyConfirm' => ({required Object n}) => 'Apply to ${n}',
			'regole.applyOnlyNew' => 'New ones only',
			'regole.introOutlook' => 'They are Outlook rules: they work with your devices off too, and the webmail shows the same.',
			'regole.consentTitle' => 'Microsoft\'s permission is needed',
			'regole.consentBody' => 'Outlook asks for permission even to read the rules. “Allow” opens the browser: Postino uses the permission only for rules.',
			'regole.consentAction' => 'Allow',
			'regole.disabled' => 'Turned off',
			'regole.noteOutlook' => 'It becomes an Outlook rule: it works with your devices off too.',
			'regole.starOutlook' => 'Postino adds it when it syncs. Until then, Outlook shows the category “Postino: Stella”.',
			'regole.folderOutlook' => 'In Outlook a label is a folder and already moves the message: choose either the label or “Archive”.',
			'regole.stopsTitle' => 'An earlier rule stops the others',
			'regole.stopsBody' => 'In Outlook an active rule stops those that come after it: this one may not act on the same messages.',
			'regole.failedGone' => ({required Object webmail}) => 'This rule was changed or deleted in ${webmail}. Go back to the list and open it again.',
			'regole.failedScopeOutlook' => 'Microsoft\'s permission for rules is missing. Go back to the list and choose “Allow”.',
			'regole.failedAdmin' => 'Your organization requires an administrator to approve the rules. Ask the administrator to approve Postino, then try again.',
			'regole.introSieve' => 'Your mail server runs them: they work with your devices off too.',
			'regole.noteSieve' => 'Your mail server runs it: it works with your devices off too.',
			'regole.folderSieve' => 'In this account a label is a folder and already moves the message: choose either the label or “Archive”.',
			'regole.offlineBodySieve' => 'This is the latest list. Changing rules needs the network.',
			'regole.offlineEmptyBodySieve' => 'Reading and changing rules needs the network.',
			'regole.failedAuthSieve' => 'The mail server no longer accepts the sign-in: reconnect the account.',
			'regole.failedUnsureSieve' => 'The server did not answer: the rule may already be active. When the network is back, check the list.',
			'regole.failedGoneSieve' => 'This rule was changed or deleted on the server. Go back to the list and open it again.',
			'regole.failedOtherSieve' => ({required Object reason}) => 'The server did not accept the request. Reason: ${reason}',
			'regole.failedConfirm' => 'The server runs Postino\'s rules only after you confirm. Save the rule again and confirm.',
			'regole.elsewhereTitle' => 'Made elsewhere',
			'regole.elsewhereRule' => 'Other rules on the server',
			'regole.elsewhereBody' => 'Written with another program, such as the webmail. Postino does not interpret, change or delete them.',
			'regole.unsupportedCondition' => 'The mail server does not support this condition.',
			'regole.unsupportedAction' => 'The mail server does not support this action.',
			'regole.errorUnsupportedCondition' => 'The mail server does not support a condition you chose: remove it.',
			'regole.errorUnsupportedAction' => 'The mail server does not support an action you chose: remove it.',
			'regole.confirmTitle' => 'Change the active script on the server?',
			'regole.confirmBody' => 'A script that is not Postino\'s is already active on the server. Postino only adds the call (include) to its own script “postino”, where the rules are: the rest of the text does not change. Postino\'s rules act before the rules already there.',
			'regole.confirmSave' => 'Add and save',
			'regole.confirmActivate' => 'Add the call',
			'regole.restartTitle' => 'Turn Postino\'s rules back on?',
			'regole.restartBody' => 'No script is active on the server. With this rule, Postino\'s other rules start again too.',
			'regole.restartSave' => 'Turn on and save',
			'regole.offTitle' => 'Postino\'s rules are not active',
			'regole.offBodyElsewhere' => 'The server runs another script, which does not call Postino\'s: new messages do not follow your rules.',
			'regole.offBody' => 'No script is active on the server: new messages do not follow your rules.',
			'regole.offAction' => 'Turn back on',
			'regole.activating' => 'Turning the rules back on',
			'regole.activateFailedTitle' => 'Rules not turned back on',
			'regole.activateChanged' => 'Meanwhile the active script on the server changed: choose “Turn back on” again.',
			'regole.blockedTitle' => 'You can\'t create rules in this account',
			'regole.blockedIdle' => 'New messages do not follow your rules, and you can\'t create more.',
			'regole.blockedNoInclude' => 'The server runs one script at a time, and the active one is not Postino\'s. To use Postino\'s rules, turn that script off in the program that wrote it, such as the webmail.',
			'regole.blockedUnreadable' => 'The server runs a script that is not Postino\'s and that Postino cannot read, so it does not add the call to its own rules. To use them, fix or turn off that script in the program that wrote it, such as the webmail.',
			'regole.unreadableTitle' => 'Postino\'s script was changed elsewhere',
			'regole.unreadableBody' => 'Postino can no longer read it and does not overwrite it: you can\'t create or edit rules from here. To start over, delete the script “postino” in the program that changed it, such as the webmail.',
			'regole.serverFailedTitle' => 'Rules not available',
			'regole.serverMissing' => 'No service for rules (ManageSieve) answers on this server: some providers do not offer it. If your provider gives you a server and port, you can enter them.',
			'regole.serverNotEncrypted' => 'The service for rules offers no encrypted connection, so Postino does not send it the password. If your provider names another server, you can enter it.',
			'regole.serverUntrusted' => 'The certificate of the service for rules is not valid for this server, so Postino does not send it the password. Ask your provider for the right server name and enter it.',
			'regole.serverReferred' => 'The service for rules points to another server, and Postino does not send it the password by itself. Ask your provider which server to use and enter it.',
			'regole.serverLogin' => 'The service for rules does not accept the sign-in, even though the mail works. Ask your provider whether rules are active for your mailbox.',
			'regole.serverTitle' => 'Rules server',
			'regole.serverAutomatic' => ({required Object port}) => 'The mail server, port ${port}',
			'regole.serverByHand' => ({required Object host, required Object port}) => '${host}, port ${port}',
			'regole.serverRow' => 'Server and port',
			'regole.serverEnter' => 'Enter the server',
			'regole.serverHelp' => ({required Object port}) => 'Postino looks for the service for rules (ManageSieve) on the mail server, port ${port}. If your provider names another one, enter it here: it will receive the account\'s password, always over an encrypted connection. It applies to this device only.',
			'regole.serverReset' => 'Use the mail server',
			'regole.serverSave' => 'Save server',
			'regole.trait.from' => ({required Object value}) => 'from: ${value}',
			'regole.trait.to' => ({required Object value}) => 'to: ${value}',
			'regole.trait.subject' => ({required Object value}) => 'subject contains “${value}”',
			'regole.trait.hasAttachment' => 'has an attachment',
			'regole.trait.words' => ({required Object value}) => 'contains the words “${value}”',
			'regole.trait.withoutWords' => ({required Object value}) => 'does not contain the words “${value}”',
			'regole.trait.otherCondition' => 'another condition',
			'regole.trait.applyLabel' => ({required Object value}) => 'apply label ${value}',
			'regole.trait.archive' => 'archive',
			'regole.trait.star' => 'star',
			'regole.trait.markRead' => 'mark as read',
			'regole.trait.delete' => 'delete',
			'regole.trait.forward' => ({required Object value}) => 'forward to ${value}',
			'regole.trait.otherAction' => 'another action',
			'regole.trait.everyMessage' => 'every message',
			'codice.title' => 'Access code',
			'codice.copy' => ({required Object code}) => 'Copy ${code}',
			'codice.copyGeneric' => 'Copy code',
			'codice.copyAndDelete' => 'Copy and delete',
			'codice.copyMenu' => 'Copy the access code',
			'codice.copyLabel' => ({required Object code}) => 'Copy the code ${code}',
			'codice.copyAndDeleteLabel' => ({required Object code}) => 'Copy the code ${code} and delete the message',
			'codice.sign' => ({required Object code}) => 'access code ${code}',
			'codice.copied' => 'Code copied.',
			'codice.copiedAndDeleted' => 'Code copied, message deleted.',
			'codice.failed' => 'The system did not copy the code. The message stays here.',
			'codice.dismiss' => 'Close',
			_ => null,
		};
	}
}
