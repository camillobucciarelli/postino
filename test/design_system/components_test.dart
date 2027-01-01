// HTML fixtures split across lines: the tags are the separators, no whitespace is wanted between fragments.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// Atoms and molecules: one golden each (light and dark × text 100% and 200%) and the accessibility guidelines.
// ponytail: the design system fonts are not bundled yet, so goldens render with the test font.
// The grid and the guidelines: test/support/golden_grid.dart.

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postino/design_system/design_system.dart';

import '../support/golden_grid.dart';

void _noop() {}
const _sky = (color: PostinoAccountColor.sky, initial: 'L');
const _rose = (color: PostinoAccountColor.rose, initial: 'P');
const _senders = <PostinoSenderOption>[
  (id: 'a1', mark: _sky, name: 'lavoro@example.com'),
  (id: 'a2', mark: _rose, name: 'personale@example.com'),
];
const _formats = PostinoFormatLabels(
  bold: 'Grassetto',
  italic: 'Corsivo',
  underline: 'Sottolineato',
  strikethrough: 'Barrato',
  link: 'Link',
  bulletList: 'Elenco puntato',
  numberedList: 'Elenco numerato',
  linkUrl: 'Indirizzo del link',
  insert: 'Inserisci',
  cancel: 'Annulla',
);

/// A document with every format of #35.
QuillController _document() => QuillController(
  document: Document.fromJson([
    {'insert': 'Ciao '},
    {
      'insert': 'Ada',
      'attributes': {'bold': true},
    },
    {'insert': ', '},
    {
      'insert': 'corsivo',
      'attributes': {'italic': true},
    },
    {'insert': ' '},
    {
      'insert': 'sottolineato',
      'attributes': {'underline': true},
    },
    {'insert': ' '},
    {
      'insert': 'barrato',
      'attributes': {'strike': true},
    },
    {'insert': ' '},
    {
      'insert': 'link',
      'attributes': {'link': 'https://example.com'},
    },
    {'insert': '\npunto'},
    {
      'insert': '\n',
      'attributes': {'list': 'bullet'},
    },
    {'insert': 'uno'},
    {
      'insert': '\n',
      'attributes': {'list': 'ordered'},
    },
  ]),
  selection: const TextSelection.collapsed(offset: 0),
);

PostinoRichEditor _editor() => PostinoRichEditor(
  controller: _document(),
  label: 'Corpo del messaggio',
  placeholder: 'Scrivi il messaggio',
  labels: _formats,
);

