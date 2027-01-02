import 'dart:async';
import 'dart:isolate' show ReceivePort;
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' show NotificationResponse;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart' show FlutterQuillLocalizations;
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:routefly/routefly.dart';
import 'package:workmanager/workmanager.dart';

import 'app/posta/composer_panel.dart';
import 'app/posta/composer_panel_host.dart';
import 'app/posta/posta_routes.dart' show openConversation, openDraft;
import 'app/posta/posta_views.dart' show reopenAsDraft;
import 'app/route_paths.dart';
import 'core/data/accounts_settings_mirror.dart';
import 'core/data/background_notification_action.dart';
import 'core/data/background_send.dart';
import 'core/data/background_sync.dart';
import 'core/data/error_log/uncaught_errors.dart';
import 'core/data/local_notifications.dart' show backgroundActionEntry;
import 'core/data/notification_action_relay.dart';
import 'core/data/notification_payload.dart' show decodeAction;
import 'core/data/platform_services.dart' show SystemPeriodicSync;
import 'core/data/postino_database.dart';
import 'core/data/search_index_backlog.dart';
import 'core/data/send_failure_relay.dart';
import 'core/data/settings_sync.dart';
import 'core/data/sync/periodic_schedule.dart';
import 'core/data/sync/sync_space_migration.dart';
import 'core/data/sync_engine.dart';
import 'core/domain/app_updater.dart';
import 'core/domain/app_window.dart';
import 'core/domain/device_attachments.dart';
import 'core/domain/error_log.dart';
import 'core/domain/immediate_notifications.dart';
import 'core/domain/immediate_notifications_use_case.dart';
import 'core/domain/inbox_repository.dart';
import 'core/domain/launch_at_login_use_case.dart';
import 'core/domain/mail_notification.dart';
import 'core/domain/message.dart';
import 'core/domain/notification_action.dart';
import 'core/domain/notification_action_use_case.dart';
import 'core/domain/notification_target.dart';
import 'core/domain/notifications.dart';
import 'core/domain/send_failures.dart';
import 'core/domain/system_tray.dart';
import 'core/presentation/desktop_tray.dart';
import 'design_system/templates/postino_brand_intro.dart';
import 'design_system/tokens/postino_theme.dart';
import 'features/impostazioni/presentation/listening_notice.dart';
import 'features/impostazioni/presentation/notification_action_label.dart';
import 'i18n/strings.g.dart';
import 'main.config.dart';
import 'main.route.dart';

part 'main.g.dart';

final getIt = GetIt.instance;

@InjectableInit()
Future<void> configureDependencies({String? environment}) async {
  await getIt.init(environment: environment);
}

/// WorkManager (Android) and BGTaskScheduler (iOS) entry point: a fresh isolate wires the app's DI, then by the task's name the outbox of an
/// Account (#36, [runOutboxTask]) or the periodic sync (#212, [runSyncTask]). Both may notify (a send that failed, #422;
/// new mail): the language and the notifications are prepared first, and a failure goes to the app if it is in front.
/// Its name stays: WorkManager keeps the callback handle across an update, and a send queued before it still finds it.
@pragma('vm:entry-point')
void sendOutboxDispatcher() {
  Workmanager().executeTask((task, input) async {
    final sync = task == SystemPeriodicSync.task;
    final accountId = input?['accountId'] as String?;
    if (!sync && accountId == null) return true;
    try {
      DartPluginRegistrant.ensureInitialized();
      await configureDependencies(environment: Environment.prod);
    } on Object catch (e) {
      debugPrint('[background] $task: setup failed, ${e.runtimeType}');
      return true;
    }
    LocaleSettings.useDeviceLocaleSync();
    // Not the app: the buttons tapped meanwhile stay with the app or their own background engine (#211).
    await _startNotifications(app: false);
    getIt<SendFailures>().toApp = relayFailureToApp;
    if (!sync) return runOutboxTask(accountId!);
    return runSyncTask(budget: defaultTargetPlatform == TargetPlatform.iOS ? iosBudget : null);
  }, onTaskStopped: (task, _) => stopSyncTask());
}

