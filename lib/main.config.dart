// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:get_it/get_it.dart' as _i174;
import 'package:http/http.dart' as _i519;
import 'package:injectable/injectable.dart' as _i526;
import 'package:postino/app/posta/composer_panel.dart' as _i1016;
import 'package:postino/core/data/accounts_lock.dart' as _i681;
import 'package:postino/core/data/accounts_service.dart' as _i413;
import 'package:postino/core/data/accounts_settings_mirror.dart' as _i400;
import 'package:postino/core/data/app_updater_module.dart' as _i671;
import 'package:postino/core/data/attachment_cache.dart' as _i696;
import 'package:postino/core/data/attachment_key_store.dart' as _i142;
import 'package:postino/core/data/auto_labels_store.dart' as _i452;
import 'package:postino/core/data/channel_immediate_notifications.dart'
    as _i103;
import 'package:postino/core/data/channel_screen_guard.dart' as _i780;
import 'package:postino/core/data/contacts_store.dart' as _i863;
import 'package:postino/core/data/desktop/channel_app_menu.dart' as _i249;
import 'package:postino/core/data/desktop/launch_at_login_module.dart' as _i377;
import 'package:postino/core/data/desktop/native_app_window.dart' as _i634;
import 'package:postino/core/data/desktop/native_system_tray.dart' as _i586;
import 'package:postino/core/data/device_attachment_files.dart' as _i877;
import 'package:postino/core/data/device_settings_store.dart' as _i207;
import 'package:postino/core/data/dropbox/dropbox_web_consent.dart' as _i999;
import 'package:postino/core/data/error_log/error_log_module.dart' as _i907;
import 'package:postino/core/data/gmail/google_consent.dart' as _i1009;
import 'package:postino/core/data/imap/enough_connection_tester.dart' as _i782;
import 'package:postino/core/data/imap/enough_server_discovery.dart' as _i26;
import 'package:postino/core/data/local_notifications.dart' as _i102;
import 'package:postino/core/data/mail_store.dart' as _i385;
import 'package:postino/core/data/microsoft/microsoft_consent.dart' as _i801;
import 'package:postino/core/data/model_module.dart' as _i260;
import 'package:postino/core/data/outbox_store.dart' as _i37;
import 'package:postino/core/data/platform_secret_clipboard.dart' as _i909;
import 'package:postino/core/data/platform_services.dart' as _i524;
import 'package:postino/core/data/postino_database.dart' as _i1028;
import 'package:postino/core/data/report_sharer_module.dart' as _i439;
import 'package:postino/core/data/rules/rules_service.dart' as _i508;
import 'package:postino/core/data/s3/s3_probe.dart' as _i300;
import 'package:postino/core/data/search_store.dart' as _i934;
import 'package:postino/core/data/settings_sync.dart' as _i311;
import 'package:postino/core/data/snooze_times_store.dart' as _i559;
import 'package:postino/core/data/swipe_actions_store.dart' as _i588;
import 'package:postino/core/data/sync/auto_labeler.dart' as _i95;
import 'package:postino/core/data/sync/new_mail_notifier.dart' as _i27;
import 'package:postino/core/data/sync/notification_cleanup.dart' as _i555;
import 'package:postino/core/data/sync/periodic_schedule.dart' as _i190;
import 'package:postino/core/data/sync/settings_file_exchange.dart' as _i833;
import 'package:postino/core/data/sync/space_consents.dart' as _i117;
import 'package:postino/core/data/sync/sync_key_store.dart' as _i167;
import 'package:postino/core/data/sync/sync_resume_service.dart' as _i343;
import 'package:postino/core/data/sync/sync_space_activation.dart' as _i1021;
import 'package:postino/core/data/sync/sync_space_migration.dart' as _i738;
import 'package:postino/core/data/sync/sync_space_service.dart' as _i186;
import 'package:postino/core/data/sync_engine.dart' as _i893;
import 'package:postino/core/data/trusted_senders_store.dart' as _i412;
import 'package:postino/core/domain/accounts_repository.dart' as _i382;
import 'package:postino/core/domain/app_menu.dart' as _i247;
import 'package:postino/core/domain/app_updater.dart' as _i834;
import 'package:postino/core/domain/app_window.dart' as _i853;
import 'package:postino/core/domain/attachment_repository.dart' as _i278;
import 'package:postino/core/domain/auto_labels_repository.dart' as _i205;
import 'package:postino/core/domain/connection_tester.dart' as _i967;
import 'package:postino/core/domain/contacts_repository.dart' as _i788;
import 'package:postino/core/domain/copy_access_code_use_case.dart' as _i250;
import 'package:postino/core/domain/device_attachments.dart' as _i418;
import 'package:postino/core/domain/dropbox_consent.dart' as _i817;
import 'package:postino/core/domain/error_log.dart' as _i346;
import 'package:postino/core/domain/google_consent.dart' as _i902;
import 'package:postino/core/domain/immediate_notifications.dart' as _i936;
import 'package:postino/core/domain/immediate_notifications_use_case.dart'
    as _i758;