final _components = <String, Widget Function()>{
  'icon': () => Wrap(
    spacing: 8,
    children: [
      for (final i in [
        PostinoIcons.inbox,
        PostinoIcons.inboxAll,
        PostinoIcons.tag,
        PostinoIcons.star,
        PostinoIcons.key,
        PostinoIcons.cloudOff,
        PostinoIcons.refresh,
        PostinoIcons.alert,
        PostinoIcons.check,
        PostinoIcons.menu,
        PostinoIcons.arrowLeft,
        PostinoIcons.chevronLeft,
        PostinoIcons.image,
        PostinoIcons.pencil,
        PostinoIcons.close,
        PostinoIcons.bold,
        PostinoIcons.italic,
        PostinoIcons.underline,
        PostinoIcons.strikethrough,
        PostinoIcons.link,
        PostinoIcons.listBullet,
        PostinoIcons.listNumbered,
        PostinoIcons.send,
        PostinoIcons.download,
        PostinoIcons.moreVertical,
      ])
        PostinoIcon(i, size: PostinoSize.iconLg),
      const PostinoIcon(PostinoIcons.star, filled: true, label: 'Stella'),
    ],
  ),
  'account_mark': () => Wrap(
    spacing: 8,
    children: [
      for (final c in PostinoAccountColor.values) PostinoAccountMark(color: c, initial: c.name[0].toUpperCase()),
      const PostinoAccountMark(color: PostinoAccountColor.rose, initial: 'P', size: 16),
      const PostinoAccountMark(color: PostinoAccountColor.olive, initial: 'A', size: 40, label: 'Account Atlas'),
    ],
  ),
  'avatar': () => const Row(
    spacing: 16,
    children: [
      PostinoAvatar(name: 'Ada Okafor', address: 'ada@okafor-legal.it'),
      PostinoAvatar(
        name: 'Marco Lenti',
        address: 'marco.lenti@example.com',
        badge: PostinoAccountMark(color: PostinoAccountColor.rose, initial: 'P', size: 16),
      ),
    ],
  ),
  'button': () => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      PostinoButton(label: 'Collega Gmail', onPressed: () {}),
      PostinoButton(label: 'Aggiungi account', onPressed: () {}, size: PostinoButtonSize.lg),
      PostinoButton(label: 'Riprova', onPressed: () {}, variant: PostinoButtonVariant.ghost),
    ],
  ),
  'icon_button': () => PostinoIconButton(icon: PostinoIcons.menu, label: 'Apri menu', onPressed: () {}),
  'skeleton': () => const PostinoSkeleton(label: 'Caricamento', rows: 2),
  'message_tile': () => const Column(
    children: [
      PostinoMessageTile(
        sender: 'Ada Okafor',
        subject: 'Contratto Rossi: versione firmata',
        preview: 'Ti giro il PDF firmato, manca solo la tua sigla.',
        time: '09:42',
        unread: true,
        starred: true,
        account: _sky,
        semanticLabel: 'Non letto, Ada Okafor',
      ),
      PostinoMessageTile(
        sender: 'Luca Neri',
        subject: 'Call di giovedì spostata alle 15',
        preview: 'Ci vediamo alle 15 invece che alle 11.',
        time: 'Ieri',
        unread: false,
        starred: false,
        semanticLabel: 'Luca Neri',
      ),
      PostinoMessageTile(
        sender: 'Bruno Verdi',
        subject: 'Re: Cena di venerdì',
        preview: 'Alle 20 da Mario, porto io il vino.',
        time: 'lun',
        unread: false,
        starred: false,
        count: 3,
        selected: true,
        onTap: _noop,
        semanticLabel: 'Bruno Verdi, 3 messaggi',
      ),
    ],
  ),
  'thread_message': () => Column(
    children: [
      PostinoThreadMessage(
        sender: 'Bruno Verdi',
        time: '10:05',
        preview: 'Perfetto',
        recipients: 'a me, cc Marco Lenti',
        details: const [
          PostinoMessageDetail('Da', 'bruno@example.com'),
          PostinoMessageDetail('A', 'me@example.com'),
          PostinoMessageDetail('Data', 'lunedì 5 ottobre 2026, 09:42'),
          PostinoMessageDetail('Ricevuto su', 'me@example.com', account: _sky),
        ],
        notices: const [
          PostinoBanner(
            tone: PostinoBannerTone.info,
            icon: PostinoIcons.image,
            title: 'Immagini remote bloccate',
            message: 'Caricarle direbbe al mittente che hai aperto il messaggio.',
            spaced: false,
            actionLabel: 'Mostra immagini',
            onAction: _noop,
            secondaryActionLabel: 'Sempre da questo mittente',
            onSecondaryAction: _noop,
          ),
        ],
        expanded: true,
        onToggle: () {},
        body: PostinoMessageBody.missing(
          note: 'Corpo non disponibile offline',
          actionLabel: 'Riprova',
          onAction: () {},
        ),
      ),
      PostinoThreadMessage(
        sender: 'Ada Okafor',
        address: 'ada@okafor-legal.it',
        time: '09:42',
        preview: 'Sì, alle 20.',
        recipients: 'a Bruno Verdi, cc Marco Lenti',
        unread: true,
        expanded: true,
        onToggle: () {},
        body: const PostinoMessageBody(text: 'Ciao Bruno,\nsì, alle 20 da Mario. Porto io il dolce.'),
        signature: const PostinoMessageBody(text: '-- \nAda Okafor\nOkafor Legal · Via Dante 12, Milano', quiet: true),
        quote: const PostinoMessageBody(
          text: 'Il giorno lun 5 ott, Bruno Verdi ha scritto:\n> Ti va una cena?',
          quiet: true,
        ),
        quoteLabel: 'Mostra testo citato',
      ),
      PostinoThreadMessage(
        sender: 'Bruno Verdi',
        time: 'lun',
        preview: 'Ti va una cena venerdì?',
        expanded: false,
        onToggle: () {},
        body: const SizedBox(),
      ),
    ],
  ),
  'thread_view': () => SizedBox(
    height: 220,
    child: PostinoThreadView(
      subject: 'Revisione trimestrale: numeri finali',
      importantLabel: 'Importante',
      account: _sky,
      accountName: 'lavoro@example.com',
      labels: const ['Progetti', 'Fatture'],
      messages: [
        PostinoThreadMessage(
          sender: 'Bruno Verdi',
          time: '10:05',
          preview: 'Perfetto',
          expanded: false,
          onToggle: () {},
          body: const SizedBox(),
        ),
      ],
    ),
  ),
  'banner': () => Column(
    children: [
      PostinoBanner(
        tone: PostinoBannerTone.warning,
        icon: PostinoIcons.key,
        account: _sky,
        title: 'Lavoro è da ricollegare',
        message: 'Google non accetta più l’accesso.',
        actionLabel: 'Accedi',
        onAction: () {},
      ),
      const PostinoBanner(
        tone: PostinoBannerTone.offline,
        title: 'Sei offline',
        message: 'La posta si aggiornerà al ritorno della rete.',
      ),
      const PostinoBanner(
        tone: PostinoBannerTone.danger,
        title: 'Collegamento non riuscito',
        message: 'Nessuna connessione: riprova quando sei online.',
      ),
      const PostinoBanner(
        tone: PostinoBannerTone.info,
        icon: PostinoIcons.image,
        title: 'Immagini remote bloccate',
        actionLabel: 'Mostra immagini',
        onAction: _noop,
        secondaryActionLabel: 'Sempre da questo mittente',
        onSecondaryAction: _noop,
      ),
    ],
  ),
  'html_card': () => PostinoHtmlCard(
    html:
        '<h2 style="color: #1a1a1a">Novità</h2><p>Ciao, ecco le '
        '<a href="https://example.com">notizie</a> della settimana.</p>'
        '<img alt="Logo">',
    onTapUrl: (_) {},
  ),
  'sync_status': () => const Wrap(
    spacing: 16,
    children: [
      PostinoSyncStatus(state: PostinoSyncState.syncing, label: 'Sincronizzazione in corso…'),
      PostinoSyncStatus(state: PostinoSyncState.ok, label: 'Aggiornato 5 minuti fa'),
      PostinoSyncStatus(
        state: PostinoSyncState.error,
        label: 'Aggiornamento non riuscito',
        retryLabel: 'Riprova',
        onRetry: _noop,
      ),
      PostinoSyncStatus(state: PostinoSyncState.offline, label: 'Offline · aggiornato alle 09:42'),
      PostinoSyncStatus(state: PostinoSyncState.reconnect, label: 'Da ricollegare'),
      PostinoSyncStatus(state: PostinoSyncState.offline, label: 'Offline'),
      PostinoSyncStatus(state: PostinoSyncState.reconnect, label: 'Da ricollegare', compact: true),
    ],
  ),
  // On its own surface, as the SnackBar draws it.
  'snackbar': () => Builder(
    builder: (context) => Material(
      color: context.pc.snackbarBg,
      borderRadius: const BorderRadius.all(Radius.circular(PostinoRadius.md)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PostinoSpacing.s4, vertical: PostinoSpacing.s1),
        child: PostinoSnackbar(
          message: 'In attesa d’invio',
          actionLabel: 'Annulla',
          until: DateTime.now().add(PostinoMotion.undoWindow),
          onAction: _noop,
        ),
      ),
    ),
  ),
  'attachment_chip': () => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      PostinoAttachmentChip(
        name: 'Contratto_Rossi.pdf',
        size: '1,2 MB',
        onOpen: _noop,
        moreLabel: 'Altre azioni',
        saveLabel: 'Salva…',
        onSave: _noop,
      ),
      PostinoAttachmentChip(
        name: 'Budget_2027.xlsx',
        size: '88 KB',
        onOpen: _noop,
        progress: 0.42,
        progressLabel: 'Scaricamento… 42%',
        cancelLabel: 'Annulla scaricamento',
        onCancel: _noop,
      ),
      PostinoAttachmentChip(
        name: 'Foto_cantiere.jpg',
        size: '3,4 MB',
        onOpen: _noop,
        error: 'Offline: allegato non ancora scaricato',
        retryLabel: 'Riprova',
      ),
    ],
  ),
  // A section of the posta in arrivo (#366): with «Mostra tutti» and «Smista» (#442), and without.
  'section_header': () => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PostinoSectionHeader(
        title: 'Da leggere',
        count: 12,
        semanticLabel: 'Da leggere, 12 conversazioni',
        actionLabel: 'Mostra tutti',
        actionSemanticLabel: 'Mostra tutte le 12 Da leggere',
        onAction: _noop,
        secondActionLabel: 'Smista',
        secondActionSemanticLabel: 'Smista 12 conversazioni da leggere',
        onSecondAction: _noop,
      ),
      PostinoSectionHeader(title: 'Letti', count: 2, semanticLabel: 'Letti, 2 conversazioni'),
    ],
  ),
  'empty_state': () =>
      const PostinoEmptyState(title: 'Niente di nuovo', body: 'I messaggi compaiono qui appena arrivano.'),
  'composer_field': () => Column(
    children: [
      PostinoComposerField(
        label: 'A',
        controller: TextEditingController(text: 'ada@okafor-legal.it'),
      ),
      PostinoComposerField(
        label: 'Oggetto',
        controller: TextEditingController(),
        trailing: const PostinoButton(
          label: 'Cc',
          variant: PostinoButtonVariant.ghost,
          size: PostinoButtonSize.sm,
          onPressed: _noop,
        ),
      ),
    ],
  ),
  'sender_picker': () => PostinoSenderPicker(options: _senders, selectedId: 'a1', onSelected: (_) {}, label: 'Da'),
  'format_button': () => const Row(
    children: [
      PostinoFormatButton(icon: PostinoIcons.bold, label: 'Grassetto', active: true, onPressed: _noop),
      PostinoFormatButton(icon: PostinoIcons.italic, label: 'Corsivo', active: false, onPressed: _noop),
    ],
  ),
  'rich_editor': () => SizedBox(height: 260, child: _editor()),
  'fab': () => const PostinoFab(label: 'Scrivi', icon: PostinoIcons.pencil, onPressed: _noop),
  'composer_layout': () => SizedBox(
    height: 520,
    child: PostinoComposerLayout(
      sender: PostinoSenderPicker(options: _senders, selectedId: 'a2', onSelected: (_) {}, label: 'Da'),
      fields: [
        PostinoComposerField(
          label: 'A',
          controller: TextEditingController(text: 'ada@okafor-legal.it'),
        ),
        PostinoComposerField(
          label: 'Oggetto',
          controller: TextEditingController(text: 'Contratto Rossi'),
        ),
      ],
      editor: _editor(),
    ),
  ),
};