/// A button of a notification tapped outside the app's isolate (#211): iOS and Android run it in a background engine,
/// even while the app is open. The app's isolate takes it when it lives; otherwise this isolate wires the app's DI
/// (once: the engine stays for the next taps) and runs it here, through the offline queue.
@pragma('vm:entry-point')
Future<void> notificationActionDispatcher(NotificationResponse response) async {
  final tap = decodeAction(response.payload, response.actionId);
  if (tap == null) return;
  try {
    if (await relayToApp(tap)) return;
    DartPluginRegistrant.ensureInitialized();
    // Already wired where the DI exists (a test's).
    await (_backgroundDependencies ??= getIt.isRegistered<NotificationActionUseCase>()
        ? Future<void>.value()
        : configureDependencies(environment: Environment.prod));
  } on Object catch (e) {
    // A failed wiring is not kept: the next tap tries again on a clean DI.
    _backgroundDependencies = null;
    await getIt.reset();
    debugPrint('[notifiche] ${tap.conversation.accountId}: background setup failed, ${e.runtimeType}');
    return;
  }
  await runNotificationActionTask(tap);
}

/// The DI of the background engine of [notificationActionDispatcher], wired at its first tap.
Future<void>? _backgroundDependencies;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  captureUncaughtErrors(() => getIt.isRegistered<ErrorLog>() ? getIt<ErrorLog>() : null);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Caprasimo',
      'Figtree',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  if (!kIsWeb && const {TargetPlatform.android, TargetPlatform.iOS}.contains(defaultTargetPlatform)) {
    // The outbox keeps going after the user leaves the app (#36), the new mail is checked while it is closed (#212,
    // iOS #213).
    await Workmanager().initialize(sendOutboxDispatcher);
  }
  await configureDependencies(environment: Environment.prod);
  LocaleSettings.useDeviceLocaleSync();
  final launch = await _startNotifications();
  unawaited(_resumeImmediateNotifications());
  runApp(TranslationProvider(child: PostinoApp(launch: launch)));
  if (_desktop) unawaited(_startDesktop());
}

/// The sync of the Impostazioni and the mirror of the Accounts, once the sync of an older Postino is moved to its Spazio
/// di sincronizzazione (ADR 0026): before that a removal already arrived would delete the token to copy.
Future<void> _startSettingsSync() async {
  if (!await getIt<SyncSpaceMigration>().run()) return;
  getIt<SettingsSync>().start();
  getIt<AccountsSettingsMirror>().start();
}

/// The bodies stored before the search index get their text while the app runs (#221), from [PostinoApp]: only the
/// app's isolate builds it, the background ones never. Failing leaves them for the next start.
Future<void> _indexSearchBacklog() async {
  try {
    await indexSearchBacklog(getIt<PostinoDatabase>());
  } on Object catch (e, s) {
    getIt<ErrorLog>().record(e, stack: s, context: 'search index');
  }
}

/// The Notifiche immediate (#214) at every start of the app's engine (killed by the system, or started by the service
/// itself after a reboot): the service again when on, its notification in the language of this start; stopped when
/// off. Failing leaves the periodic check (#212).
// ponytail: a language changed while the service keeps the engine shows from the next start of the engine.
Future<void> _resumeImmediateNotifications() async {
  try {
    await getIt<ImmediateNotificationsUseCase>().resume(listeningNotice(t));
  } on Object catch (e) {
    debugPrint('[notifiche] immediate: ${e.runtimeType}');
  }
}

bool get _desktop =>
    !kIsWeb &&
    const {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}.contains(defaultTargetPlatform);

/// Before `runApp` (#39): the notifications ready, and what the notification that launched the app opens.
/// Failing keeps Postino from notifying, not from running. Only the [app]'s isolate takes the notifications' buttons.
Future<NotificationTarget?> _startNotifications({bool app = true}) async {
  backgroundActionEntry = notificationActionDispatcher;
  try {
    return await getIt<Notifications>().start(
      channelName: t.notifiche.channel,
      openLabel: t.notifiche.open,
      sendFailedTitle: t.inviati.failed,
      newMessages: (n) => t.notifiche.newMessages(n: n),
      actionLabel: (action) => notificationActionLabel(t, action),
      copyCodeLabel: (code) => t.codice.copy(code: code),
      onAction: app ? (tap) => unawaited(_runNotificationAction(tap)) : null,
    );
  } on Object catch (e) {
    debugPrint('[notifiche] start: $e');
    return null;
  }
}

