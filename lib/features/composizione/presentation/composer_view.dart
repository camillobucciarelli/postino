import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill/quill_delta.dart';
import 'package:get_it/get_it.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../../../core/domain/account.dart';
import '../../../core/domain/file_name.dart';
import '../../../core/domain/file_size.dart';
import '../../../core/domain/mail_sync.dart';
import '../../../core/domain/mailbox.dart';
import '../../../core/domain/message.dart';
import '../../../core/domain/result.dart';
import '../../../core/domain/send_limit.dart';
import '../../../core/presentation/account_label.dart';
import '../../../core/presentation/accounts_signal.dart';
import '../../../design_system/design_system.dart';
import '../../../i18n/strings.g.dart';
import '../domain/draft_html.dart';
import 'composer_attachments.dart';
import 'composer_handle.dart';
import 'recipient_field.dart';

/// Writing a Bozza (#35): the Account it leaves from, A, Cc, Ccn, Oggetto and the rich editor. Opens the
/// Bozza [messageId] (ours or another client's), or starts an empty one with that Message-ID; every edit
/// saves it through [MailSync.saveDraft], leaving it (any way) syncs it at once. Invia (#36, Cmd/Ctrl+Enter too)
/// queues it through [MailSync.send] and calls [onQueued]: the caller closes the composer and shows Annulla invio.
/// Allega file (#416, Cmd/Ctrl+Shift+A too) adds files from the device, within the Provider's limit; every attachment,
/// forwarded or added, can be removed.
/// Routing is the caller's ([onClose], [onQueued]). In a panel (#425) the caller follows it through [handle] and adds the
/// panel's commands to the bar ([panelActions]).
class const ComposerView({
  super.key,
  required final String accountId,
  required final String messageId,
  required final VoidCallback onClose,

  /// [until]: the end of the Annulla invio window, as the engine computed it.
  required final void Function(String accountId, String messageId, DateTime until) onQueued,

  /// The Conversazione it is written from, sent with it ([OutgoingMessage.origin]); null for a new message.
  final String? origin,

  /// The panel it is written in (desktop, #425); null: a page, as on the phone.
  final ComposerHandle? handle,

  /// The commands of the panel, before Chiudi.
  final List<Widget> panelActions = const [],
}) extends StatefulWidget {
  @override
  State<ComposerView> createState() => _ComposerViewState();
}

class _ComposerViewState() extends State<ComposerView> with AccountsSignal, ComposerAttachments<ComposerView> {
  final _sync = GetIt.I<MailSync>();
  final _to = TextEditingController();
  final _cc = TextEditingController();
  final _bcc = TextEditingController();
  final _subject = TextEditingController();
  final _editorFocus = FocusNode(debugLabel: 'Editor');
  final _subs = <StreamSubscription<Object?>>[];

  /// Null until the Bozza is opened; [_failed] when it could not be.
  QuillController? _controller;

  /// The Bozza as opened: a reply's In-Reply-To, References and Conversazione are not in the fields, so every save
  /// copies them from here.
  OutgoingMessage? _opened;

  bool _failed = false;
  bool _withAttachments = false;
  bool _isReply = false;
  List<Account> get _accounts => accounts.value.value ?? const [];

  /// The Account the Bozza leaves from: changeable until the first save.
  // ponytail: moving a Bozza between Accounts comes if needed.
  late String _from = widget.accountId;
  bool _saved = false;

  /// Why the last Invia was refused (no recipient, too big, failed); cleared by the next edit.
  String? _sendError;

  @override
  void initState() {
    super.initState();
    if (widget.handle case final handle?) {
      handle
        ..settle = _settle
        ..focus = _focusStart
        ..sender = (() => _from)
        ..tellUnsaved = () => showError(context.t.composizione.draftNotSaved);
      _subject.addListener(() => handle.subject.value = _subject.text);
    }
    unawaited(_open());
  }

  /// In a panel: what becomes of the Bozza if another message takes its place now. Waits for the files being copied and
  /// for the last save; one that failed is tried once more.
  Future<DraftLeft> _settle() async {
    if (sending) return DraftLeft.sending;
    // A copy that broke off is not a Bozza that cannot be saved: the last save tells.
    await copying.onError<Object>((_, _) {});
    // Without a message its Account was removed, and the Bozza with it.
    if (!mounted || !_saved || _message() == null) return DraftLeft.nothing;
    try {
      if (!await _lastSave()) return DraftLeft.nothing;
    } on Object {
      if (!mounted) return DraftLeft.failed;
      try {
        await save();
        if (!await _lastSave()) return DraftLeft.nothing;
      } on Object {
        return DraftLeft.failed;
      }
    }
    return sending ? DraftLeft.sending : DraftLeft.kept;
  }

  /// The end of the last save, those started meanwhile included; false: nothing is kept (the Account was removed).
  Future<bool> _lastSave() async {
    while (true) {
      final last = _saving;
      final kept = await last;
      if (identical(last, _saving)) return kept;
    }
  }