import 'package:postino/core/domain/inbox_repository.dart' as _i845;
import 'package:postino/core/domain/launch_at_login.dart' as _i462;
import 'package:postino/core/domain/launch_at_login_use_case.dart' as _i166;
import 'package:postino/core/domain/mail_sync.dart' as _i705;
import 'package:postino/core/domain/microsoft_consent.dart' as _i6;
import 'package:postino/core/domain/model_download.dart' as _i96;
import 'package:postino/core/domain/model_manager.dart' as _i689;
import 'package:postino/core/domain/notification_action_use_case.dart' as _i927;
import 'package:postino/core/domain/notifications.dart' as _i184;
import 'package:postino/core/domain/open_conversation.dart' as _i350;
import 'package:postino/core/domain/outbox_repository.dart' as _i700;
import 'package:postino/core/domain/platform_services.dart' as _i398;
import 'package:postino/core/domain/provider_search_use_case.dart' as _i51;
import 'package:postino/core/domain/report_sharer.dart' as _i325;
import 'package:postino/core/domain/rules/rules_repository.dart' as _i655;
import 'package:postino/core/domain/screen_guard.dart' as _i616;
import 'package:postino/core/domain/search_repository.dart' as _i71;
import 'package:postino/core/domain/secret_clipboard.dart' as _i725;
import 'package:postino/core/domain/send_failures.dart' as _i866;
import 'package:postino/core/domain/server_discovery.dart' as _i221;
import 'package:postino/core/domain/settings_file_control.dart' as _i787;
import 'package:postino/core/domain/settings_repository.dart' as _i307;
import 'package:postino/core/domain/settings_sync_control.dart' as _i355;
import 'package:postino/core/domain/snooze_times_repository.dart' as _i218;
import 'package:postino/core/domain/space_consent.dart' as _i188;
import 'package:postino/core/domain/swipe_actions_repository.dart' as _i401;
import 'package:postino/core/domain/sync_resume_repository.dart' as _i208;
import 'package:postino/core/domain/sync_space_repository.dart' as _i92;
import 'package:postino/core/domain/system_tray.dart' as _i739;
import 'package:postino/core/domain/text_embedder.dart' as _i374;
import 'package:postino/core/domain/trusted_senders_repository.dart' as _i359;
import 'package:postino/features/impostazioni/domain/auto_label_switch_use_case.dart'
    as _i320;
import 'package:postino/features/impostazioni/presentation/mobile_qr_camera.dart'
    as _i38;
import 'package:postino/features/impostazioni/presentation/qr_camera.dart'
    as _i961;
import 'package:postino/features/impostazioni/presentation/rule_writes.dart'
    as _i797;
import 'package:postino/features/posta/domain/conversation_label_intents.dart'
    as _i812;
import 'package:postino/features/posta/domain/reply_draft_use_case.dart'
    as _i510;
import 'package:postino/features/posta/domain/triage_passed.dart' as _i1000;
import 'package:postino/features/segnalazione/domain/report_problem_use_case.dart'
    as _i802;