/// A button tapped in the app's isolate (#211). Windows has brought the app forward for it: the window, if hidden in
/// the tray, comes too, then the Azione runs (the limit #28 accepts); macOS and Linux run it from the tray.
Future<void> _runNotificationAction(NotificationActionTap tap) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    await getIt<AppWindow>().show().catchError((Object e) => debugPrint('[desktop] window: $e'));
  }
  try {
    await getIt<NotificationActionUseCase>().run(tap);
  } on Object catch (e) {
    // The type only: the error may quote the message.
    debugPrint('[notifiche] ${tap.conversation.accountId}: action failed, ${e.runtimeType}');
  }
}

/// Desktop (#38): the avvio al login on by default, then the tray. Neither failing keeps Postino from running.
Future<void> _startDesktop() async {
  // A debug run would register the debug build as the login item: there the switch works, the default does not.
  if (!kDebugMode) {
    try {
      await getIt<LaunchAtLoginUseCase>().applyDefault();
    } on Object catch (e) {
      debugPrint('[desktop] avvio al login: $e');
    }
  }
  // Started at login, the runner keeps the window hidden in the tray (#239); unknown reads as started by the user.
  var hidden = false;
  try {
    hidden = await getIt<LaunchAtLoginUseCase>().launchedAtLogin();
  } on Object catch (e) {
    debugPrint('[desktop] avvio al login: $e');
  }
  // The window exists and is shown after the first frame; the AppWindow resolves it then, before the tray exists.
  // A hidden window may draw no frame (frames stop while the app is hidden): it resolves now.
  if (!hidden) await WidgetsBinding.instance.endOfFrame;
  try {
    final window = getIt<AppWindow>();
    await DesktopTray(window, getIt<SystemTray>()).start(
      hidden: hidden,
      tooltip: t.appTitle,
      openLabel: t.tray.open,
      quitLabel: t.tray.quit,
      beforeQuit: () async {
        await getIt<SyncEngine>().stop();
        getIt<SyncSpaceMigration>().stop();
        await getIt<SettingsSync>().stop();
        await getIt<AccountsSettingsMirror>().stop();
        await getIt<PostinoDatabase>().close();
      },
    );
  } on Object catch (e) {
    debugPrint('[desktop] tray: $e');
  }
}

@Main('lib/app')
class const PostinoApp({
  super.key,

  /// What the notification that launched the app opens (cold start): a Conversazione over the Posta unificata, or
  /// the inbox of an Account (its summary, #210).
  final NotificationTarget? launch,
}) extends StatefulWidget {
  @override
  State<PostinoApp> createState() => _PostinoAppState();
}