  /// In a panel: the focus where writing goes on. A, if it is empty (a forward), takes it by itself as it is built.
  void _focusStart() {
    if (_controller != null && _to.text.trim().isNotEmpty) _editorFocus.requestFocus();
  }

  /// Every edit saves the Bozza; a save that fails is logged, and the next edit tries again.
  void _edited() => unawaited(
    save().onError<Object>((e, s) => FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s))),
  );

  Future<void> _open() async {
    final r = await _sync.openDraft(widget.accountId, widget.messageId);
    if (!mounted) return;
    var ops = htmlToDelta('');
    switch (r) {
      case Ok(:final value):
        _to.text = value.to.join(', ');
        _cc.text = value.cc.join(', ');
        _bcc.text = value.bcc.join(', ');
        _subject.text = value.subject;
        ops = htmlToDelta(value.body);
        _opened = value;
        openAttachments(value.attachments);
        _saved = true;
      // A new Bozza: its Message-ID is already ours.
      case Err(failure: NotFoundFailure()):
        break;
      case Err(failure: DraftWithAttachmentsFailure()):
        return setState(() => _failed = _withAttachments = true);
      case Err(failure: DraftReplyFailure()):
        return setState(() => _failed = _isReply = true);
      // ponytail: any other failure (offline, body not downloadable) reads as «Bozza non trovata»; a Riprova if it bites.
      case Err():
        return setState(() => _failed = true);
    }
    final controller = QuillController(
      document: Document.fromDelta(Delta.fromJson(ops)),
      selection: const TextSelection.collapsed(offset: 0),
    );
    _subs.add(controller.changes.listen((_) => _edited()));
    setState(() => _controller = controller);
    if (widget.handle != null && _saved) {
      // The form is built in this frame. Not if the focus went elsewhere, or to a control of the panel, meanwhile.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && FocusScope.of(context).hasPrimaryFocus) _focusStart();
      });
    }
  }

  /// The message as written, or null before the Bozza is open (or its Account gone).
  OutgoingMessage? _message() {
    final c = _controller;
    final address = _accounts.where((a) => a.id == _from).firstOrNull?.address;
    if (c == null || address == null) return null;
    List<String> addresses(String s) => parseMailboxes(s).map(formatMailbox).toList();
    return OutgoingMessage(
      messageId: widget.messageId,
      from: address,
      to: addresses(_to.text),
      cc: addresses(_cc.text),
      bcc: addresses(_bcc.text),
      subject: _subject.text,
      body: deltaToHtml(c.document.toDelta().toJson()),
      inReplyTo: _opened?.inReplyTo,
      references: _opened?.references ?? const [],
      conversationId: _opened?.conversationId,
      attachments: attachments,
      origin: widget.origin,
    );
  }

  /// The last save, which may still run when the composition closes.
  Future<bool> _saving = Future.value(true);

  @override
  Future<void> save() async {
    final c = _controller;
    final m = _message();
    // While the engine prepares the message the queued snapshot is fixed: an edit now would be lost with the Bozza.
    if (c == null || m == null || sending) return;
    if (_sendError != null) setState(() => _sendError = null);
    final fields = [_to.text, _cc.text, _bcc.text, _subject.text];
    // Nothing written yet: no Bozza. Once saved, emptying it is an edit like any other.
    if (!_saved && fields.every((s) => s.trim().isEmpty) && c.document.isEmpty() && attachments.isEmpty) {
      return;
    }
    if (!_saved) setState(() => _saved = true);
    await (_saving = _sync.saveDraft(_from, m));
  }

  // Set while the engine prepares the message: a second Invia would queue it twice.
  @override
  bool sending = false;

  @override
  int? get sendLimit => switch (_accounts.where((a) => a.id == _from).firstOrNull?.provider) {
    final provider? => sendLimitBytes(provider),
    null => null,
  };

  @override
  String get body => _message()?.body ?? '';

  @override
  void showError(String message) {
    setState(() => _sendError = message);
    widget.handle?.onProblem?.call();
  }

  Future<void> _send() async {
    final t = context.t.composizione;
    final m = _message();
    if (m == null) return;
    if ([...m.to, ...m.cc, ...m.bcc].isEmpty) {
      return showError(t.noRecipient);
    }
    if (sending || attaching) return;
    setState(() => sending = true);
    final r = await sendingAttachments(() => _sync.send(_from, m));
    // The composer may be gone (Chiudi while preparing): onQueued belongs to the layout, which guards itself.
    if (r case Ok(:final value)) {
      widget.onQueued(_from, widget.messageId, value);
    }
    if (!mounted) {
      if (r is Err) widget.handle?.onSendFailed?.call(_from);
      return;
    }
    setState(() => sending = false);
    switch (r) {
      case Ok():
        break;
      case Err(failure: OfflineFailure()):
        showError(t.offlineAttachments);
      case Err(failure: SizeLimitFailure(:final limitBytes)):
        showError(t.tooLarge(mb: limitBytes ~/ (1024 * 1024)));
      case Err():
        showError(t.sendFailed);
    }
  }

  @override
  void dispose() {
    widget.handle?.detach();
    // Leaving the composition, whichever way (Chiudi, Esc, indietro, another view): the Bozza syncs now.
    unawaited(_sync.flushDrafts(_from));
    unawaited(closeAttachments(_saving));
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _controller?.dispose();
    _editorFocus.dispose();
    for (final c in [_to, _cc, _bcc, _subject]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(builder: _content);

  Widget _content(BuildContext context) {
    final t = context.t.composizione;
    final controller = _controller;
    final narrow = MediaQuery.sizeOf(context).width < PostinoSize.breakpointListDetail;
    PostinoSenderOption option(Account a) => (
      id: a.id,
      mark: (color: PostinoAccountColor.values[a.color], initial: a.initial),
      name: accountLabel(context, a, _accounts),
    );
    final senders = _accounts.map(option).toList();
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return PostinoSinglePaneLayout(
      appBar: PostinoAppBar(
        title: t.title,
        onBack: narrow && widget.handle == null ? widget.onClose : null,
        actions: [
          if (!_failed)
            PostinoIconButton(icon: PostinoIcons.send, label: t.send, onPressed: sending || attaching ? null : _send),
          if (!_failed && controller != null)
            PostinoIconButton(
              icon: PostinoIcons.attach,
              label: t.attach,
              onPressed: sending || attaching ? null : attach,
            ),
          ...widget.panelActions,
          PostinoIconButton(icon: PostinoIcons.close, label: t.close, onPressed: widget.onClose),
        ],
      ),
      // The error opens and closes; the form, or why it is missing, fades in once known (#283).
      banners: [
        PostinoReveal(
          child: _sendError == null
              ? null
              : PostinoBanner(key: const ValueKey('send-error'), tone: PostinoBannerTone.danger, title: _sendError!),
        ),
      ],
      body: PostinoFadeSwitcher(
        curve: PostinoMotion.standardDecelerate,
        child: _failed
            ? PostinoEmptyState(
                title: _isReply
                    ? t.draftReply
                    : _withAttachments
                    ? t.draftWithAttachments
                    : t.draftNotFound,
              )
            : controller == null || senders.every((s) => s.id != _from)
            ? const SizedBox.shrink()
            // Cmd/Ctrl+Enter sends and Cmd/Ctrl+Shift+A attaches from any field or the editor (ADR 0014); the Posta
            // registry skips text fields.
            : CallbackShortcuts(
                key: const ValueKey('form'),
                bindings: {
                  SingleActivator(LogicalKeyboardKey.enter, meta: mac, control: !mac): _send,
                  SingleActivator(LogicalKeyboardKey.keyA, meta: mac, control: !mac, shift: true): attach,
                },
                child: AbsorbPointer(
                  absorbing: sending,
                  child: ExcludeFocus(
                    excluding: sending,
                    child: PostinoComposerLayout(
                      sender: PostinoSenderPicker(
                        label: t.from,
                        options: senders,
                        selectedId: _from,
                        enabled: !_saved && !attaching,
                        onSelected: (id) => setState(() => _from = id),
                      ),
                      fields: [
                        for (final (label, c) in [(t.to, _to), (t.cc, _cc), (t.bcc, _bcc)])
                          RecipientField(
                            label: label,
                            controller: c,
                            autofocus: c == _to && (!_saved || widget.handle != null && _to.text.trim().isEmpty),
                            onChanged: (_) => _edited(),
                          ),
                        PostinoComposerField(label: t.subject, controller: _subject, onChanged: (_) => _edited()),
                      ],
                      // A forward's attachments (#37) and the files added (#416), each with Rimuovi.
                      attachments: attachments.isEmpty ? null : _attachments(context),
                      editor: PostinoRichEditor(
                        controller: controller,
                        focusNode: _editorFocus,
                        label: t.editor,
                        placeholder: t.body,
                        onEscape: widget.handle == null ? null : widget.onClose,
                        labels: PostinoFormatLabels(
                          bold: t.bold,
                          italic: t.italic,
                          underline: t.underline,
                          strikethrough: t.strikethrough,
                          link: t.link,
                          bulletList: t.bulletList,
                          numberedList: t.numberedList,
                          linkUrl: t.linkUrl,
                          insert: t.insert,
                          cancel: t.cancel,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _attachments(BuildContext context) {
    final t = context.t.composizione;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PostinoSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: PostinoSpacing.s3,
        children: [
          Text(t.forwardedAttachments, style: PostinoText.label.copyWith(color: context.pc.inkMuted)),
          Expanded(
            child: Wrap(
              spacing: PostinoSpacing.s2,
              runSpacing: PostinoSpacing.s2,
              children: [
                for (final a in attachments)
                  PostinoAttachmentChip(
                    key: ValueKey('draft-attachment-${a.attachment.id}'),
                    // safeFileName: un override bidi non deve falsare l'estensione mostrata.
                    name: safeFileName(a.attachment.name),
                    size: fileSize(a.attachment.size, Localizations.localeOf(context).languageCode),
                    removeLabel: t.removeAttachment,
                    onRemove: () => unawaited(removeAttachment(a)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