const String _prod = 'prod';

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final httpModule = _$HttpModule();
    final launchAtLoginModule = _$LaunchAtLoginModule();
    final databaseModule = _$DatabaseModule();
    final modelModule = _$ModelModule();
    final reportSharerModule = _$ReportSharerModule();
    final errorLogModule = _$ErrorLogModule();
    final mailStoreModule = _$MailStoreModule();
    final attachmentModule = _$AttachmentModule();
    final appUpdaterModule = _$AppUpdaterModule();
    final settingsSyncModule = _$SettingsSyncModule();
    final syncModule = _$SyncModule();
    gh.lazySingleton<_i1016.ComposerPanel>(() => _i1016.ComposerPanel());
    gh.lazySingleton<_i681.AccountsLock>(() => _i681.AccountsLock());
    gh.lazySingleton<_i350.OpenConversation>(() => _i350.OpenConversation());
    gh.lazySingleton<_i797.RuleWrites>(() => _i797.RuleWrites());
    gh.lazySingleton<_i1000.TriagePassed>(() => _i1000.TriagePassed());
    gh.lazySingleton<_i247.AppMenu>(() => _i249.ChannelAppMenu());
    gh.lazySingleton<_i221.ServerDiscovery>(
      () => _i26.EnoughServerDiscovery(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i936.ImmediateNotifications>(
      () => _i103.ChannelImmediateNotifications(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.Clock>(() => _i524.SystemClock(), registerFor: {_prod});
    gh.lazySingleton<_i398.BackgroundSender>(
      () => _i524.SystemBackgroundSender(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.Connectivity>(
      () => _i524.SystemConnectivity(),
      registerFor: {_prod},
    );
    gh.singleton<_i519.Client>(() => httpModule.client(), registerFor: {_prod});
    gh.lazySingleton<_i462.LaunchAtLogin>(
      () => launchAtLoginModule.launchAtLogin(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i616.ScreenGuard>(
      () => _i780.ChannelScreenGuard(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.SecureStore>(
      () => _i524.KeychainStore(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i725.SecretClipboard>(
      () => _i909.PlatformSecretClipboard(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i398.PeriodicSync>(
      () => _i524.SystemPeriodicSync(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i961.QrCamera>(
      () => _i38.MobileQrCamera(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i739.SystemTray>(
      () => _i586.NativeSystemTray(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.FileSaver>(
      () => _i524.SystemFileSaver(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i967.ConnectionTester>(
      () => _i782.EnoughConnectionTester(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i853.AppWindow>(
      () => _i634.NativeAppWindow(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.SecureStore>(
      () => databaseModule.deviceOnlyKeychain(),
      instanceName: 'deviceOnlyKeychain',
      registerFor: {_prod},
    );
    gh.lazySingleton<_i184.Notifications>(
      () => _i102.LocalNotifications(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.LinkOpener>(
      () => _i524.SystemLinkOpener(),
      registerFor: {_prod},
    );
    gh.singleton<_i398.FilePicker>(
      () => _i524.SystemFilePicker(),
      registerFor: {_prod},
    );
    await gh.singletonAsync<_i689.ModelManager>(
      () => modelModule.modelManager(
        gh<_i519.Client>(),
        gh<_i398.Connectivity>(),
      ),
      registerFor: {_prod},
      preResolve: true,
    );
    gh.lazySingleton<_i300.S3Probe>(
      () => _i300.S3Probe(gh<_i519.Client>(), gh<_i398.Clock>()),
    );
    await gh.singletonAsync<_i325.ReportSharer>(
      () => reportSharerModule.reportSharer(gh<_i398.FileSaver>()),
      registerFor: {_prod},
      preResolve: true,
    );
    await gh.singletonAsync<_i346.ErrorLog>(
      () => errorLogModule.errorLog(
        gh<_i398.SecureStore>(instanceName: 'deviceOnlyKeychain'),
        gh<_i398.Clock>(),
      ),
      registerFor: {_prod},
      preResolve: true,
    );
    gh.lazySingleton<_i866.SendFailures>(
      () => _i866.SendFailures(gh<_i184.Notifications>(), gh<_i346.ErrorLog>()),
    );
    gh.singleton<_i6.MicrosoftConsent>(
      () => _i801.MicrosoftWebConsent(
        gh<_i519.Client>(),
        gh<_i398.Clock>(),
        gh<_i346.ErrorLog>(),
      ),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i142.AttachmentKeyStore>(
      () => _i142.AttachmentKeyStore(gh<_i398.SecureStore>()),
    );
    gh.singleton<_i902.GoogleConsent>(
      () => _i1009.GoogleWebConsent(
        gh<_i519.Client>(),
        gh<_i398.Clock>(),
        gh<_i346.ErrorLog>(),
      ),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i96.ModelDownload>(
      () => modelModule.modelDownload(gh<_i689.ModelManager>()),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i167.SyncKeyStore>(
      () => _i167.SyncKeyStore(
        gh<_i398.SecureStore>(instanceName: 'deviceOnlyKeychain'),
      ),
    );
    gh.singleton<_i817.DropboxConsent>(
      () => _i999.DropboxWebConsent(
        gh<_i519.Client>(),
        gh<_i398.Clock>(),
        gh<_i346.ErrorLog>(),
      ),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i374.TextEmbedder>(
      () => modelModule.textEmbedder(
        gh<_i689.ModelManager>(),
        gh<_i346.ErrorLog>(),
      ),
      registerFor: {_prod},
    );
    await gh.singletonAsync<_i1028.PostinoDatabase>(
      () => databaseModule.database(
        gh<_i398.SecureStore>(instanceName: 'deviceOnlyKeychain'),
        gh<_i346.ErrorLog>(),
      ),
      registerFor: {_prod},
      preResolve: true,
    );
    gh.lazySingleton<_i385.MailStore>(
      () => _i385.MailStore(gh<_i1028.PostinoDatabase>()),
    );
    gh.lazySingleton<_i37.OutboxStore>(
      () => _i37.OutboxStore(gh<_i1028.PostinoDatabase>()),
    );
    gh.lazySingleton<_i700.OutboxRepository>(
      () => mailStoreModule.outboxRepository(gh<_i37.OutboxStore>()),
    );
    await gh.singletonAsync<_i696.AttachmentStorage>(
      () => attachmentModule.attachmentStorage(gh<_i1028.PostinoDatabase>()),
      registerFor: {_prod},
      preResolve: true,
    );
    gh.lazySingleton<_i359.TrustedSendersRepository>(
      () => _i412.TrustedSendersStore(gh<_i1028.PostinoDatabase>()),
    );
    gh.lazySingleton<_i71.SearchRepository>(
      () => _i934.SearchStore(gh<_i1028.PostinoDatabase>()),
    );
    gh.lazySingleton<_i188.SpaceConsent>(
      () => _i117.SpaceConsents(
        gh<_i902.GoogleConsent>(),
        gh<_i817.DropboxConsent>(),
      ),
    );
    gh.lazySingleton<_i418.DeviceAttachments>(
      () => _i877.DeviceAttachmentFiles(
        gh<_i696.AttachmentStorage>(),
        gh<_i142.AttachmentKeyStore>(),
        gh<_i1028.PostinoDatabase>(),
      ),
    );
    gh.lazySingleton<_i307.SettingsRepository>(
      () => _i207.DeviceSettingsStore(gh<_i1028.PostinoDatabase>()),
    );
    gh.lazySingleton<_i845.InboxRepository>(
      () => mailStoreModule.inboxRepository(gh<_i385.MailStore>()),
    );
    gh.lazySingleton<_i190.PeriodicSchedule>(
      () => _i190.PeriodicSchedule(
        gh<_i385.MailStore>(),
        gh<_i398.PeriodicSync>(),
      ),
    );
    gh.lazySingleton<_i555.NotificationCleanup>(
      () => _i555.NotificationCleanup(
        gh<_i1028.PostinoDatabase>(),
        gh<_i184.Notifications>(),
        gh<_i307.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i218.SnoozeTimesRepository>(
      () => _i559.SnoozeTimesStore(
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.lazySingleton<_i401.SwipeActionsRepository>(
      () => _i588.SwipeActionsStore(
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.factory<_i250.CopyAccessCodeUseCase>(
      () => _i250.CopyAccessCodeUseCase(
        gh<_i725.SecretClipboard>(),
        gh<_i307.SettingsRepository>(),
      ),
    );
    gh.factory<_i758.ImmediateNotificationsUseCase>(
      () => _i758.ImmediateNotificationsUseCase(
        gh<_i936.ImmediateNotifications>(),
        gh<_i307.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i787.SettingsFileControl>(
      () => _i833.SettingsFileExchange(
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.lazySingleton<_i834.AppUpdater>(
      () => appUpdaterModule.appUpdater(
        gh<_i519.Client>(),
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
      ),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i205.AutoLabelsRepository>(
      () => _i452.AutoLabelsStore(
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.lazySingleton<_i788.ContactsRepository>(
      () =>
          _i863.ContactsStore(gh<_i1028.PostinoDatabase>(), gh<_i398.Clock>()),
    );
    gh.lazySingleton<_i95.AutoLabeler>(
      () => _i95.AutoLabeler(
        gh<_i1028.PostinoDatabase>(),
        gh<_i205.AutoLabelsRepository>(),
        gh<_i374.TextEmbedder>(),
        gh<_i346.ErrorLog>(),
      ),
    );
    gh.factory<_i320.AutoLabelSwitchUseCase>(
      () => _i320.AutoLabelSwitchUseCase(
        gh<_i205.AutoLabelsRepository>(),
        gh<_i96.ModelDownload>(),
      ),
    );
    gh.lazySingleton<_i738.SyncSpaceMigration>(
      () => _i738.SyncSpaceMigration(
        gh<_i1028.PostinoDatabase>(),
        gh<_i307.SettingsRepository>(),
        gh<_i398.SecureStore>(),
        gh<_i681.AccountsLock>(),
        gh<_i519.Client>(),
        gh<_i398.Clock>(),
        gh<_i398.Connectivity>(),
      ),
    );
    gh.lazySingleton<_i27.NewMailNotifier>(
      () => _i27.NewMailNotifier(
        gh<_i385.MailStore>(),
        gh<_i184.Notifications>(),
        gh<_i350.OpenConversation>(),
        gh<_i307.SettingsRepository>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.factory<_i166.LaunchAtLoginUseCase>(
      () => _i166.LaunchAtLoginUseCase(
        gh<_i462.LaunchAtLogin>(),
        gh<_i307.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i311.SettingsSync>(
      () => _i311.SettingsSync(
        gh<_i1028.PostinoDatabase>(),
        gh<_i307.SettingsRepository>(),
        gh<_i398.Clock>(),
        gh<_i398.Connectivity>(),
        gh<_i167.SyncKeyStore>(),
        gh<_i398.SecureStore>(),
        gh<_i681.AccountsLock>(),
      ),
    );
    gh.lazySingleton<_i1021.SyncSpaceActivation>(
      () => _i1021.SyncSpaceActivation(
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.SecureStore>(),
        gh<_i167.SyncKeyStore>(),
        gh<_i307.SettingsRepository>(),
        gh<_i681.AccountsLock>(),
        gh<_i738.SyncSpaceMigration>(),
      ),
    );
    gh.lazySingleton<_i355.SettingsSyncControl>(
      () => settingsSyncModule.settingsSyncControl(gh<_i311.SettingsSync>()),
    );
    gh.lazySingleton<_i92.SyncSpaceRepository>(
      () => _i186.SyncSpaceService(
        gh<_i188.SpaceConsent>(),
        gh<_i398.SecureStore>(),
        gh<_i307.SettingsRepository>(),
        gh<_i681.AccountsLock>(),
        gh<_i738.SyncSpaceMigration>(),
        gh<_i1021.SyncSpaceActivation>(),
        gh<_i300.S3Probe>(),
      ),
    );
    gh.lazySingleton<_i208.SyncResumeRepository>(
      () => _i343.SyncResumeService(
        gh<_i188.SpaceConsent>(),
        gh<_i167.SyncKeyStore>(),
        gh<_i1021.SyncSpaceActivation>(),
        gh<_i300.S3Probe>(),
        gh<_i1028.PostinoDatabase>(),
        gh<_i519.Client>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.lazySingleton<_i893.SyncEngine>(
      () => _i893.SyncEngine(
        gh<_i385.MailStore>(),
        gh<_i700.OutboxRepository>(),
        gh<_i398.Clock>(),
        gh<_i398.Connectivity>(),
        gh<_i398.BackgroundSender>(),
        gh<_i27.NewMailNotifier>(),
        gh<_i555.NotificationCleanup>(),
        gh<_i95.AutoLabeler>(),
        gh<_i346.ErrorLog>(),
        gh<_i355.SettingsSyncControl>(),
      ),
    );
    gh.lazySingleton<_i705.MailSync>(
      () => syncModule.mailSync(gh<_i893.SyncEngine>()),
    );
    gh.lazySingleton<_i812.ConversationLabelIntents>(
      () => _i812.ConversationLabelIntents(
        gh<_i705.MailSync>(),
        gh<_i845.InboxRepository>(),
        gh<_i398.Clock>(),
      ),
    );
    gh.lazySingleton<_i278.AttachmentRepository>(
      () => _i696.AttachmentCache(
        gh<_i705.MailSync>(),
        gh<_i142.AttachmentKeyStore>(),
        gh<_i398.Clock>(),
        gh<_i696.AttachmentStorage>(),
      ),
    );
    gh.factory<_i510.ReplyDraftUseCase>(
      () => _i510.ReplyDraftUseCase(
        gh<_i705.MailSync>(),
        gh<_i845.InboxRepository>(),
      ),
    );
    gh.lazySingleton<_i400.AccountsSettingsMirror>(
      () => _i400.AccountsSettingsMirror(
        gh<_i1028.PostinoDatabase>(),
        gh<_i385.MailStore>(),
        gh<_i398.SecureStore>(),
        gh<_i681.AccountsLock>(),
        gh<_i278.AttachmentRepository>(),
      ),
    );
    gh.lazySingleton<_i382.AccountsRepository>(
      () => _i413.AccountsService(
        gh<_i385.MailStore>(),
        gh<_i902.GoogleConsent>(),
        gh<_i6.MicrosoftConsent>(),
        gh<_i398.SecureStore>(),
        gh<_i893.SyncEngine>(),
        gh<_i1028.PostinoDatabase>(),
        gh<_i398.Clock>(),
        gh<_i307.SettingsRepository>(),
        gh<_i681.AccountsLock>(),
        gh<_i221.ServerDiscovery>(),
        gh<_i967.ConnectionTester>(),
        gh<_i278.AttachmentRepository>(),
      ),
    );
    gh.factory<_i927.NotificationActionUseCase>(
      () => _i927.NotificationActionUseCase(
        gh<_i705.MailSync>(),
        gh<_i845.InboxRepository>(),
        gh<_i382.AccountsRepository>(),
        gh<_i184.Notifications>(),
        gh<_i307.SettingsRepository>(),
        gh<_i218.SnoozeTimesRepository>(),
        gh<_i398.Clock>(),
        gh<_i250.CopyAccessCodeUseCase>(),
      ),
    );
    gh.factory<_i802.ReportProblemUseCase>(
      () => _i802.ReportProblemUseCase(
        gh<_i346.ErrorLog>(),
        gh<_i382.AccountsRepository>(),
        gh<_i705.MailSync>(),
        gh<_i325.ReportSharer>(),
      ),
    );
    gh.lazySingleton<_i655.RulesRepository>(
      () => _i508.RulesService(
        gh<_i1028.PostinoDatabase>(),
        gh<_i382.AccountsRepository>(),
        gh<_i705.MailSync>(),
      ),
    );
    gh.factory<_i51.ProviderSearchUseCase>(
      () => _i51.ProviderSearchUseCase(
        gh<_i382.AccountsRepository>(),
        gh<_i705.MailSync>(),
      ),
    );
    return this;
  }
}

class _$HttpModule extends _i524.HttpModule {}

class _$LaunchAtLoginModule extends _i377.LaunchAtLoginModule {}

class _$DatabaseModule extends _i524.DatabaseModule {}

class _$ModelModule extends _i260.ModelModule {}

class _$ReportSharerModule extends _i439.ReportSharerModule {}

class _$ErrorLogModule extends _i907.ErrorLogModule {}

class _$MailStoreModule extends _i385.MailStoreModule {}

class _$AttachmentModule extends _i524.AttachmentModule {}

class _$AppUpdaterModule extends _i671.AppUpdaterModule {}

class _$SettingsSyncModule extends _i311.SettingsSyncModule {}

class _$SyncModule extends _i893.SyncModule {}