class _PostinoAppState() extends State<PostinoApp> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<NotificationTarget>? _taps;
  StreamSubscription<void>? _listening;

  /// While the app is in front: the sends that failed in a background task come here (#422).
  ReceivePort? _relayedFailures;

  /// Completed after the frame that drew the Posta unificata.
  final _routed = Completer<void>();

  /// Read once: the pages must not move in the tree while the app runs.
  final _inPanel = _desktop;

  /// Built once: routefly keeps its router in statics.
  late final RouterConfig<Object> _router = Routefly.routerConfig(routes: routes, initialPath: routePaths.posta.path)!;

  @override
  void initState() {
    super.initState();
    getIt<DeviceAttachments>().start();
    getIt<SyncEngine>().start();
    unawaited(_startSettingsSync());
    getIt<PeriodicSchedule>().start();
    unawaited(_indexSearchBacklog());
    // A new version of Postino (#287): at most once a day, at start and back in foreground.
    final updater = getIt<AppUpdater>();
    unawaited(updater.checkDaily());
    // The failure of a send is a Snackbar in front, a notification otherwise (#422); unknown (a test) reads as in front.
    _inFront(switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed => true,
      _ => false,
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) => _inFront(state == AppLifecycleState.resumed),
      onResume: () {
        unawaited(getIt<SyncEngine>().syncAll());
        getIt<SyncSpaceMigration>().retry();
        // The Impostazioni too, without waiting for their poll (#317).
        unawaited(getIt<SettingsSync>().syncNow());
        unawaited(updater.checkDaily());
      },
    );
    // Heard from the start: started at login (#239) the window is hidden and may draw no frame until shown, so the
    // tap shows it first and opens its target once the Posta unificata is drawn.
    _taps = getIt<Notifications>().taps.listen((target) {
      // On desktop the window may be hidden in the tray.
      if (_desktop) unawaited(getIt<AppWindow>().show().catchError((Object e) => debugPrint('[desktop] window: $e')));
      unawaited(
        _routed.future.then((_) {
          if (mounted) _open(target);
        }),
      );
    });
    _whenRouted(() {
      if (widget.launch case final launch?) _open(launch);
      // The fixed notification of the Notifiche immediate (#214).
      _listening = getIt<ImmediateNotifications>().opened.listen(
        (_) => unawaited(Routefly.navigate(routePaths.posta.path)),
      );
      _routed.complete();
    });
  }

  /// The app in front says a failed send with a Snackbar, its own or a background task's; else it is notified (#422).
  void _inFront(bool front) {
    final failures = getIt<SendFailures>()..inForeground = front;
    if (front == (_relayedFailures != null)) return;
    if (_relayedFailures case final port?) stopRelayedFailures(port);
    _relayedFailures = front
        ? listenForRelayedFailures((failure, subject) => unawaited(failures.report(failure, subject: subject)))
        : null;
  }

  /// routefly has no initial stack (#8): the app starts on the Posta unificata, and [then] runs after the frame that
  /// drew it, so a Conversazione opened from there comes back to it with Indietro.
  void _whenRouted(VoidCallback then) {
    final delegate = _router.routerDelegate;
    void drawn() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) then();
    });
    if (delegate.currentConfiguration != null) return drawn();
    void listener() {
      if (delegate.currentConfiguration == null) return;
      delegate.removeListener(listener);
      drawn();
    }

    delegate.addListener(listener);
  }

  /// A Conversazione over the Posta unificata, whichever list was in front: its frame first, so Indietro comes back
  /// to it. An Account's summary opens its inbox, from where Indietro goes to the Posta unificata too (#210).
  void _open(NotificationTarget target) => unawaited(switch (target) {
    ConversationTarget(:final conversation) => _openNotified(conversation),
    AccountTarget(:final accountId) => _navigate(accountPath(accountId)),
    SentTarget() => _openFailed(target),
  });

  /// To a page that must be seen: a panel of the compositore that would hide it leaves only its bar (#425).
  Future<void> _navigate(String path) async {
    getIt<ComposerPanel>().uncoverPages();
    await Routefly.navigate(path);
  }

  /// A send that failed (#422): its message reopens as a Bozza, as its row in Inviati does; when it is no longer
  /// there (sent or removed meanwhile, or an older notification without it), the Inviati of its Account.
  /// Only a failed one: on Android any app can send this tap, naming a message still queued.
  Future<void> _openFailed(SentTarget target) async {
    final SentTarget(:accountId, :messageId, :conversationId) = target;
    if (messageId != null &&
        await reopenAsDraft(
          accountId,
          messageId,
          onlyFailed: true,
          open: (a, id) => openDraft(a, id, from: conversationId),
        )) {
      return;
    }
    await _navigate(labelPath(accountId, sentLabelId));
  }

  /// The notified Conversazione over the Posta unificata; one that only Spam shows (#413), over the Spam of its
  /// Account.
  Future<void> _openNotified(ConversationKey conversation) async {
    final (:accountId, :conversationId) = conversation;
    final spam = await getIt<InboxRepository>().onlyInSpam(accountId, conversationId);
    await _navigate(spam ? labelPath(accountId, spamLabelId) : routePaths.posta.path);
    await WidgetsBinding.instance.endOfFrame;
    openConversation(accountId, conversationId);
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    unawaited(_listening?.cancel());
    if (_relayedFailures case final port?) stopRelayedFailures(port);
    _lifecycle.dispose();
    unawaited(getIt<SyncEngine>().stop());
    getIt<SyncSpaceMigration>().stop();
    unawaited(getIt<SettingsSync>().stop());
    unawaited(getIt<AccountsSettingsMirror>().stop());
    unawaited(getIt<PeriodicSchedule>().stop());
    unawaited(getIt<DeviceAttachments>().stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      routerConfig: _router,
      // After the native splash, the mark opens once over the app, which builds under it (#267).
      // On desktop the compositore is a panel over the pages (#425).
      builder: (context, child) => PostinoBrandIntro(child: _inPanel ? ComposerPanelHost(child: child!) : child!),
      theme: PostinoTheme.light(),
      darkTheme: PostinoTheme.dark(),
      onGenerateTitle: (context) => context.t.appTitle,
      locale: TranslationProvider.of(context).flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      // quill's: without them a tap on a link in the editor throws.
      localizationsDelegates: const [
        // ignore: deprecated_member_use
        ...GlobalMaterialLocalizations.delegates,
        ...FlutterQuillLocalizations.localizationsDelegates,
      ],
    );
  }
}
