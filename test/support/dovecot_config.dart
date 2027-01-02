/// Dove e come chi gira un Dovecot di prova.
typedef DovecotSetup = ({
  String host,
  String home,
  String user,
  String group,
  String uid,
  String gid,
  String password,
  int imaps,
  int sieve,
  int lmtp,
});

/// La configurazione per la [version] di Dovecot: la 2.4 (Ubuntu 26.04) non legge quella della 2.3 (Ubuntu 24.04), né
/// viceversa. [without] sono le estensioni di Sieve da togliere.
String dovecotConfig(String version, DovecotSetup s, {Set<String> without = const {}}) {
  final [major, minor, ...] = [...version.split(RegExp('[^0-9]+')).take(2).map(int.parse)];
  return major > 2 || minor >= 4 ? _config24(s, without) : _config23(s, without);
}

String _config23(DovecotSetup s, Set<String> without) =>
    '''
protocols = imap lmtp sieve
ssl_cert = <${s.home}/cert.pem
ssl_key = <${s.home}/key.pem
ssl_dh =
disable_plaintext_auth = yes
mail_location = maildir:~/Maildir
passdb {
  driver = static
  args = password=${s.password}
}
userdb {
  driver = static
  args = uid=${s.uid} gid=${s.gid} home=${s.home}/mail/%u
}
protocol lmtp {
  mail_plugins = sieve
  postmaster_address = postmaster@localhost
}
plugin {
  sieve = file:~/sieve;active=~/.dovecot.sieve
  ${without.isEmpty ? '' : 'sieve_extensions = ${without.map((e) => '-$e').join(' ')}'}
}
${_common(s)}''';

// Le prime due righe devono venire prima di ogni altra.
String _config24(DovecotSetup s, Set<String> without) =>
    '''
dovecot_config_version = 2.4.0
dovecot_storage_version = 2.4.0
protocols {
  imap = yes
  lmtp = yes
  sieve = yes
}
ssl_server_cert_file = ${s.home}/cert.pem
ssl_server_key_file = ${s.home}/key.pem
auth_allow_cleartext = no
mail_driver = maildir
mail_path = ~/Maildir
passdb static {
  password = ${s.password}
}
userdb static {
  fields {
    uid = ${s.uid}
    gid = ${s.gid}
    home = ${s.home}/mail/%{user}
  }
}
protocol lmtp {
  mail_plugins {
    sieve = yes
  }
  postmaster_address = postmaster@localhost
}
sieve_script personal {
  path = ~/sieve
  active_path = ~/.dovecot.sieve
}
sieve_extensions {
${without.map((e) => '  $e = no').join('\n')}
}
${_common(s)}''';

String _common(DovecotSetup s) =>
    '''
base_dir = ${s.home}/run
log_path = ${s.home}/log
listen = ${s.host}
ssl = yes
default_login_user = ${s.user}
default_internal_user = ${s.user}
default_internal_group = ${s.group}
first_valid_uid = 1
namespace inbox {
  inbox = yes
  separator = /
  mailbox Trash {
    auto = subscribe
    special_use = \\Trash
  }
}
service anvil {
  chroot =
}
service imap-login {
  chroot =
  inet_listener imap {
    port = 0
  }
  inet_listener imaps {
    port = ${s.imaps}
    ssl = yes
  }
}
service managesieve-login {
  chroot =
  inet_listener sieve {
    port = ${s.sieve}
  }
}
service lmtp {
  inet_listener lmtp {
    port = ${s.lmtp}
  }
}
''';