/// The editor as on macOS, where the composer is QA'd: on touch platforms quill arms a long press
/// on the link's own text run (an inline link, which the 48px rule exempts) that the tap target
/// guideline would flag.
const _desktop = {'rich_editor', 'composer_layout'};

void main() {
  testComponentGoldens(_components, desktop: _desktop);

  testWidgets('the recipients open the details of a message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: Scaffold(
          body: PostinoThreadMessage(
            sender: 'bruno@example.com',
            time: '10:05',
            preview: 'Perfetto',
            recipients: 'a me',
            details: const [PostinoMessageDetail('Ricevuto su', 'me@example.com')],
            expanded: true,
            onToggle: () {},
            body: const SizedBox(),
          ),
        ),
      ),
    );
    expect(find.text('Ricevuto su'), findsNothing);
    await tester.tap(find.text('a me'));
    await tester.pumpAndSettle();
    expect(find.text('Ricevuto su'), findsOneWidget);
    expect(find.text('me@example.com', findRichText: true), findsOneWidget);
  });

  testWidgets('the recipients toggle is a focusable button: Enter and semantic tap open the details', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: Scaffold(
          body: PostinoThreadMessage(
            sender: 'bruno@example.com',
            time: '10:05',
            preview: 'Perfetto',
            recipients: 'a me',
            details: const [PostinoMessageDetail('Ricevuto su', 'me@example.com')],
            expanded: true,
            onToggle: () {},
            body: const SizedBox(),
          ),
        ),
      ),
    );
    final target = tester.getRect(find.byKey(const ValueKey('recipients-target')));
    expect(target.height, greaterThanOrEqualTo(48));
    expect(tester.getCenter(find.text('a me')).dy, moreOrLessEquals(target.center.dy, epsilon: 1));
    final toggle = find.byKey(const ValueKey('recipients-toggle'));
    // Tab reaches it, Enter opens.
    // The header takes the first Tab, the toggle the second.
    for (var i = 0; i < 2; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    final focused = FocusManager.instance.primaryFocus!.context!;
    expect(find.ancestor(of: find.byElementPredicate((e) => e == focused), matching: toggle), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Ricevuto su'), findsOneWidget);
    // Semantic tap closes it again.
    tester.semantics.tap(find.semantics.byLabel('a me'));
    await tester.pumpAndSettle();
    expect(find.text('Ricevuto su'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the quote toggle exposes a semantic tap action', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: PostinoTheme.light(),
        home: Scaffold(
          body: PostinoThreadMessage(
            sender: 'bruno@example.com',
            time: '10:05',
            preview: 'Perfetto',
            expanded: true,
            onToggle: () {},
            body: const SizedBox(),
            quote: const Text('citato'),
            quoteLabel: 'Mostra testo citato',
          ),
        ),
      ),
    );
    tester.semantics.tap(find.semantics.byLabel('Mostra testo citato'));
    await tester.pumpAndSettle();
    expect(find.text('citato'), findsOneWidget);
    semantics.dispose();
  });

  group('PostinoSnackbar', () {
    testWidgets('the countdown runs from the deadline, not from when it shows', (tester) async {
      var now = DateTime.utc(2026);
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: PostinoSnackbar(
              message: 'In attesa d’invio',
              actionLabel: 'Annulla',
              until: now.add(const Duration(milliseconds: 6500)),
              now: () => now,
              onAction: _noop,
            ),
          ),
        ),
      );
      expect(find.text('7 s'), findsOneWidget);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('6 s'), findsOneWidget);
      now = now.add(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0 s'), findsOneWidget);
    });

    testWidgets('show twice leaves only the second one, with its own deadline', (tester) async {
      final now = DateTime.utc(2026);
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  PostinoSnackbar.show(
                    context,
                    message: 'Primo',
                    actionLabel: 'Annulla',
                    onAction: _noop,
                    until: now.add(const Duration(seconds: 3)),
                    now: () => now,
                  );
                  PostinoSnackbar.show(
                    context,
                    message: 'Secondo',
                    actionLabel: 'Annulla',
                    onAction: _noop,
                    until: now.add(const Duration(seconds: 9)),
                    now: () => now,
                  );
                },
                child: const Text('Invia'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Invia'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Primo'), findsNothing);
      expect(find.text('Secondo'), findsOneWidget);
      expect(find.text('9 s'), findsOneWidget);
      expect(tester.widget<SnackBar>(find.byType(SnackBar)).duration, const Duration(seconds: 9));
    });

    testWidgets('show puts it in the ScaffoldMessenger; the action runs and closes it', (tester) async {
      var undone = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => PostinoSnackbar.show(
                  context,
                  message: 'In attesa d’invio',
                  actionLabel: 'Annulla',
                  onAction: () => undone++,
                  until: DateTime.now().add(PostinoMotion.undoWindow),
                ),
                child: const Text('Invia'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Invia'));
      await tester.pumpAndSettle();
      final snack = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snack.duration.inSeconds, inInclusiveRange(9, 10));
      expect(snack.action, isNull);
      expect(find.text('In attesa d’invio'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.byType(PostinoSnackbar), findsNothing);
    });

    testWidgets('the screen reader hears the message and the countdown', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: PostinoSnackbar(
              message: 'In attesa d’invio',
              actionLabel: 'Annulla',
              until: DateTime.now().add(PostinoMotion.undoWindow),
              onAction: _noop,
            ),
          ),
        ),
      );
      expect(find.semantics.byLabel('In attesa d’invio, 10 s'), findsOneWidget);
      expect(find.semantics.byLabel('Annulla'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('without a deadline: no countdown, the message alone for the screen reader, and it lingers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => PostinoSnackbar.show(
                  context,
                  message: 'Invio non riuscito',
                  actionLabel: 'Riprova',
                  onAction: _noop,
                ),
                child: const Text('Invia'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Invia'));
      await tester.pumpAndSettle();

      expect(tester.widget<SnackBar>(find.byType(SnackBar)).duration, PostinoSnackbar.lingers);
      expect(find.textContaining(RegExp(r'^\d+ s$')), findsNothing);
      expect(find.semantics.byLabel('Invio non riuscito'), findsOneWidget);
      expect(find.semantics.byLabel('Riprova'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('queue waits for the one on screen', (tester) async {
      final now = DateTime.utc(2026);
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  PostinoSnackbar.show(
                    context,
                    message: 'In attesa d’invio',
                    actionLabel: 'Annulla',
                    onAction: _noop,
                    until: now.add(const Duration(seconds: 3)),
                    now: () => now,
                  );
                  PostinoSnackbar.queue(
                    context,
                    message: 'Invio non riuscito',
                    actionLabel: 'Riprova',
                    onAction: _noop,
                  );
                },
                child: const Text('Invia'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Invia'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('In attesa d’invio'), findsOneWidget);
      expect(find.text('Invio non riuscito'), findsNothing);
      // Its 3 s run once it is in; then it leaves and the next comes in.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('In attesa d’invio'), findsNothing);
      expect(find.text('Invio non riuscito'), findsOneWidget);
    });

    testWidgets('a new Annulla goes before a waiting one, which shows after it', (tester) async {
      final now = DateTime.utc(2026);
      void undo(BuildContext context, String message, int seconds) => PostinoSnackbar.show(
        context,
        message: message,
        actionLabel: 'Annulla',
        onAction: _noop,
        until: now.add(Duration(seconds: seconds)),
        now: () => now,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: PostinoTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () {
                      undo(context, 'Primo', 3);
                      PostinoSnackbar.queue(
                        context,
                        message: 'Invio non riuscito',
                        actionLabel: 'Riprova',
                        onAction: _noop,
                      );
                    },
                    child: const Text('Invia'),
                  ),
                  TextButton(onPressed: () => undo(context, 'Secondo', 9), child: const Text('Ancora')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Invia'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Ancora'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Secondo'), findsOneWidget);
      expect(find.text('Invio non riuscito'), findsNothing);
      // The second Annulla's 9 s, then the failure.
      for (var i = 0; i < 11; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Secondo'), findsNothing);
      expect(find.text('Invio non riuscito'), findsOneWidget);
    });
  });

  group('PostinoMessageList', () {
    Widget list({required bool loading, int count = 0}) => MaterialApp(
      theme: PostinoTheme.light(),
      home: Scaffold(
        body: PostinoMessageList(
          loading: loading,
          itemCount: count,
          itemBuilder: (_, i) => Text('row $i'),
          onRefresh: () async {},
          loadingLabel: 'Caricamento',
          emptyTitle: 'Niente di nuovo',
        ),
      ),
    );

    testWidgets('the first load shows the Skeleton', (tester) async {
      await tester.pumpWidget(list(loading: true));
      expect(find.byType(PostinoSkeleton), findsOneWidget);
      expect(find.byType(PostinoEmptyState), findsNothing);
    });

    testWidgets('an empty list shows the EmptyState', (tester) async {
      await tester.pumpWidget(list(loading: false));
      expect(find.byType(PostinoEmptyState), findsOneWidget);
      expect(find.byType(PostinoSkeleton), findsNothing);
    });

    testWidgets('rows replace both', (tester) async {
      await tester.pumpWidget(list(loading: false, count: 2));
      expect(find.text('row 1'), findsOneWidget);
      expect(find.byType(PostinoEmptyState), findsNothing);
    });
  });
}
