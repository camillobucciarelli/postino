// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'postino_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ProviderKind, String> provider =
      GeneratedColumn<String>(
        'provider',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ProviderKind>($AccountsTable.$converterprovider);
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountStatus>($AccountsTable.$converterstatus);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    address,
    provider,
    color,
    position,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      provider: $AccountsTable.$converterprovider.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}provider'],
        )!,
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      status: $AccountsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ProviderKind, String, String> $converterprovider =
      const EnumNameConverter<ProviderKind>(ProviderKind.values);
  static JsonTypeConverter2<AccountStatus, String, String> $converterstatus =
      const EnumNameConverter<AccountStatus>(AccountStatus.values);
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String id;
  final String address;
  final ProviderKind provider;
  final int color;
  final int position;
  final AccountStatus status;
  const AccountRow({
    required this.id,
    required this.address,
    required this.provider,
    required this.color,
    required this.position,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['address'] = Variable<String>(address);
    {
      map['provider'] = Variable<String>(
        $AccountsTable.$converterprovider.toSql(provider),
      );
    }
    map['color'] = Variable<int>(color);
    map['position'] = Variable<int>(position);
    {
      map['status'] = Variable<String>(
        $AccountsTable.$converterstatus.toSql(status),
      );
    }
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      address: Value(address),
      provider: Value(provider),
      color: Value(color),
      position: Value(position),
      status: Value(status),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      address: serializer.fromJson<String>(json['address']),
      provider: $AccountsTable.$converterprovider.fromJson(
        serializer.fromJson<String>(json['provider']),
      ),
      color: serializer.fromJson<int>(json['color']),
      position: serializer.fromJson<int>(json['position']),
      status: $AccountsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'address': serializer.toJson<String>(address),
      'provider': serializer.toJson<String>(
        $AccountsTable.$converterprovider.toJson(provider),
      ),
      'color': serializer.toJson<int>(color),
      'position': serializer.toJson<int>(position),
      'status': serializer.toJson<String>(
        $AccountsTable.$converterstatus.toJson(status),
      ),
    };
  }

  AccountRow copyWith({
    String? id,
    String? address,
    ProviderKind? provider,
    int? color,
    int? position,
    AccountStatus? status,
  }) => AccountRow(
    id: id ?? this.id,
    address: address ?? this.address,
    provider: provider ?? this.provider,
    color: color ?? this.color,
    position: position ?? this.position,
    status: status ?? this.status,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      address: data.address.present ? data.address.value : this.address,
      provider: data.provider.present ? data.provider.value : this.provider,
      color: data.color.present ? data.color.value : this.color,
      position: data.position.present ? data.position.value : this.position,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('address: $address, ')
          ..write('provider: $provider, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, address, provider, color, position, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.address == this.address &&
          other.provider == this.provider &&
          other.color == this.color &&
          other.position == this.position &&
          other.status == this.status);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> address;
  final Value<ProviderKind> provider;
  final Value<int> color;
  final Value<int> position;
  final Value<AccountStatus> status;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.address = const Value.absent(),
    this.provider = const Value.absent(),
    this.color = const Value.absent(),
    this.position = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String address,
    required ProviderKind provider,
    required int color,
    required int position,
    required AccountStatus status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       address = Value(address),
       provider = Value(provider),
       color = Value(color),
       position = Value(position),
       status = Value(status);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? address,
    Expression<String>? provider,
    Expression<int>? color,
    Expression<int>? position,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (address != null) 'address': address,
      if (provider != null) 'provider': provider,
      if (color != null) 'color': color,
      if (position != null) 'position': position,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? address,
    Value<ProviderKind>? provider,
    Value<int>? color,
    Value<int>? position,
    Value<AccountStatus>? status,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      address: address ?? this.address,
      provider: provider ?? this.provider,
      color: color ?? this.color,
      position: position ?? this.position,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(
        $AccountsTable.$converterprovider.toSql(provider.value),
      );
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $AccountsTable.$converterstatus.toSql(status.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('address: $address, ')
          ..write('provider: $provider, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LabelsTable extends Labels with TableInfo<$LabelsTable, LabelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LabelKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LabelKind>($LabelsTable.$converterkind);
  @override
  List<GeneratedColumn> get $columns => [accountId, id, name, kind];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<LabelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, id};
  @override
  LabelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LabelRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: $LabelsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
    );
  }

  @override
  $LabelsTable createAlias(String alias) {
    return $LabelsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LabelKind, String, String> $converterkind =
      const EnumNameConverter<LabelKind>(LabelKind.values);
}

class LabelRow extends DataClass implements Insertable<LabelRow> {
  final String accountId;
  final String id;
  final String name;
  final LabelKind kind;
  const LabelRow({
    required this.accountId,
    required this.id,
    required this.name,
    required this.kind,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>($LabelsTable.$converterkind.toSql(kind));
    }
    return map;
  }

  LabelsCompanion toCompanion(bool nullToAbsent) {
    return LabelsCompanion(
      accountId: Value(accountId),
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
    );
  }

  factory LabelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LabelRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: $LabelsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(
        $LabelsTable.$converterkind.toJson(kind),
      ),
    };
  }

  LabelRow copyWith({
    String? accountId,
    String? id,
    String? name,
    LabelKind? kind,
  }) => LabelRow(
    accountId: accountId ?? this.accountId,
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
  );
  LabelRow copyWithCompanion(LabelsCompanion data) {
    return LabelRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LabelRow(')
          ..write('accountId: $accountId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, id, name, kind);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LabelRow &&
          other.accountId == this.accountId &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind);
}

class LabelsCompanion extends UpdateCompanion<LabelRow> {
  final Value<String> accountId;
  final Value<String> id;
  final Value<String> name;
  final Value<LabelKind> kind;
  final Value<int> rowid;
  const LabelsCompanion({
    this.accountId = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LabelsCompanion.insert({
    required String accountId,
    required String id,
    required String name,
    required LabelKind kind,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       id = Value(id),
       name = Value(name),
       kind = Value(kind);
  static Insertable<LabelRow> custom({
    Expression<String>? accountId,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LabelsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? id,
    Value<String>? name,
    Value<LabelKind>? kind,
    Value<int>? rowid,
  }) {
    return LabelsCompanion(
      accountId: accountId ?? this.accountId,
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $LabelsTable.$converterkind.toSql(kind.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LabelsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessagesTable extends Messages
    with TableInfo<$MessagesTable, MessageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderMeta = const VerificationMeta('sender');
  @override
  late final GeneratedColumn<String> sender = GeneratedColumn<String>(
    'sender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderNameMeta = const VerificationMeta(
    'senderName',
  );
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
    'sender_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipientsMeta = const VerificationMeta(
    'recipients',
  );
  @override
  late final GeneratedColumn<String> recipients = GeneratedColumn<String>(
    'recipients',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ccMeta = const VerificationMeta('cc');
  @override
  late final GeneratedColumn<String> cc = GeneratedColumn<String>(
    'cc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bccMeta = const VerificationMeta('bcc');
  @override
  late final GeneratedColumn<String> bcc = GeneratedColumn<String>(
    'bcc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _replyToMeta = const VerificationMeta(
    'replyTo',
  );
  @override
  late final GeneratedColumn<String> replyTo = GeneratedColumn<String>(
    'reply_to',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referencesMeta = const VerificationMeta(
    'references',
  );
  @override
  late final GeneratedColumn<String> references = GeneratedColumn<String>(
    'references',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snippetMeta = const VerificationMeta(
    'snippet',
  );
  @override
  late final GeneratedColumn<String> snippet = GeneratedColumn<String>(
    'snippet',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<int> date = GeneratedColumn<int>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
  );
  static const VerificationMeta _isStarredMeta = const VerificationMeta(
    'isStarred',
  );
  @override
  late final GeneratedColumn<bool> isStarred = GeneratedColumn<bool>(
    'is_starred',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_starred" IN (0, 1))',
    ),
  );
  static const VerificationMeta _hasAttachmentsMeta = const VerificationMeta(
    'hasAttachments',
  );
  @override
  late final GeneratedColumn<bool> hasAttachments = GeneratedColumn<bool>(
    'has_attachments',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_attachments" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    id,
    messageId,
    conversationId,
    sender,
    senderName,
    recipients,
    cc,
    bcc,
    replyTo,
    references,
    subject,
    snippet,
    date,
    isRead,
    isStarred,
    hasAttachments,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_conversationIdMeta);
    }
    if (data.containsKey('sender')) {
      context.handle(
        _senderMeta,
        sender.isAcceptableOrUnknown(data['sender']!, _senderMeta),
      );
    } else if (isInserting) {
      context.missing(_senderMeta);
    }
    if (data.containsKey('sender_name')) {
      context.handle(
        _senderNameMeta,
        senderName.isAcceptableOrUnknown(data['sender_name']!, _senderNameMeta),
      );
    }
    if (data.containsKey('recipients')) {
      context.handle(
        _recipientsMeta,
        recipients.isAcceptableOrUnknown(data['recipients']!, _recipientsMeta),
      );
    } else if (isInserting) {
      context.missing(_recipientsMeta);
    }
    if (data.containsKey('cc')) {
      context.handle(_ccMeta, cc.isAcceptableOrUnknown(data['cc']!, _ccMeta));
    }
    if (data.containsKey('bcc')) {
      context.handle(
        _bccMeta,
        bcc.isAcceptableOrUnknown(data['bcc']!, _bccMeta),
      );
    }
    if (data.containsKey('reply_to')) {
      context.handle(
        _replyToMeta,
        replyTo.isAcceptableOrUnknown(data['reply_to']!, _replyToMeta),
      );
    }
    if (data.containsKey('references')) {
      context.handle(
        _referencesMeta,
        references.isAcceptableOrUnknown(data['references']!, _referencesMeta),
      );
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('snippet')) {
      context.handle(
        _snippetMeta,
        snippet.isAcceptableOrUnknown(data['snippet']!, _snippetMeta),
      );
    } else if (isInserting) {
      context.missing(_snippetMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    } else if (isInserting) {
      context.missing(_isReadMeta);
    }
    if (data.containsKey('is_starred')) {
      context.handle(
        _isStarredMeta,
        isStarred.isAcceptableOrUnknown(data['is_starred']!, _isStarredMeta),
      );
    } else if (isInserting) {
      context.missing(_isStarredMeta);
    }
    if (data.containsKey('has_attachments')) {
      context.handle(
        _hasAttachmentsMeta,
        hasAttachments.isAcceptableOrUnknown(
          data['has_attachments']!,
          _hasAttachmentsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, id};
  @override
  MessageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      )!,
      sender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender'],
      )!,
      senderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_name'],
      ),
      recipients: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipients'],
      )!,
      cc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cc'],
      )!,
      bcc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bcc'],
      )!,
      replyTo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply_to'],
      ),
      references: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}references'],
      ),
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      snippet: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snippet'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date'],
      )!,
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      isStarred: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_starred'],
      )!,
      hasAttachments: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_attachments'],
      ),
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }
}

class MessageRow extends DataClass implements Insertable<MessageRow> {
  final String accountId;
  final String id;
  final String messageId;
  final String conversationId;

  /// The sender's address; [senderName] its display name, if the `From` header has one (v7).
  final String sender;
  final String? senderName;

  /// To and Cc, one `Name <address>` or bare address per line (v7: they were comma separated).
  final String recipients;
  final String cc;

  /// Bcc, as [cc]; only Bozze and sent messages have one (v10).
  final String bcc;

  /// The `Reply-To` mailbox and the `References` Message-IDs, one per line; null in rows cached before v12 (#37; #36 takes v11 with its outbox).
  final String? replyTo;
  final String? references;
  final String subject;
  final String snippet;

  /// Milliseconds since epoch, UTC.
  final int date;
  final bool isRead;
  final bool isStarred;

  /// Whether the message has attachments; null until known (rows before v23, Providers that do not say): the
  /// `has_attachments` of the Provider, or its structure, or the downloaded body, whichever came last (#206).
  final bool? hasAttachments;
  const MessageRow({
    required this.accountId,
    required this.id,
    required this.messageId,
    required this.conversationId,
    required this.sender,
    this.senderName,
    required this.recipients,
    required this.cc,
    required this.bcc,
    this.replyTo,
    this.references,
    required this.subject,
    required this.snippet,
    required this.date,
    required this.isRead,
    required this.isStarred,
    this.hasAttachments,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['id'] = Variable<String>(id);
    map['message_id'] = Variable<String>(messageId);
    map['conversation_id'] = Variable<String>(conversationId);
    map['sender'] = Variable<String>(sender);
    if (!nullToAbsent || senderName != null) {
      map['sender_name'] = Variable<String>(senderName);
    }
    map['recipients'] = Variable<String>(recipients);
    map['cc'] = Variable<String>(cc);
    map['bcc'] = Variable<String>(bcc);
    if (!nullToAbsent || replyTo != null) {
      map['reply_to'] = Variable<String>(replyTo);
    }
    if (!nullToAbsent || references != null) {
      map['references'] = Variable<String>(references);
    }
    map['subject'] = Variable<String>(subject);
    map['snippet'] = Variable<String>(snippet);
    map['date'] = Variable<int>(date);
    map['is_read'] = Variable<bool>(isRead);
    map['is_starred'] = Variable<bool>(isStarred);
    if (!nullToAbsent || hasAttachments != null) {
      map['has_attachments'] = Variable<bool>(hasAttachments);
    }
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      accountId: Value(accountId),
      id: Value(id),
      messageId: Value(messageId),
      conversationId: Value(conversationId),
      sender: Value(sender),
      senderName: senderName == null && nullToAbsent
          ? const Value.absent()
          : Value(senderName),
      recipients: Value(recipients),
      cc: Value(cc),
      bcc: Value(bcc),
      replyTo: replyTo == null && nullToAbsent
          ? const Value.absent()
          : Value(replyTo),
      references: references == null && nullToAbsent
          ? const Value.absent()
          : Value(references),
      subject: Value(subject),
      snippet: Value(snippet),
      date: Value(date),
      isRead: Value(isRead),
      isStarred: Value(isStarred),
      hasAttachments: hasAttachments == null && nullToAbsent
          ? const Value.absent()
          : Value(hasAttachments),
    );
  }

  factory MessageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      id: serializer.fromJson<String>(json['id']),
      messageId: serializer.fromJson<String>(json['messageId']),
      conversationId: serializer.fromJson<String>(json['conversationId']),
      sender: serializer.fromJson<String>(json['sender']),
      senderName: serializer.fromJson<String?>(json['senderName']),
      recipients: serializer.fromJson<String>(json['recipients']),
      cc: serializer.fromJson<String>(json['cc']),
      bcc: serializer.fromJson<String>(json['bcc']),
      replyTo: serializer.fromJson<String?>(json['replyTo']),
      references: serializer.fromJson<String?>(json['references']),
      subject: serializer.fromJson<String>(json['subject']),
      snippet: serializer.fromJson<String>(json['snippet']),
      date: serializer.fromJson<int>(json['date']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      isStarred: serializer.fromJson<bool>(json['isStarred']),
      hasAttachments: serializer.fromJson<bool?>(json['hasAttachments']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'id': serializer.toJson<String>(id),
      'messageId': serializer.toJson<String>(messageId),
      'conversationId': serializer.toJson<String>(conversationId),
      'sender': serializer.toJson<String>(sender),
      'senderName': serializer.toJson<String?>(senderName),
      'recipients': serializer.toJson<String>(recipients),
      'cc': serializer.toJson<String>(cc),
      'bcc': serializer.toJson<String>(bcc),
      'replyTo': serializer.toJson<String?>(replyTo),
      'references': serializer.toJson<String?>(references),
      'subject': serializer.toJson<String>(subject),
      'snippet': serializer.toJson<String>(snippet),
      'date': serializer.toJson<int>(date),
      'isRead': serializer.toJson<bool>(isRead),
      'isStarred': serializer.toJson<bool>(isStarred),
      'hasAttachments': serializer.toJson<bool?>(hasAttachments),
    };
  }

  MessageRow copyWith({
    String? accountId,
    String? id,
    String? messageId,
    String? conversationId,
    String? sender,
    Value<String?> senderName = const Value.absent(),
    String? recipients,
    String? cc,
    String? bcc,
    Value<String?> replyTo = const Value.absent(),
    Value<String?> references = const Value.absent(),
    String? subject,
    String? snippet,
    int? date,
    bool? isRead,
    bool? isStarred,
    Value<bool?> hasAttachments = const Value.absent(),
  }) => MessageRow(
    accountId: accountId ?? this.accountId,
    id: id ?? this.id,
    messageId: messageId ?? this.messageId,
    conversationId: conversationId ?? this.conversationId,
    sender: sender ?? this.sender,
    senderName: senderName.present ? senderName.value : this.senderName,
    recipients: recipients ?? this.recipients,
    cc: cc ?? this.cc,
    bcc: bcc ?? this.bcc,
    replyTo: replyTo.present ? replyTo.value : this.replyTo,
    references: references.present ? references.value : this.references,
    subject: subject ?? this.subject,
    snippet: snippet ?? this.snippet,
    date: date ?? this.date,
    isRead: isRead ?? this.isRead,
    isStarred: isStarred ?? this.isStarred,
    hasAttachments: hasAttachments.present
        ? hasAttachments.value
        : this.hasAttachments,
  );
  MessageRow copyWithCompanion(MessagesCompanion data) {
    return MessageRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      id: data.id.present ? data.id.value : this.id,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      sender: data.sender.present ? data.sender.value : this.sender,
      senderName: data.senderName.present
          ? data.senderName.value
          : this.senderName,
      recipients: data.recipients.present
          ? data.recipients.value
          : this.recipients,
      cc: data.cc.present ? data.cc.value : this.cc,
      bcc: data.bcc.present ? data.bcc.value : this.bcc,
      replyTo: data.replyTo.present ? data.replyTo.value : this.replyTo,
      references: data.references.present
          ? data.references.value
          : this.references,
      subject: data.subject.present ? data.subject.value : this.subject,
      snippet: data.snippet.present ? data.snippet.value : this.snippet,
      date: data.date.present ? data.date.value : this.date,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      isStarred: data.isStarred.present ? data.isStarred.value : this.isStarred,
      hasAttachments: data.hasAttachments.present
          ? data.hasAttachments.value
          : this.hasAttachments,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageRow(')
          ..write('accountId: $accountId, ')
          ..write('id: $id, ')
          ..write('messageId: $messageId, ')
          ..write('conversationId: $conversationId, ')
          ..write('sender: $sender, ')
          ..write('senderName: $senderName, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('replyTo: $replyTo, ')
          ..write('references: $references, ')
          ..write('subject: $subject, ')
          ..write('snippet: $snippet, ')
          ..write('date: $date, ')
          ..write('isRead: $isRead, ')
          ..write('isStarred: $isStarred, ')
          ..write('hasAttachments: $hasAttachments')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    id,
    messageId,
    conversationId,
    sender,
    senderName,
    recipients,
    cc,
    bcc,
    replyTo,
    references,
    subject,
    snippet,
    date,
    isRead,
    isStarred,
    hasAttachments,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageRow &&
          other.accountId == this.accountId &&
          other.id == this.id &&
          other.messageId == this.messageId &&
          other.conversationId == this.conversationId &&
          other.sender == this.sender &&
          other.senderName == this.senderName &&
          other.recipients == this.recipients &&
          other.cc == this.cc &&
          other.bcc == this.bcc &&
          other.replyTo == this.replyTo &&
          other.references == this.references &&
          other.subject == this.subject &&
          other.snippet == this.snippet &&
          other.date == this.date &&
          other.isRead == this.isRead &&
          other.isStarred == this.isStarred &&
          other.hasAttachments == this.hasAttachments);
}

class MessagesCompanion extends UpdateCompanion<MessageRow> {
  final Value<String> accountId;
  final Value<String> id;
  final Value<String> messageId;
  final Value<String> conversationId;
  final Value<String> sender;
  final Value<String?> senderName;
  final Value<String> recipients;
  final Value<String> cc;
  final Value<String> bcc;
  final Value<String?> replyTo;
  final Value<String?> references;
  final Value<String> subject;
  final Value<String> snippet;
  final Value<int> date;
  final Value<bool> isRead;
  final Value<bool> isStarred;
  final Value<bool?> hasAttachments;
  final Value<int> rowid;
  const MessagesCompanion({
    this.accountId = const Value.absent(),
    this.id = const Value.absent(),
    this.messageId = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.sender = const Value.absent(),
    this.senderName = const Value.absent(),
    this.recipients = const Value.absent(),
    this.cc = const Value.absent(),
    this.bcc = const Value.absent(),
    this.replyTo = const Value.absent(),
    this.references = const Value.absent(),
    this.subject = const Value.absent(),
    this.snippet = const Value.absent(),
    this.date = const Value.absent(),
    this.isRead = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.hasAttachments = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String accountId,
    required String id,
    required String messageId,
    required String conversationId,
    required String sender,
    this.senderName = const Value.absent(),
    required String recipients,
    this.cc = const Value.absent(),
    this.bcc = const Value.absent(),
    this.replyTo = const Value.absent(),
    this.references = const Value.absent(),
    required String subject,
    required String snippet,
    required int date,
    required bool isRead,
    required bool isStarred,
    this.hasAttachments = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       id = Value(id),
       messageId = Value(messageId),
       conversationId = Value(conversationId),
       sender = Value(sender),
       recipients = Value(recipients),
       subject = Value(subject),
       snippet = Value(snippet),
       date = Value(date),
       isRead = Value(isRead),
       isStarred = Value(isStarred);
  static Insertable<MessageRow> custom({
    Expression<String>? accountId,
    Expression<String>? id,
    Expression<String>? messageId,
    Expression<String>? conversationId,
    Expression<String>? sender,
    Expression<String>? senderName,
    Expression<String>? recipients,
    Expression<String>? cc,
    Expression<String>? bcc,
    Expression<String>? replyTo,
    Expression<String>? references,
    Expression<String>? subject,
    Expression<String>? snippet,
    Expression<int>? date,
    Expression<bool>? isRead,
    Expression<bool>? isStarred,
    Expression<bool>? hasAttachments,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (id != null) 'id': id,
      if (messageId != null) 'message_id': messageId,
      if (conversationId != null) 'conversation_id': conversationId,
      if (sender != null) 'sender': sender,
      if (senderName != null) 'sender_name': senderName,
      if (recipients != null) 'recipients': recipients,
      if (cc != null) 'cc': cc,
      if (bcc != null) 'bcc': bcc,
      if (replyTo != null) 'reply_to': replyTo,
      if (references != null) 'references': references,
      if (subject != null) 'subject': subject,
      if (snippet != null) 'snippet': snippet,
      if (date != null) 'date': date,
      if (isRead != null) 'is_read': isRead,
      if (isStarred != null) 'is_starred': isStarred,
      if (hasAttachments != null) 'has_attachments': hasAttachments,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? id,
    Value<String>? messageId,
    Value<String>? conversationId,
    Value<String>? sender,
    Value<String?>? senderName,
    Value<String>? recipients,
    Value<String>? cc,
    Value<String>? bcc,
    Value<String?>? replyTo,
    Value<String?>? references,
    Value<String>? subject,
    Value<String>? snippet,
    Value<int>? date,
    Value<bool>? isRead,
    Value<bool>? isStarred,
    Value<bool?>? hasAttachments,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      accountId: accountId ?? this.accountId,
      id: id ?? this.id,
      messageId: messageId ?? this.messageId,
      conversationId: conversationId ?? this.conversationId,
      sender: sender ?? this.sender,
      senderName: senderName ?? this.senderName,
      recipients: recipients ?? this.recipients,
      cc: cc ?? this.cc,
      bcc: bcc ?? this.bcc,
      replyTo: replyTo ?? this.replyTo,
      references: references ?? this.references,
      subject: subject ?? this.subject,
      snippet: snippet ?? this.snippet,
      date: date ?? this.date,
      isRead: isRead ?? this.isRead,
      isStarred: isStarred ?? this.isStarred,
      hasAttachments: hasAttachments ?? this.hasAttachments,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (sender.present) {
      map['sender'] = Variable<String>(sender.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (recipients.present) {
      map['recipients'] = Variable<String>(recipients.value);
    }
    if (cc.present) {
      map['cc'] = Variable<String>(cc.value);
    }
    if (bcc.present) {
      map['bcc'] = Variable<String>(bcc.value);
    }
    if (replyTo.present) {
      map['reply_to'] = Variable<String>(replyTo.value);
    }
    if (references.present) {
      map['references'] = Variable<String>(references.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (snippet.present) {
      map['snippet'] = Variable<String>(snippet.value);
    }
    if (date.present) {
      map['date'] = Variable<int>(date.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (isStarred.present) {
      map['is_starred'] = Variable<bool>(isStarred.value);
    }
    if (hasAttachments.present) {
      map['has_attachments'] = Variable<bool>(hasAttachments.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('id: $id, ')
          ..write('messageId: $messageId, ')
          ..write('conversationId: $conversationId, ')
          ..write('sender: $sender, ')
          ..write('senderName: $senderName, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('replyTo: $replyTo, ')
          ..write('references: $references, ')
          ..write('subject: $subject, ')
          ..write('snippet: $snippet, ')
          ..write('date: $date, ')
          ..write('isRead: $isRead, ')
          ..write('isStarred: $isStarred, ')
          ..write('hasAttachments: $hasAttachments, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageLabelsTable extends MessageLabels
    with TableInfo<$MessageLabelsTable, MessageLabelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageLabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelIdMeta = const VerificationMeta(
    'labelId',
  );
  @override
  late final GeneratedColumn<String> labelId = GeneratedColumn<String>(
    'label_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, messageId, labelId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageLabelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('label_id')) {
      context.handle(
        _labelIdMeta,
        labelId.isAcceptableOrUnknown(data['label_id']!, _labelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_labelIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId, labelId};
  @override
  MessageLabelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageLabelRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      labelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label_id'],
      )!,
    );
  }

  @override
  $MessageLabelsTable createAlias(String alias) {
    return $MessageLabelsTable(attachedDatabase, alias);
  }
}

class MessageLabelRow extends DataClass implements Insertable<MessageLabelRow> {
  final String accountId;
  final String messageId;
  final String labelId;
  const MessageLabelRow({
    required this.accountId,
    required this.messageId,
    required this.labelId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['label_id'] = Variable<String>(labelId);
    return map;
  }

  MessageLabelsCompanion toCompanion(bool nullToAbsent) {
    return MessageLabelsCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      labelId: Value(labelId),
    );
  }

  factory MessageLabelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageLabelRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      labelId: serializer.fromJson<String>(json['labelId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'labelId': serializer.toJson<String>(labelId),
    };
  }

  MessageLabelRow copyWith({
    String? accountId,
    String? messageId,
    String? labelId,
  }) => MessageLabelRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    labelId: labelId ?? this.labelId,
  );
  MessageLabelRow copyWithCompanion(MessageLabelsCompanion data) {
    return MessageLabelRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      labelId: data.labelId.present ? data.labelId.value : this.labelId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageLabelRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('labelId: $labelId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, messageId, labelId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageLabelRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.labelId == this.labelId);
}

class MessageLabelsCompanion extends UpdateCompanion<MessageLabelRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> labelId;
  final Value<int> rowid;
  const MessageLabelsCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.labelId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageLabelsCompanion.insert({
    required String accountId,
    required String messageId,
    required String labelId,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       labelId = Value(labelId);
  static Insertable<MessageLabelRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? labelId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (labelId != null) 'label_id': labelId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageLabelsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? labelId,
    Value<int>? rowid,
  }) {
    return MessageLabelsCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      labelId: labelId ?? this.labelId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (labelId.present) {
      map['label_id'] = Variable<String>(labelId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageLabelsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('labelId: $labelId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BodiesTable extends Bodies with TableInfo<$BodiesTable, BodyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BodiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BodyKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(BodyKind.testo.name),
      ).withConverter<BodyKind>($BodiesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<List<Attachment>?, String>
  attachments = GeneratedColumn<String>(
    'attachments',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<Attachment>?>($BodiesTable.$converterattachmentsn);
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    messageId,
    body,
    kind,
    attachments,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bodies';
  @override
  VerificationContext validateIntegrity(
    Insertable<BodyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId};
  @override
  BodyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BodyRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      kind: $BodiesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      attachments: $BodiesTable.$converterattachmentsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}attachments'],
        ),
      ),
    );
  }

  @override
  $BodiesTable createAlias(String alias) {
    return $BodiesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BodyKind, String, String> $converterkind =
      const EnumNameConverter<BodyKind>(BodyKind.values);
  static TypeConverter<List<Attachment>, String> $converterattachments =
      const AttachmentsConverter();
  static TypeConverter<List<Attachment>?, String?> $converterattachmentsn =
      NullAwareTypeConverter.wrap($converterattachments);
}

class BodyRow extends DataClass implements Insertable<BodyRow> {
  final String accountId;
  final String messageId;
  final String body;

  /// HTML or plain text; the default only fills the rows of v1-v4, which the migration then sorts.
  final BodyKind kind;

  /// The attachments, as JSON `[{"id", "name", "size"}]` (v9); null in rows stored before, which did not know them.
  final List<Attachment>? attachments;
  const BodyRow({
    required this.accountId,
    required this.messageId,
    required this.body,
    required this.kind,
    this.attachments,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['body'] = Variable<String>(body);
    {
      map['kind'] = Variable<String>($BodiesTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(
        $BodiesTable.$converterattachmentsn.toSql(attachments),
      );
    }
    return map;
  }

  BodiesCompanion toCompanion(bool nullToAbsent) {
    return BodiesCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      body: Value(body),
      kind: Value(kind),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
    );
  }

  factory BodyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BodyRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      body: serializer.fromJson<String>(json['body']),
      kind: $BodiesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      attachments: serializer.fromJson<List<Attachment>?>(json['attachments']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'body': serializer.toJson<String>(body),
      'kind': serializer.toJson<String>(
        $BodiesTable.$converterkind.toJson(kind),
      ),
      'attachments': serializer.toJson<List<Attachment>?>(attachments),
    };
  }

  BodyRow copyWith({
    String? accountId,
    String? messageId,
    String? body,
    BodyKind? kind,
    Value<List<Attachment>?> attachments = const Value.absent(),
  }) => BodyRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    body: body ?? this.body,
    kind: kind ?? this.kind,
    attachments: attachments.present ? attachments.value : this.attachments,
  );
  BodyRow copyWithCompanion(BodiesCompanion data) {
    return BodyRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      body: data.body.present ? data.body.value : this.body,
      kind: data.kind.present ? data.kind.value : this.kind,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BodyRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('body: $body, ')
          ..write('kind: $kind, ')
          ..write('attachments: $attachments')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountId, messageId, body, kind, attachments);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BodyRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.body == this.body &&
          other.kind == this.kind &&
          other.attachments == this.attachments);
}

class BodiesCompanion extends UpdateCompanion<BodyRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> body;
  final Value<BodyKind> kind;
  final Value<List<Attachment>?> attachments;
  final Value<int> rowid;
  const BodiesCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.body = const Value.absent(),
    this.kind = const Value.absent(),
    this.attachments = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BodiesCompanion.insert({
    required String accountId,
    required String messageId,
    required String body,
    this.kind = const Value.absent(),
    this.attachments = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       body = Value(body);
  static Insertable<BodyRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? body,
    Expression<String>? kind,
    Expression<String>? attachments,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (body != null) 'body': body,
      if (kind != null) 'kind': kind,
      if (attachments != null) 'attachments': attachments,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BodiesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? body,
    Value<BodyKind>? kind,
    Value<List<Attachment>?>? attachments,
    Value<int>? rowid,
  }) {
    return BodiesCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      body: body ?? this.body,
      kind: kind ?? this.kind,
      attachments: attachments ?? this.attachments,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $BodiesTable.$converterkind.toSql(kind.value),
      );
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(
        $BodiesTable.$converterattachmentsn.toSql(attachments.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BodiesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('body: $body, ')
          ..write('kind: $kind, ')
          ..write('attachments: $attachments, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncCursorsTable extends SyncCursors
    with TableInfo<$SyncCursorsTable, SyncCursorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncCursorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<String> cursor = GeneratedColumn<String>(
    'cursor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, cursor];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_cursors';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncCursorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    } else if (isInserting) {
      context.missing(_cursorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId};
  @override
  SyncCursorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncCursorRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cursor'],
      )!,
    );
  }

  @override
  $SyncCursorsTable createAlias(String alias) {
    return $SyncCursorsTable(attachedDatabase, alias);
  }
}

class SyncCursorRow extends DataClass implements Insertable<SyncCursorRow> {
  final String accountId;
  final String cursor;
  const SyncCursorRow({required this.accountId, required this.cursor});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['cursor'] = Variable<String>(cursor);
    return map;
  }

  SyncCursorsCompanion toCompanion(bool nullToAbsent) {
    return SyncCursorsCompanion(
      accountId: Value(accountId),
      cursor: Value(cursor),
    );
  }

  factory SyncCursorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncCursorRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      cursor: serializer.fromJson<String>(json['cursor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'cursor': serializer.toJson<String>(cursor),
    };
  }

  SyncCursorRow copyWith({String? accountId, String? cursor}) => SyncCursorRow(
    accountId: accountId ?? this.accountId,
    cursor: cursor ?? this.cursor,
  );
  SyncCursorRow copyWithCompanion(SyncCursorsCompanion data) {
    return SyncCursorRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorRow(')
          ..write('accountId: $accountId, ')
          ..write('cursor: $cursor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, cursor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncCursorRow &&
          other.accountId == this.accountId &&
          other.cursor == this.cursor);
}

class SyncCursorsCompanion extends UpdateCompanion<SyncCursorRow> {
  final Value<String> accountId;
  final Value<String> cursor;
  final Value<int> rowid;
  const SyncCursorsCompanion({
    this.accountId = const Value.absent(),
    this.cursor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncCursorsCompanion.insert({
    required String accountId,
    required String cursor,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       cursor = Value(cursor);
  static Insertable<SyncCursorRow> custom({
    Expression<String>? accountId,
    Expression<String>? cursor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (cursor != null) 'cursor': cursor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncCursorsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? cursor,
    Value<int>? rowid,
  }) {
    return SyncCursorsCompanion(
      accountId: accountId ?? this.accountId,
      cursor: cursor ?? this.cursor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<String>(cursor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncCursorsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('cursor: $cursor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IntentsTable extends Intents with TableInfo<$IntentsTable, IntentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IntentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attributeMeta = const VerificationMeta(
    'attribute',
  );
  @override
  late final GeneratedColumn<String> attribute = GeneratedColumn<String>(
    'attribute',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wantedMeta = const VerificationMeta('wanted');
  @override
  late final GeneratedColumn<String> wanted = GeneratedColumn<String>(
    'wanted',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedMeta = const VerificationMeta(
    'expected',
  );
  @override
  late final GeneratedColumn<String> expected = GeneratedColumn<String>(
    'expected',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heldUntilMeta = const VerificationMeta(
    'heldUntil',
  );
  @override
  late final GeneratedColumn<int> heldUntil = GeneratedColumn<int>(
    'held_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousMeta = const VerificationMeta(
    'previous',
  );
  @override
  late final GeneratedColumn<String> previous = GeneratedColumn<String>(
    'previous',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<String> synced = GeneratedColumn<String>(
    'synced',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rfcMessageIdMeta = const VerificationMeta(
    'rfcMessageId',
  );
  @override
  late final GeneratedColumn<String> rfcMessageId = GeneratedColumn<String>(
    'rfc_message_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    messageId,
    attribute,
    wanted,
    expected,
    heldUntil,
    previous,
    synced,
    rfcMessageId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'intents';
  @override
  VerificationContext validateIntegrity(
    Insertable<IntentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('attribute')) {
      context.handle(
        _attributeMeta,
        attribute.isAcceptableOrUnknown(data['attribute']!, _attributeMeta),
      );
    } else if (isInserting) {
      context.missing(_attributeMeta);
    }
    if (data.containsKey('wanted')) {
      context.handle(
        _wantedMeta,
        wanted.isAcceptableOrUnknown(data['wanted']!, _wantedMeta),
      );
    } else if (isInserting) {
      context.missing(_wantedMeta);
    }
    if (data.containsKey('expected')) {
      context.handle(
        _expectedMeta,
        expected.isAcceptableOrUnknown(data['expected']!, _expectedMeta),
      );
    }
    if (data.containsKey('held_until')) {
      context.handle(
        _heldUntilMeta,
        heldUntil.isAcceptableOrUnknown(data['held_until']!, _heldUntilMeta),
      );
    }
    if (data.containsKey('previous')) {
      context.handle(
        _previousMeta,
        previous.isAcceptableOrUnknown(data['previous']!, _previousMeta),
      );
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    }
    if (data.containsKey('rfc_message_id')) {
      context.handle(
        _rfcMessageIdMeta,
        rfcMessageId.isAcceptableOrUnknown(
          data['rfc_message_id']!,
          _rfcMessageIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId, attribute};
  @override
  IntentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IntentRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      attribute: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attribute'],
      )!,
      wanted: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wanted'],
      )!,
      expected: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expected'],
      ),
      heldUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}held_until'],
      ),
      previous: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous'],
      ),
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced'],
      ),
      rfcMessageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rfc_message_id'],
      ),
    );
  }

  @override
  $IntentsTable createAlias(String alias) {
    return $IntentsTable(attachedDatabase, alias);
  }
}

class IntentRow extends DataClass implements Insertable<IntentRow> {
  final String accountId;

  /// Provider-side id of the message.
  final String messageId;

  /// `read`, `starred`, `placement` or `label:<id>` (`MailAction.attribute`).
  final String attribute;
  final String wanted;

  /// Null: the replay forces the write («tieni la mia» of a Conflitto).
  final String? expected;

  /// Milliseconds since epoch: the voce is «trattenuta» (its Annulla is still offered) and waits until then.
  final int? heldUntil;

  /// What [wanted] was before the held Azione merged into this voce: its Annulla puts it back.
  final String? previous;

  /// The Provider's value the last sync brought while the voce waited (null: none since the enqueue). Taking the
  /// voce back (Annulla, a refusal) shows it instead of the stale [expected]; the replay still expects [expected],
  /// so a change elsewhere is a Conflitto (ADR 0008).
  final String? synced;

  /// The Message-ID (RFC 5322) of the message when the voce was queued, v20: an adapter whose Provider ids change
  /// when a message moves (IMAP) finds it again by it, though a sync has removed the old id from here. Null for the
  /// voci queued before, and for a message the Account no longer had.
  final String? rfcMessageId;
  const IntentRow({
    required this.accountId,
    required this.messageId,
    required this.attribute,
    required this.wanted,
    this.expected,
    this.heldUntil,
    this.previous,
    this.synced,
    this.rfcMessageId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['attribute'] = Variable<String>(attribute);
    map['wanted'] = Variable<String>(wanted);
    if (!nullToAbsent || expected != null) {
      map['expected'] = Variable<String>(expected);
    }
    if (!nullToAbsent || heldUntil != null) {
      map['held_until'] = Variable<int>(heldUntil);
    }
    if (!nullToAbsent || previous != null) {
      map['previous'] = Variable<String>(previous);
    }
    if (!nullToAbsent || synced != null) {
      map['synced'] = Variable<String>(synced);
    }
    if (!nullToAbsent || rfcMessageId != null) {
      map['rfc_message_id'] = Variable<String>(rfcMessageId);
    }
    return map;
  }

  IntentsCompanion toCompanion(bool nullToAbsent) {
    return IntentsCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      attribute: Value(attribute),
      wanted: Value(wanted),
      expected: expected == null && nullToAbsent
          ? const Value.absent()
          : Value(expected),
      heldUntil: heldUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(heldUntil),
      previous: previous == null && nullToAbsent
          ? const Value.absent()
          : Value(previous),
      synced: synced == null && nullToAbsent
          ? const Value.absent()
          : Value(synced),
      rfcMessageId: rfcMessageId == null && nullToAbsent
          ? const Value.absent()
          : Value(rfcMessageId),
    );
  }

  factory IntentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IntentRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      attribute: serializer.fromJson<String>(json['attribute']),
      wanted: serializer.fromJson<String>(json['wanted']),
      expected: serializer.fromJson<String?>(json['expected']),
      heldUntil: serializer.fromJson<int?>(json['heldUntil']),
      previous: serializer.fromJson<String?>(json['previous']),
      synced: serializer.fromJson<String?>(json['synced']),
      rfcMessageId: serializer.fromJson<String?>(json['rfcMessageId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'attribute': serializer.toJson<String>(attribute),
      'wanted': serializer.toJson<String>(wanted),
      'expected': serializer.toJson<String?>(expected),
      'heldUntil': serializer.toJson<int?>(heldUntil),
      'previous': serializer.toJson<String?>(previous),
      'synced': serializer.toJson<String?>(synced),
      'rfcMessageId': serializer.toJson<String?>(rfcMessageId),
    };
  }

  IntentRow copyWith({
    String? accountId,
    String? messageId,
    String? attribute,
    String? wanted,
    Value<String?> expected = const Value.absent(),
    Value<int?> heldUntil = const Value.absent(),
    Value<String?> previous = const Value.absent(),
    Value<String?> synced = const Value.absent(),
    Value<String?> rfcMessageId = const Value.absent(),
  }) => IntentRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    attribute: attribute ?? this.attribute,
    wanted: wanted ?? this.wanted,
    expected: expected.present ? expected.value : this.expected,
    heldUntil: heldUntil.present ? heldUntil.value : this.heldUntil,
    previous: previous.present ? previous.value : this.previous,
    synced: synced.present ? synced.value : this.synced,
    rfcMessageId: rfcMessageId.present ? rfcMessageId.value : this.rfcMessageId,
  );
  IntentRow copyWithCompanion(IntentsCompanion data) {
    return IntentRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      attribute: data.attribute.present ? data.attribute.value : this.attribute,
      wanted: data.wanted.present ? data.wanted.value : this.wanted,
      expected: data.expected.present ? data.expected.value : this.expected,
      heldUntil: data.heldUntil.present ? data.heldUntil.value : this.heldUntil,
      previous: data.previous.present ? data.previous.value : this.previous,
      synced: data.synced.present ? data.synced.value : this.synced,
      rfcMessageId: data.rfcMessageId.present
          ? data.rfcMessageId.value
          : this.rfcMessageId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IntentRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('attribute: $attribute, ')
          ..write('wanted: $wanted, ')
          ..write('expected: $expected, ')
          ..write('heldUntil: $heldUntil, ')
          ..write('previous: $previous, ')
          ..write('synced: $synced, ')
          ..write('rfcMessageId: $rfcMessageId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    messageId,
    attribute,
    wanted,
    expected,
    heldUntil,
    previous,
    synced,
    rfcMessageId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IntentRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.attribute == this.attribute &&
          other.wanted == this.wanted &&
          other.expected == this.expected &&
          other.heldUntil == this.heldUntil &&
          other.previous == this.previous &&
          other.synced == this.synced &&
          other.rfcMessageId == this.rfcMessageId);
}

class IntentsCompanion extends UpdateCompanion<IntentRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> attribute;
  final Value<String> wanted;
  final Value<String?> expected;
  final Value<int?> heldUntil;
  final Value<String?> previous;
  final Value<String?> synced;
  final Value<String?> rfcMessageId;
  final Value<int> rowid;
  const IntentsCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.attribute = const Value.absent(),
    this.wanted = const Value.absent(),
    this.expected = const Value.absent(),
    this.heldUntil = const Value.absent(),
    this.previous = const Value.absent(),
    this.synced = const Value.absent(),
    this.rfcMessageId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IntentsCompanion.insert({
    required String accountId,
    required String messageId,
    required String attribute,
    required String wanted,
    this.expected = const Value.absent(),
    this.heldUntil = const Value.absent(),
    this.previous = const Value.absent(),
    this.synced = const Value.absent(),
    this.rfcMessageId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       attribute = Value(attribute),
       wanted = Value(wanted);
  static Insertable<IntentRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? attribute,
    Expression<String>? wanted,
    Expression<String>? expected,
    Expression<int>? heldUntil,
    Expression<String>? previous,
    Expression<String>? synced,
    Expression<String>? rfcMessageId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (attribute != null) 'attribute': attribute,
      if (wanted != null) 'wanted': wanted,
      if (expected != null) 'expected': expected,
      if (heldUntil != null) 'held_until': heldUntil,
      if (previous != null) 'previous': previous,
      if (synced != null) 'synced': synced,
      if (rfcMessageId != null) 'rfc_message_id': rfcMessageId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IntentsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? attribute,
    Value<String>? wanted,
    Value<String?>? expected,
    Value<int?>? heldUntil,
    Value<String?>? previous,
    Value<String?>? synced,
    Value<String?>? rfcMessageId,
    Value<int>? rowid,
  }) {
    return IntentsCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      attribute: attribute ?? this.attribute,
      wanted: wanted ?? this.wanted,
      expected: expected ?? this.expected,
      heldUntil: heldUntil ?? this.heldUntil,
      previous: previous ?? this.previous,
      synced: synced ?? this.synced,
      rfcMessageId: rfcMessageId ?? this.rfcMessageId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (attribute.present) {
      map['attribute'] = Variable<String>(attribute.value);
    }
    if (wanted.present) {
      map['wanted'] = Variable<String>(wanted.value);
    }
    if (expected.present) {
      map['expected'] = Variable<String>(expected.value);
    }
    if (heldUntil.present) {
      map['held_until'] = Variable<int>(heldUntil.value);
    }
    if (previous.present) {
      map['previous'] = Variable<String>(previous.value);
    }
    if (synced.present) {
      map['synced'] = Variable<String>(synced.value);
    }
    if (rfcMessageId.present) {
      map['rfc_message_id'] = Variable<String>(rfcMessageId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IntentsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('attribute: $attribute, ')
          ..write('wanted: $wanted, ')
          ..write('expected: $expected, ')
          ..write('heldUntil: $heldUntil, ')
          ..write('previous: $previous, ')
          ..write('synced: $synced, ')
          ..write('rfcMessageId: $rfcMessageId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConflictsTable extends Conflicts
    with TableInfo<$ConflictsTable, ConflictRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConflictsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attributeMeta = const VerificationMeta(
    'attribute',
  );
  @override
  late final GeneratedColumn<String> attribute = GeneratedColumn<String>(
    'attribute',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localMeta = const VerificationMeta('local');
  @override
  late final GeneratedColumn<String> local = GeneratedColumn<String>(
    'local',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    messageId,
    attribute,
    local,
    provider,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conflicts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConflictRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('attribute')) {
      context.handle(
        _attributeMeta,
        attribute.isAcceptableOrUnknown(data['attribute']!, _attributeMeta),
      );
    } else if (isInserting) {
      context.missing(_attributeMeta);
    }
    if (data.containsKey('local')) {
      context.handle(
        _localMeta,
        local.isAcceptableOrUnknown(data['local']!, _localMeta),
      );
    } else if (isInserting) {
      context.missing(_localMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId, attribute};
  @override
  ConflictRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConflictRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      attribute: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attribute'],
      )!,
      local: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
    );
  }

  @override
  $ConflictsTable createAlias(String alias) {
    return $ConflictsTable(attachedDatabase, alias);
  }
}

class ConflictRow extends DataClass implements Insertable<ConflictRow> {
  final String accountId;

  /// Provider-side id of the message.
  final String messageId;
  final String attribute;
  final String local;
  final String provider;
  const ConflictRow({
    required this.accountId,
    required this.messageId,
    required this.attribute,
    required this.local,
    required this.provider,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['attribute'] = Variable<String>(attribute);
    map['local'] = Variable<String>(local);
    map['provider'] = Variable<String>(provider);
    return map;
  }

  ConflictsCompanion toCompanion(bool nullToAbsent) {
    return ConflictsCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      attribute: Value(attribute),
      local: Value(local),
      provider: Value(provider),
    );
  }

  factory ConflictRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConflictRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      attribute: serializer.fromJson<String>(json['attribute']),
      local: serializer.fromJson<String>(json['local']),
      provider: serializer.fromJson<String>(json['provider']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'attribute': serializer.toJson<String>(attribute),
      'local': serializer.toJson<String>(local),
      'provider': serializer.toJson<String>(provider),
    };
  }

  ConflictRow copyWith({
    String? accountId,
    String? messageId,
    String? attribute,
    String? local,
    String? provider,
  }) => ConflictRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    attribute: attribute ?? this.attribute,
    local: local ?? this.local,
    provider: provider ?? this.provider,
  );
  ConflictRow copyWithCompanion(ConflictsCompanion data) {
    return ConflictRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      attribute: data.attribute.present ? data.attribute.value : this.attribute,
      local: data.local.present ? data.local.value : this.local,
      provider: data.provider.present ? data.provider.value : this.provider,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConflictRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('attribute: $attribute, ')
          ..write('local: $local, ')
          ..write('provider: $provider')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountId, messageId, attribute, local, provider);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConflictRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.attribute == this.attribute &&
          other.local == this.local &&
          other.provider == this.provider);
}

class ConflictsCompanion extends UpdateCompanion<ConflictRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> attribute;
  final Value<String> local;
  final Value<String> provider;
  final Value<int> rowid;
  const ConflictsCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.attribute = const Value.absent(),
    this.local = const Value.absent(),
    this.provider = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConflictsCompanion.insert({
    required String accountId,
    required String messageId,
    required String attribute,
    required String local,
    required String provider,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       attribute = Value(attribute),
       local = Value(local),
       provider = Value(provider);
  static Insertable<ConflictRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? attribute,
    Expression<String>? local,
    Expression<String>? provider,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (attribute != null) 'attribute': attribute,
      if (local != null) 'local': local,
      if (provider != null) 'provider': provider,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConflictsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? attribute,
    Value<String>? local,
    Value<String>? provider,
    Value<int>? rowid,
  }) {
    return ConflictsCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      attribute: attribute ?? this.attribute,
      local: local ?? this.local,
      provider: provider ?? this.provider,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (attribute.present) {
      map['attribute'] = Variable<String>(attribute.value);
    }
    if (local.present) {
      map['local'] = Variable<String>(local.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConflictsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('attribute: $attribute, ')
          ..write('local: $local, ')
          ..write('provider: $provider, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrustedSendersTable extends TrustedSenders
    with TableInfo<$TrustedSendersTable, TrustedSenderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrustedSendersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [address];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trusted_senders';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrustedSenderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {address};
  @override
  TrustedSenderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrustedSenderRow(
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
    );
  }

  @override
  $TrustedSendersTable createAlias(String alias) {
    return $TrustedSendersTable(attachedDatabase, alias);
  }
}

class TrustedSenderRow extends DataClass
    implements Insertable<TrustedSenderRow> {
  final String address;
  const TrustedSenderRow({required this.address});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['address'] = Variable<String>(address);
    return map;
  }

  TrustedSendersCompanion toCompanion(bool nullToAbsent) {
    return TrustedSendersCompanion(address: Value(address));
  }

  factory TrustedSenderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrustedSenderRow(
      address: serializer.fromJson<String>(json['address']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'address': serializer.toJson<String>(address)};
  }

  TrustedSenderRow copyWith({String? address}) =>
      TrustedSenderRow(address: address ?? this.address);
  TrustedSenderRow copyWithCompanion(TrustedSendersCompanion data) {
    return TrustedSenderRow(
      address: data.address.present ? data.address.value : this.address,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrustedSenderRow(')
          ..write('address: $address')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => address.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrustedSenderRow && other.address == this.address);
}

class TrustedSendersCompanion extends UpdateCompanion<TrustedSenderRow> {
  final Value<String> address;
  final Value<int> rowid;
  const TrustedSendersCompanion({
    this.address = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrustedSendersCompanion.insert({
    required String address,
    this.rowid = const Value.absent(),
  }) : address = Value(address);
  static Insertable<TrustedSenderRow> custom({
    Expression<String>? address,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (address != null) 'address': address,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrustedSendersCompanion copyWith({
    Value<String>? address,
    Value<int>? rowid,
  }) {
    return TrustedSendersCompanion(
      address: address ?? this.address,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrustedSendersCompanion(')
          ..write('address: $address, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceSettingsTable extends DeviceSettings
    with TableInfo<$DeviceSettingsTable, DeviceSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  DeviceSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $DeviceSettingsTable createAlias(String alias) {
    return $DeviceSettingsTable(attachedDatabase, alias);
  }
}

class DeviceSettingRow extends DataClass
    implements Insertable<DeviceSettingRow> {
  final String key;
  final String value;
  const DeviceSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  DeviceSettingsCompanion toCompanion(bool nullToAbsent) {
    return DeviceSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory DeviceSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  DeviceSettingRow copyWith({String? key, String? value}) =>
      DeviceSettingRow(key: key ?? this.key, value: value ?? this.value);
  DeviceSettingRow copyWithCompanion(DeviceSettingsCompanion data) {
    return DeviceSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class DeviceSettingsCompanion extends UpdateCompanion<DeviceSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const DeviceSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<DeviceSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return DeviceSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DraftsTable extends Drafts with TableInfo<$DraftsTable, DraftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DraftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recipientsMeta = const VerificationMeta(
    'recipients',
  );
  @override
  late final GeneratedColumn<String> recipients = GeneratedColumn<String>(
    'recipients',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ccMeta = const VerificationMeta('cc');
  @override
  late final GeneratedColumn<String> cc = GeneratedColumn<String>(
    'cc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bccMeta = const VerificationMeta('bcc');
  @override
  late final GeneratedColumn<String> bcc = GeneratedColumn<String>(
    'bcc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inReplyToMeta = const VerificationMeta(
    'inReplyTo',
  );
  @override
  late final GeneratedColumn<String> inReplyTo = GeneratedColumn<String>(
    'in_reply_to',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referencesMeta = const VerificationMeta(
    'references',
  );
  @override
  late final GeneratedColumn<String> references = GeneratedColumn<String>(
    'references',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<
    List<ForwardedAttachment>?,
    String
  >
  attachments =
      GeneratedColumn<String>(
        'attachments',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<ForwardedAttachment>?>(
        $DraftsTable.$converterattachmentsn,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pendingMeta = const VerificationMeta(
    'pending',
  );
  @override
  late final GeneratedColumn<bool> pending = GeneratedColumn<bool>(
    'pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pending" IN (0, 1))',
    ),
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("synced" IN (0, 1))',
    ),
  );
  static const VerificationMeta _remoteKnownMeta = const VerificationMeta(
    'remoteKnown',
  );
  @override
  late final GeneratedColumn<bool> remoteKnown = GeneratedColumn<bool>(
    'remote_known',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("remote_known" IN (0, 1))',
    ),
  );
  static const VerificationMeta _expectedMeta = const VerificationMeta(
    'expected',
  );
  @override
  late final GeneratedColumn<String> expected = GeneratedColumn<String>(
    'expected',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DraftContent?, String> conflict =
      GeneratedColumn<String>(
        'conflict',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<DraftContent?>($DraftsTable.$converterconflictn);
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    messageId,
    recipients,
    cc,
    bcc,
    subject,
    body,
    inReplyTo,
    references,
    conversationId,
    attachments,
    updatedAt,
    pending,
    synced,
    remoteKnown,
    expected,
    conflict,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drafts';
  @override
  VerificationContext validateIntegrity(
    Insertable<DraftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('recipients')) {
      context.handle(
        _recipientsMeta,
        recipients.isAcceptableOrUnknown(data['recipients']!, _recipientsMeta),
      );
    } else if (isInserting) {
      context.missing(_recipientsMeta);
    }
    if (data.containsKey('cc')) {
      context.handle(_ccMeta, cc.isAcceptableOrUnknown(data['cc']!, _ccMeta));
    } else if (isInserting) {
      context.missing(_ccMeta);
    }
    if (data.containsKey('bcc')) {
      context.handle(
        _bccMeta,
        bcc.isAcceptableOrUnknown(data['bcc']!, _bccMeta),
      );
    } else if (isInserting) {
      context.missing(_bccMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('in_reply_to')) {
      context.handle(
        _inReplyToMeta,
        inReplyTo.isAcceptableOrUnknown(data['in_reply_to']!, _inReplyToMeta),
      );
    }
    if (data.containsKey('references')) {
      context.handle(
        _referencesMeta,
        references.isAcceptableOrUnknown(data['references']!, _referencesMeta),
      );
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('pending')) {
      context.handle(
        _pendingMeta,
        pending.isAcceptableOrUnknown(data['pending']!, _pendingMeta),
      );
    } else if (isInserting) {
      context.missing(_pendingMeta);
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedMeta);
    }
    if (data.containsKey('remote_known')) {
      context.handle(
        _remoteKnownMeta,
        remoteKnown.isAcceptableOrUnknown(
          data['remote_known']!,
          _remoteKnownMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_remoteKnownMeta);
    }
    if (data.containsKey('expected')) {
      context.handle(
        _expectedMeta,
        expected.isAcceptableOrUnknown(data['expected']!, _expectedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId};
  @override
  DraftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DraftRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      recipients: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipients'],
      )!,
      cc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cc'],
      )!,
      bcc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bcc'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      inReplyTo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}in_reply_to'],
      ),
      references: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}references'],
      ),
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      ),
      attachments: $DraftsTable.$converterattachmentsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}attachments'],
        ),
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      pending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pending'],
      )!,
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}synced'],
      )!,
      remoteKnown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}remote_known'],
      )!,
      expected: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expected'],
      ),
      conflict: $DraftsTable.$converterconflictn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}conflict'],
        ),
      ),
    );
  }

  @override
  $DraftsTable createAlias(String alias) {
    return $DraftsTable(attachedDatabase, alias);
  }

  static TypeConverter<List<ForwardedAttachment>, String>
  $converterattachments = const ForwardedAttachmentsConverter();
  static TypeConverter<List<ForwardedAttachment>?, String?>
  $converterattachmentsn = NullAwareTypeConverter.wrap($converterattachments);
  static TypeConverter<DraftContent, String> $converterconflict =
      const DraftContentConverter();
  static TypeConverter<DraftContent?, String?> $converterconflictn =
      NullAwareTypeConverter.wrap($converterconflict);
}

class DraftRow extends DataClass implements Insertable<DraftRow> {
  final String accountId;

  /// RFC 5322 Message-ID header, the stable identity on every client.
  final String messageId;

  /// One address per line, as `messages.recipients`.
  final String recipients;
  final String cc;
  final String bcc;
  final String subject;

  /// HTML.
  final String body;

  /// A reply (#37, v12: #36 takes v11 with its outbox): In-Reply-To, the References one per line, the Provider's Conversazione id;
  /// a forward: the attachments taken over, as JSON. Null for a plain new message.
  final String? inReplyTo;
  final String? references;
  final String? conversationId;
  final List<ForwardedAttachment>? attachments;

  /// Milliseconds since epoch, UTC.
  final int updatedAt;
  final bool pending;
  final bool synced;
  final bool remoteKnown;

  /// The expected value (#149, v19): the impronta (`DraftContent.fingerprint`) of the version the Provider had at the
  /// last upload or sync; null before the first one, and the replay then writes regardless.
  final String? expected;

  /// The Provider's version while the Bozza is in Conflitto (#149): it is not replayed until the user chooses.
  final DraftContent? conflict;
  const DraftRow({
    required this.accountId,
    required this.messageId,
    required this.recipients,
    required this.cc,
    required this.bcc,
    required this.subject,
    required this.body,
    this.inReplyTo,
    this.references,
    this.conversationId,
    this.attachments,
    required this.updatedAt,
    required this.pending,
    required this.synced,
    required this.remoteKnown,
    this.expected,
    this.conflict,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['recipients'] = Variable<String>(recipients);
    map['cc'] = Variable<String>(cc);
    map['bcc'] = Variable<String>(bcc);
    map['subject'] = Variable<String>(subject);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || inReplyTo != null) {
      map['in_reply_to'] = Variable<String>(inReplyTo);
    }
    if (!nullToAbsent || references != null) {
      map['references'] = Variable<String>(references);
    }
    if (!nullToAbsent || conversationId != null) {
      map['conversation_id'] = Variable<String>(conversationId);
    }
    if (!nullToAbsent || attachments != null) {
      map['attachments'] = Variable<String>(
        $DraftsTable.$converterattachmentsn.toSql(attachments),
      );
    }
    map['updated_at'] = Variable<int>(updatedAt);
    map['pending'] = Variable<bool>(pending);
    map['synced'] = Variable<bool>(synced);
    map['remote_known'] = Variable<bool>(remoteKnown);
    if (!nullToAbsent || expected != null) {
      map['expected'] = Variable<String>(expected);
    }
    if (!nullToAbsent || conflict != null) {
      map['conflict'] = Variable<String>(
        $DraftsTable.$converterconflictn.toSql(conflict),
      );
    }
    return map;
  }

  DraftsCompanion toCompanion(bool nullToAbsent) {
    return DraftsCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      recipients: Value(recipients),
      cc: Value(cc),
      bcc: Value(bcc),
      subject: Value(subject),
      body: Value(body),
      inReplyTo: inReplyTo == null && nullToAbsent
          ? const Value.absent()
          : Value(inReplyTo),
      references: references == null && nullToAbsent
          ? const Value.absent()
          : Value(references),
      conversationId: conversationId == null && nullToAbsent
          ? const Value.absent()
          : Value(conversationId),
      attachments: attachments == null && nullToAbsent
          ? const Value.absent()
          : Value(attachments),
      updatedAt: Value(updatedAt),
      pending: Value(pending),
      synced: Value(synced),
      remoteKnown: Value(remoteKnown),
      expected: expected == null && nullToAbsent
          ? const Value.absent()
          : Value(expected),
      conflict: conflict == null && nullToAbsent
          ? const Value.absent()
          : Value(conflict),
    );
  }

  factory DraftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DraftRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      recipients: serializer.fromJson<String>(json['recipients']),
      cc: serializer.fromJson<String>(json['cc']),
      bcc: serializer.fromJson<String>(json['bcc']),
      subject: serializer.fromJson<String>(json['subject']),
      body: serializer.fromJson<String>(json['body']),
      inReplyTo: serializer.fromJson<String?>(json['inReplyTo']),
      references: serializer.fromJson<String?>(json['references']),
      conversationId: serializer.fromJson<String?>(json['conversationId']),
      attachments: serializer.fromJson<List<ForwardedAttachment>?>(
        json['attachments'],
      ),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      pending: serializer.fromJson<bool>(json['pending']),
      synced: serializer.fromJson<bool>(json['synced']),
      remoteKnown: serializer.fromJson<bool>(json['remoteKnown']),
      expected: serializer.fromJson<String?>(json['expected']),
      conflict: serializer.fromJson<DraftContent?>(json['conflict']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'recipients': serializer.toJson<String>(recipients),
      'cc': serializer.toJson<String>(cc),
      'bcc': serializer.toJson<String>(bcc),
      'subject': serializer.toJson<String>(subject),
      'body': serializer.toJson<String>(body),
      'inReplyTo': serializer.toJson<String?>(inReplyTo),
      'references': serializer.toJson<String?>(references),
      'conversationId': serializer.toJson<String?>(conversationId),
      'attachments': serializer.toJson<List<ForwardedAttachment>?>(attachments),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'pending': serializer.toJson<bool>(pending),
      'synced': serializer.toJson<bool>(synced),
      'remoteKnown': serializer.toJson<bool>(remoteKnown),
      'expected': serializer.toJson<String?>(expected),
      'conflict': serializer.toJson<DraftContent?>(conflict),
    };
  }

  DraftRow copyWith({
    String? accountId,
    String? messageId,
    String? recipients,
    String? cc,
    String? bcc,
    String? subject,
    String? body,
    Value<String?> inReplyTo = const Value.absent(),
    Value<String?> references = const Value.absent(),
    Value<String?> conversationId = const Value.absent(),
    Value<List<ForwardedAttachment>?> attachments = const Value.absent(),
    int? updatedAt,
    bool? pending,
    bool? synced,
    bool? remoteKnown,
    Value<String?> expected = const Value.absent(),
    Value<DraftContent?> conflict = const Value.absent(),
  }) => DraftRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    recipients: recipients ?? this.recipients,
    cc: cc ?? this.cc,
    bcc: bcc ?? this.bcc,
    subject: subject ?? this.subject,
    body: body ?? this.body,
    inReplyTo: inReplyTo.present ? inReplyTo.value : this.inReplyTo,
    references: references.present ? references.value : this.references,
    conversationId: conversationId.present
        ? conversationId.value
        : this.conversationId,
    attachments: attachments.present ? attachments.value : this.attachments,
    updatedAt: updatedAt ?? this.updatedAt,
    pending: pending ?? this.pending,
    synced: synced ?? this.synced,
    remoteKnown: remoteKnown ?? this.remoteKnown,
    expected: expected.present ? expected.value : this.expected,
    conflict: conflict.present ? conflict.value : this.conflict,
  );
  DraftRow copyWithCompanion(DraftsCompanion data) {
    return DraftRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      recipients: data.recipients.present
          ? data.recipients.value
          : this.recipients,
      cc: data.cc.present ? data.cc.value : this.cc,
      bcc: data.bcc.present ? data.bcc.value : this.bcc,
      subject: data.subject.present ? data.subject.value : this.subject,
      body: data.body.present ? data.body.value : this.body,
      inReplyTo: data.inReplyTo.present ? data.inReplyTo.value : this.inReplyTo,
      references: data.references.present
          ? data.references.value
          : this.references,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      attachments: data.attachments.present
          ? data.attachments.value
          : this.attachments,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      pending: data.pending.present ? data.pending.value : this.pending,
      synced: data.synced.present ? data.synced.value : this.synced,
      remoteKnown: data.remoteKnown.present
          ? data.remoteKnown.value
          : this.remoteKnown,
      expected: data.expected.present ? data.expected.value : this.expected,
      conflict: data.conflict.present ? data.conflict.value : this.conflict,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DraftRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('subject: $subject, ')
          ..write('body: $body, ')
          ..write('inReplyTo: $inReplyTo, ')
          ..write('references: $references, ')
          ..write('conversationId: $conversationId, ')
          ..write('attachments: $attachments, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pending: $pending, ')
          ..write('synced: $synced, ')
          ..write('remoteKnown: $remoteKnown, ')
          ..write('expected: $expected, ')
          ..write('conflict: $conflict')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    messageId,
    recipients,
    cc,
    bcc,
    subject,
    body,
    inReplyTo,
    references,
    conversationId,
    attachments,
    updatedAt,
    pending,
    synced,
    remoteKnown,
    expected,
    conflict,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DraftRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.recipients == this.recipients &&
          other.cc == this.cc &&
          other.bcc == this.bcc &&
          other.subject == this.subject &&
          other.body == this.body &&
          other.inReplyTo == this.inReplyTo &&
          other.references == this.references &&
          other.conversationId == this.conversationId &&
          other.attachments == this.attachments &&
          other.updatedAt == this.updatedAt &&
          other.pending == this.pending &&
          other.synced == this.synced &&
          other.remoteKnown == this.remoteKnown &&
          other.expected == this.expected &&
          other.conflict == this.conflict);
}

class DraftsCompanion extends UpdateCompanion<DraftRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> recipients;
  final Value<String> cc;
  final Value<String> bcc;
  final Value<String> subject;
  final Value<String> body;
  final Value<String?> inReplyTo;
  final Value<String?> references;
  final Value<String?> conversationId;
  final Value<List<ForwardedAttachment>?> attachments;
  final Value<int> updatedAt;
  final Value<bool> pending;
  final Value<bool> synced;
  final Value<bool> remoteKnown;
  final Value<String?> expected;
  final Value<DraftContent?> conflict;
  final Value<int> rowid;
  const DraftsCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.recipients = const Value.absent(),
    this.cc = const Value.absent(),
    this.bcc = const Value.absent(),
    this.subject = const Value.absent(),
    this.body = const Value.absent(),
    this.inReplyTo = const Value.absent(),
    this.references = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.attachments = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.pending = const Value.absent(),
    this.synced = const Value.absent(),
    this.remoteKnown = const Value.absent(),
    this.expected = const Value.absent(),
    this.conflict = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DraftsCompanion.insert({
    required String accountId,
    required String messageId,
    required String recipients,
    required String cc,
    required String bcc,
    required String subject,
    required String body,
    this.inReplyTo = const Value.absent(),
    this.references = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.attachments = const Value.absent(),
    required int updatedAt,
    required bool pending,
    required bool synced,
    required bool remoteKnown,
    this.expected = const Value.absent(),
    this.conflict = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       recipients = Value(recipients),
       cc = Value(cc),
       bcc = Value(bcc),
       subject = Value(subject),
       body = Value(body),
       updatedAt = Value(updatedAt),
       pending = Value(pending),
       synced = Value(synced),
       remoteKnown = Value(remoteKnown);
  static Insertable<DraftRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? recipients,
    Expression<String>? cc,
    Expression<String>? bcc,
    Expression<String>? subject,
    Expression<String>? body,
    Expression<String>? inReplyTo,
    Expression<String>? references,
    Expression<String>? conversationId,
    Expression<String>? attachments,
    Expression<int>? updatedAt,
    Expression<bool>? pending,
    Expression<bool>? synced,
    Expression<bool>? remoteKnown,
    Expression<String>? expected,
    Expression<String>? conflict,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (recipients != null) 'recipients': recipients,
      if (cc != null) 'cc': cc,
      if (bcc != null) 'bcc': bcc,
      if (subject != null) 'subject': subject,
      if (body != null) 'body': body,
      if (inReplyTo != null) 'in_reply_to': inReplyTo,
      if (references != null) 'references': references,
      if (conversationId != null) 'conversation_id': conversationId,
      if (attachments != null) 'attachments': attachments,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (pending != null) 'pending': pending,
      if (synced != null) 'synced': synced,
      if (remoteKnown != null) 'remote_known': remoteKnown,
      if (expected != null) 'expected': expected,
      if (conflict != null) 'conflict': conflict,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DraftsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? recipients,
    Value<String>? cc,
    Value<String>? bcc,
    Value<String>? subject,
    Value<String>? body,
    Value<String?>? inReplyTo,
    Value<String?>? references,
    Value<String?>? conversationId,
    Value<List<ForwardedAttachment>?>? attachments,
    Value<int>? updatedAt,
    Value<bool>? pending,
    Value<bool>? synced,
    Value<bool>? remoteKnown,
    Value<String?>? expected,
    Value<DraftContent?>? conflict,
    Value<int>? rowid,
  }) {
    return DraftsCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      recipients: recipients ?? this.recipients,
      cc: cc ?? this.cc,
      bcc: bcc ?? this.bcc,
      subject: subject ?? this.subject,
      body: body ?? this.body,
      inReplyTo: inReplyTo ?? this.inReplyTo,
      references: references ?? this.references,
      conversationId: conversationId ?? this.conversationId,
      attachments: attachments ?? this.attachments,
      updatedAt: updatedAt ?? this.updatedAt,
      pending: pending ?? this.pending,
      synced: synced ?? this.synced,
      remoteKnown: remoteKnown ?? this.remoteKnown,
      expected: expected ?? this.expected,
      conflict: conflict ?? this.conflict,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (recipients.present) {
      map['recipients'] = Variable<String>(recipients.value);
    }
    if (cc.present) {
      map['cc'] = Variable<String>(cc.value);
    }
    if (bcc.present) {
      map['bcc'] = Variable<String>(bcc.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (inReplyTo.present) {
      map['in_reply_to'] = Variable<String>(inReplyTo.value);
    }
    if (references.present) {
      map['references'] = Variable<String>(references.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (attachments.present) {
      map['attachments'] = Variable<String>(
        $DraftsTable.$converterattachmentsn.toSql(attachments.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (pending.present) {
      map['pending'] = Variable<bool>(pending.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (remoteKnown.present) {
      map['remote_known'] = Variable<bool>(remoteKnown.value);
    }
    if (expected.present) {
      map['expected'] = Variable<String>(expected.value);
    }
    if (conflict.present) {
      map['conflict'] = Variable<String>(
        $DraftsTable.$converterconflictn.toSql(conflict.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DraftsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('subject: $subject, ')
          ..write('body: $body, ')
          ..write('inReplyTo: $inReplyTo, ')
          ..write('references: $references, ')
          ..write('conversationId: $conversationId, ')
          ..write('attachments: $attachments, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pending: $pending, ')
          ..write('synced: $synced, ')
          ..write('remoteKnown: $remoteKnown, ')
          ..write('expected: $expected, ')
          ..write('conflict: $conflict, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawMeta = const VerificationMeta('raw');
  @override
  late final GeneratedColumn<String> raw = GeneratedColumn<String>(
    'raw',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recipientsMeta = const VerificationMeta(
    'recipients',
  );
  @override
  late final GeneratedColumn<String> recipients = GeneratedColumn<String>(
    'recipients',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ccMeta = const VerificationMeta('cc');
  @override
  late final GeneratedColumn<String> cc = GeneratedColumn<String>(
    'cc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bccMeta = const VerificationMeta('bcc');
  @override
  late final GeneratedColumn<String> bcc = GeneratedColumn<String>(
    'bcc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subjectMeta = const VerificationMeta(
    'subject',
  );
  @override
  late final GeneratedColumn<String> subject = GeneratedColumn<String>(
    'subject',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversationIdMeta = const VerificationMeta(
    'conversationId',
  );
  @override
  late final GeneratedColumn<String> conversationId = GeneratedColumn<String>(
    'conversation_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sendAfterMeta = const VerificationMeta(
    'sendAfter',
  );
  @override
  late final GeneratedColumn<int> sendAfter = GeneratedColumn<int>(
    'send_after',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _claimedUntilMeta = const VerificationMeta(
    'claimedUntil',
  );
  @override
  late final GeneratedColumn<int> claimedUntil = GeneratedColumn<int>(
    'claimed_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failedMeta = const VerificationMeta('failed');
  @override
  late final GeneratedColumn<bool> failed = GeneratedColumn<bool>(
    'failed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("failed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _attemptedMeta = const VerificationMeta(
    'attempted',
  );
  @override
  late final GeneratedColumn<bool> attempted = GeneratedColumn<bool>(
    'attempted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("attempted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _smtpSentAtMeta = const VerificationMeta(
    'smtpSentAt',
  );
  @override
  late final GeneratedColumn<int> smtpSentAt = GeneratedColumn<int>(
    'smtp_sent_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    messageId,
    raw,
    recipients,
    cc,
    bcc,
    subject,
    body,
    conversationId,
    origin,
    version,
    sendAfter,
    claimedUntil,
    failed,
    attempted,
    smtpSentAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('raw')) {
      context.handle(
        _rawMeta,
        raw.isAcceptableOrUnknown(data['raw']!, _rawMeta),
      );
    } else if (isInserting) {
      context.missing(_rawMeta);
    }
    if (data.containsKey('recipients')) {
      context.handle(
        _recipientsMeta,
        recipients.isAcceptableOrUnknown(data['recipients']!, _recipientsMeta),
      );
    } else if (isInserting) {
      context.missing(_recipientsMeta);
    }
    if (data.containsKey('cc')) {
      context.handle(_ccMeta, cc.isAcceptableOrUnknown(data['cc']!, _ccMeta));
    } else if (isInserting) {
      context.missing(_ccMeta);
    }
    if (data.containsKey('bcc')) {
      context.handle(
        _bccMeta,
        bcc.isAcceptableOrUnknown(data['bcc']!, _bccMeta),
      );
    } else if (isInserting) {
      context.missing(_bccMeta);
    }
    if (data.containsKey('subject')) {
      context.handle(
        _subjectMeta,
        subject.isAcceptableOrUnknown(data['subject']!, _subjectMeta),
      );
    } else if (isInserting) {
      context.missing(_subjectMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('conversation_id')) {
      context.handle(
        _conversationIdMeta,
        conversationId.isAcceptableOrUnknown(
          data['conversation_id']!,
          _conversationIdMeta,
        ),
      );
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('send_after')) {
      context.handle(
        _sendAfterMeta,
        sendAfter.isAcceptableOrUnknown(data['send_after']!, _sendAfterMeta),
      );
    } else if (isInserting) {
      context.missing(_sendAfterMeta);
    }
    if (data.containsKey('claimed_until')) {
      context.handle(
        _claimedUntilMeta,
        claimedUntil.isAcceptableOrUnknown(
          data['claimed_until']!,
          _claimedUntilMeta,
        ),
      );
    }
    if (data.containsKey('failed')) {
      context.handle(
        _failedMeta,
        failed.isAcceptableOrUnknown(data['failed']!, _failedMeta),
      );
    }
    if (data.containsKey('attempted')) {
      context.handle(
        _attemptedMeta,
        attempted.isAcceptableOrUnknown(data['attempted']!, _attemptedMeta),
      );
    }
    if (data.containsKey('smtp_sent_at')) {
      context.handle(
        _smtpSentAtMeta,
        smtpSentAt.isAcceptableOrUnknown(
          data['smtp_sent_at']!,
          _smtpSentAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId};
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      raw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw'],
      )!,
      recipients: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipients'],
      )!,
      cc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cc'],
      )!,
      bcc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bcc'],
      )!,
      subject: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subject'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      conversationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conversation_id'],
      ),
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      sendAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}send_after'],
      )!,
      claimedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}claimed_until'],
      ),
      failed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}failed'],
      )!,
      attempted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}attempted'],
      )!,
      smtpSentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}smtp_sent_at'],
      ),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final String accountId;

  /// RFC 5322 Message-ID header, the idempotency key on the Provider.
  final String messageId;

  /// The rendered RFC 5322 text.
  final String raw;

  /// One address per line, as `messages.recipients`.
  final String recipients;
  final String cc;
  final String bcc;
  final String subject;

  /// HTML.
  final String body;

  /// The Gmail thread of a reply or forward (#37), sent with it so it threads in Inviati too.
  final String? conversationId;

  /// The Conversazione it was written from (a forward's too, which has no [conversationId]), where its Bozza goes
  /// back to after Invia (#422); null for a new message, and for the rows queued before v25.
  final String? origin;

  /// Identifies one preparation of this row: a stale preparation (cancelled, then Invia again) cannot fill or drop the new row.
  final int version;

  /// Milliseconds since epoch, UTC: the end of the Annulla invio window.
  final int sendAfter;

  /// Milliseconds since epoch, UTC: until then one isolate (foreground or WorkManager) owns the send of this row.
  final int? claimedUntil;

  /// The Provider refused it for good (too big, Bozza gone): not retried, the UI shows it as failed.
  final bool failed;

  /// A send of this row reached the Provider's door (set when a sender claims it): its delivery may be uncertain, so a
  /// cancel reopens the Bozza under a new Message-ID.
  final bool attempted;

  /// Milliseconds since epoch, UTC: SMTP accepted the message (#175) and only the copy in Inviati is left to do, so a
  /// replay by any isolate, or after a restart, never submits it again. Null until then.
  final int? smtpSentAt;
  const OutboxRow({
    required this.accountId,
    required this.messageId,
    required this.raw,
    required this.recipients,
    required this.cc,
    required this.bcc,
    required this.subject,
    required this.body,
    this.conversationId,
    this.origin,
    required this.version,
    required this.sendAfter,
    this.claimedUntil,
    required this.failed,
    required this.attempted,
    this.smtpSentAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['raw'] = Variable<String>(raw);
    map['recipients'] = Variable<String>(recipients);
    map['cc'] = Variable<String>(cc);
    map['bcc'] = Variable<String>(bcc);
    map['subject'] = Variable<String>(subject);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || conversationId != null) {
      map['conversation_id'] = Variable<String>(conversationId);
    }
    if (!nullToAbsent || origin != null) {
      map['origin'] = Variable<String>(origin);
    }
    map['version'] = Variable<int>(version);
    map['send_after'] = Variable<int>(sendAfter);
    if (!nullToAbsent || claimedUntil != null) {
      map['claimed_until'] = Variable<int>(claimedUntil);
    }
    map['failed'] = Variable<bool>(failed);
    map['attempted'] = Variable<bool>(attempted);
    if (!nullToAbsent || smtpSentAt != null) {
      map['smtp_sent_at'] = Variable<int>(smtpSentAt);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      raw: Value(raw),
      recipients: Value(recipients),
      cc: Value(cc),
      bcc: Value(bcc),
      subject: Value(subject),
      body: Value(body),
      conversationId: conversationId == null && nullToAbsent
          ? const Value.absent()
          : Value(conversationId),
      origin: origin == null && nullToAbsent
          ? const Value.absent()
          : Value(origin),
      version: Value(version),
      sendAfter: Value(sendAfter),
      claimedUntil: claimedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(claimedUntil),
      failed: Value(failed),
      attempted: Value(attempted),
      smtpSentAt: smtpSentAt == null && nullToAbsent
          ? const Value.absent()
          : Value(smtpSentAt),
    );
  }

  factory OutboxRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      raw: serializer.fromJson<String>(json['raw']),
      recipients: serializer.fromJson<String>(json['recipients']),
      cc: serializer.fromJson<String>(json['cc']),
      bcc: serializer.fromJson<String>(json['bcc']),
      subject: serializer.fromJson<String>(json['subject']),
      body: serializer.fromJson<String>(json['body']),
      conversationId: serializer.fromJson<String?>(json['conversationId']),
      origin: serializer.fromJson<String?>(json['origin']),
      version: serializer.fromJson<int>(json['version']),
      sendAfter: serializer.fromJson<int>(json['sendAfter']),
      claimedUntil: serializer.fromJson<int?>(json['claimedUntil']),
      failed: serializer.fromJson<bool>(json['failed']),
      attempted: serializer.fromJson<bool>(json['attempted']),
      smtpSentAt: serializer.fromJson<int?>(json['smtpSentAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'raw': serializer.toJson<String>(raw),
      'recipients': serializer.toJson<String>(recipients),
      'cc': serializer.toJson<String>(cc),
      'bcc': serializer.toJson<String>(bcc),
      'subject': serializer.toJson<String>(subject),
      'body': serializer.toJson<String>(body),
      'conversationId': serializer.toJson<String?>(conversationId),
      'origin': serializer.toJson<String?>(origin),
      'version': serializer.toJson<int>(version),
      'sendAfter': serializer.toJson<int>(sendAfter),
      'claimedUntil': serializer.toJson<int?>(claimedUntil),
      'failed': serializer.toJson<bool>(failed),
      'attempted': serializer.toJson<bool>(attempted),
      'smtpSentAt': serializer.toJson<int?>(smtpSentAt),
    };
  }

  OutboxRow copyWith({
    String? accountId,
    String? messageId,
    String? raw,
    String? recipients,
    String? cc,
    String? bcc,
    String? subject,
    String? body,
    Value<String?> conversationId = const Value.absent(),
    Value<String?> origin = const Value.absent(),
    int? version,
    int? sendAfter,
    Value<int?> claimedUntil = const Value.absent(),
    bool? failed,
    bool? attempted,
    Value<int?> smtpSentAt = const Value.absent(),
  }) => OutboxRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    raw: raw ?? this.raw,
    recipients: recipients ?? this.recipients,
    cc: cc ?? this.cc,
    bcc: bcc ?? this.bcc,
    subject: subject ?? this.subject,
    body: body ?? this.body,
    conversationId: conversationId.present
        ? conversationId.value
        : this.conversationId,
    origin: origin.present ? origin.value : this.origin,
    version: version ?? this.version,
    sendAfter: sendAfter ?? this.sendAfter,
    claimedUntil: claimedUntil.present ? claimedUntil.value : this.claimedUntil,
    failed: failed ?? this.failed,
    attempted: attempted ?? this.attempted,
    smtpSentAt: smtpSentAt.present ? smtpSentAt.value : this.smtpSentAt,
  );
  OutboxRow copyWithCompanion(OutboxCompanion data) {
    return OutboxRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      raw: data.raw.present ? data.raw.value : this.raw,
      recipients: data.recipients.present
          ? data.recipients.value
          : this.recipients,
      cc: data.cc.present ? data.cc.value : this.cc,
      bcc: data.bcc.present ? data.bcc.value : this.bcc,
      subject: data.subject.present ? data.subject.value : this.subject,
      body: data.body.present ? data.body.value : this.body,
      conversationId: data.conversationId.present
          ? data.conversationId.value
          : this.conversationId,
      origin: data.origin.present ? data.origin.value : this.origin,
      version: data.version.present ? data.version.value : this.version,
      sendAfter: data.sendAfter.present ? data.sendAfter.value : this.sendAfter,
      claimedUntil: data.claimedUntil.present
          ? data.claimedUntil.value
          : this.claimedUntil,
      failed: data.failed.present ? data.failed.value : this.failed,
      attempted: data.attempted.present ? data.attempted.value : this.attempted,
      smtpSentAt: data.smtpSentAt.present
          ? data.smtpSentAt.value
          : this.smtpSentAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('raw: $raw, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('subject: $subject, ')
          ..write('body: $body, ')
          ..write('conversationId: $conversationId, ')
          ..write('origin: $origin, ')
          ..write('version: $version, ')
          ..write('sendAfter: $sendAfter, ')
          ..write('claimedUntil: $claimedUntil, ')
          ..write('failed: $failed, ')
          ..write('attempted: $attempted, ')
          ..write('smtpSentAt: $smtpSentAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    messageId,
    raw,
    recipients,
    cc,
    bcc,
    subject,
    body,
    conversationId,
    origin,
    version,
    sendAfter,
    claimedUntil,
    failed,
    attempted,
    smtpSentAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.raw == this.raw &&
          other.recipients == this.recipients &&
          other.cc == this.cc &&
          other.bcc == this.bcc &&
          other.subject == this.subject &&
          other.body == this.body &&
          other.conversationId == this.conversationId &&
          other.origin == this.origin &&
          other.version == this.version &&
          other.sendAfter == this.sendAfter &&
          other.claimedUntil == this.claimedUntil &&
          other.failed == this.failed &&
          other.attempted == this.attempted &&
          other.smtpSentAt == this.smtpSentAt);
}

class OutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> raw;
  final Value<String> recipients;
  final Value<String> cc;
  final Value<String> bcc;
  final Value<String> subject;
  final Value<String> body;
  final Value<String?> conversationId;
  final Value<String?> origin;
  final Value<int> version;
  final Value<int> sendAfter;
  final Value<int?> claimedUntil;
  final Value<bool> failed;
  final Value<bool> attempted;
  final Value<int?> smtpSentAt;
  final Value<int> rowid;
  const OutboxCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.raw = const Value.absent(),
    this.recipients = const Value.absent(),
    this.cc = const Value.absent(),
    this.bcc = const Value.absent(),
    this.subject = const Value.absent(),
    this.body = const Value.absent(),
    this.conversationId = const Value.absent(),
    this.origin = const Value.absent(),
    this.version = const Value.absent(),
    this.sendAfter = const Value.absent(),
    this.claimedUntil = const Value.absent(),
    this.failed = const Value.absent(),
    this.attempted = const Value.absent(),
    this.smtpSentAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String accountId,
    required String messageId,
    required String raw,
    required String recipients,
    required String cc,
    required String bcc,
    required String subject,
    required String body,
    this.conversationId = const Value.absent(),
    this.origin = const Value.absent(),
    required int version,
    required int sendAfter,
    this.claimedUntil = const Value.absent(),
    this.failed = const Value.absent(),
    this.attempted = const Value.absent(),
    this.smtpSentAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       raw = Value(raw),
       recipients = Value(recipients),
       cc = Value(cc),
       bcc = Value(bcc),
       subject = Value(subject),
       body = Value(body),
       version = Value(version),
       sendAfter = Value(sendAfter);
  static Insertable<OutboxRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? raw,
    Expression<String>? recipients,
    Expression<String>? cc,
    Expression<String>? bcc,
    Expression<String>? subject,
    Expression<String>? body,
    Expression<String>? conversationId,
    Expression<String>? origin,
    Expression<int>? version,
    Expression<int>? sendAfter,
    Expression<int>? claimedUntil,
    Expression<bool>? failed,
    Expression<bool>? attempted,
    Expression<int>? smtpSentAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (raw != null) 'raw': raw,
      if (recipients != null) 'recipients': recipients,
      if (cc != null) 'cc': cc,
      if (bcc != null) 'bcc': bcc,
      if (subject != null) 'subject': subject,
      if (body != null) 'body': body,
      if (conversationId != null) 'conversation_id': conversationId,
      if (origin != null) 'origin': origin,
      if (version != null) 'version': version,
      if (sendAfter != null) 'send_after': sendAfter,
      if (claimedUntil != null) 'claimed_until': claimedUntil,
      if (failed != null) 'failed': failed,
      if (attempted != null) 'attempted': attempted,
      if (smtpSentAt != null) 'smtp_sent_at': smtpSentAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? raw,
    Value<String>? recipients,
    Value<String>? cc,
    Value<String>? bcc,
    Value<String>? subject,
    Value<String>? body,
    Value<String?>? conversationId,
    Value<String?>? origin,
    Value<int>? version,
    Value<int>? sendAfter,
    Value<int?>? claimedUntil,
    Value<bool>? failed,
    Value<bool>? attempted,
    Value<int?>? smtpSentAt,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      raw: raw ?? this.raw,
      recipients: recipients ?? this.recipients,
      cc: cc ?? this.cc,
      bcc: bcc ?? this.bcc,
      subject: subject ?? this.subject,
      body: body ?? this.body,
      conversationId: conversationId ?? this.conversationId,
      origin: origin ?? this.origin,
      version: version ?? this.version,
      sendAfter: sendAfter ?? this.sendAfter,
      claimedUntil: claimedUntil ?? this.claimedUntil,
      failed: failed ?? this.failed,
      attempted: attempted ?? this.attempted,
      smtpSentAt: smtpSentAt ?? this.smtpSentAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (raw.present) {
      map['raw'] = Variable<String>(raw.value);
    }
    if (recipients.present) {
      map['recipients'] = Variable<String>(recipients.value);
    }
    if (cc.present) {
      map['cc'] = Variable<String>(cc.value);
    }
    if (bcc.present) {
      map['bcc'] = Variable<String>(bcc.value);
    }
    if (subject.present) {
      map['subject'] = Variable<String>(subject.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (conversationId.present) {
      map['conversation_id'] = Variable<String>(conversationId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (sendAfter.present) {
      map['send_after'] = Variable<int>(sendAfter.value);
    }
    if (claimedUntil.present) {
      map['claimed_until'] = Variable<int>(claimedUntil.value);
    }
    if (failed.present) {
      map['failed'] = Variable<bool>(failed.value);
    }
    if (attempted.present) {
      map['attempted'] = Variable<bool>(attempted.value);
    }
    if (smtpSentAt.present) {
      map['smtp_sent_at'] = Variable<int>(smtpSentAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('raw: $raw, ')
          ..write('recipients: $recipients, ')
          ..write('cc: $cc, ')
          ..write('bcc: $bcc, ')
          ..write('subject: $subject, ')
          ..write('body: $body, ')
          ..write('conversationId: $conversationId, ')
          ..write('origin: $origin, ')
          ..write('version: $version, ')
          ..write('sendAfter: $sendAfter, ')
          ..write('claimedUntil: $claimedUntil, ')
          ..write('failed: $failed, ')
          ..write('attempted: $attempted, ')
          ..write('smtpSentAt: $smtpSentAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PostinoSettingsTable extends PostinoSettings
    with TableInfo<$PostinoSettingsTable, PostinoSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PostinoSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dirtyMeta = const VerificationMeta('dirty');
  @override
  late final GeneratedColumn<bool> dirty = GeneratedColumn<bool>(
    'dirty',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dirty" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    key,
    value,
    updatedAt,
    deviceId,
    deleted,
    dirty,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'postino_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<PostinoSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('dirty')) {
      context.handle(
        _dirtyMeta,
        dirty.isAcceptableOrUnknown(data['dirty']!, _dirtyMeta),
      );
    } else if (isInserting) {
      context.missing(_dirtyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  PostinoSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PostinoSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      dirty: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dirty'],
      )!,
    );
  }

  @override
  $PostinoSettingsTable createAlias(String alias) {
    return $PostinoSettingsTable(attachedDatabase, alias);
  }
}

class PostinoSettingRow extends DataClass
    implements Insertable<PostinoSettingRow> {
  final String key;

  /// Null for a tombstone.
  final String? value;

  /// When the voce was written, in milliseconds UTC since the epoch.
  final int updatedAt;

  /// The device that wrote it: it decides a tie on [updatedAt].
  final String deviceId;
  final bool deleted;

  /// Written here and not yet in the synced file.
  final bool dirty;
  const PostinoSettingRow({
    required this.key,
    this.value,
    required this.updatedAt,
    required this.deviceId,
    required this.deleted,
    required this.dirty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    map['device_id'] = Variable<String>(deviceId);
    map['deleted'] = Variable<bool>(deleted);
    map['dirty'] = Variable<bool>(dirty);
    return map;
  }

  PostinoSettingsCompanion toCompanion(bool nullToAbsent) {
    return PostinoSettingsCompanion(
      key: Value(key),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      updatedAt: Value(updatedAt),
      deviceId: Value(deviceId),
      deleted: Value(deleted),
      dirty: Value(dirty),
    );
  }

  factory PostinoSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PostinoSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String?>(json['value']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      dirty: serializer.fromJson<bool>(json['dirty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String?>(value),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'deleted': serializer.toJson<bool>(deleted),
      'dirty': serializer.toJson<bool>(dirty),
    };
  }

  PostinoSettingRow copyWith({
    String? key,
    Value<String?> value = const Value.absent(),
    int? updatedAt,
    String? deviceId,
    bool? deleted,
    bool? dirty,
  }) => PostinoSettingRow(
    key: key ?? this.key,
    value: value.present ? value.value : this.value,
    updatedAt: updatedAt ?? this.updatedAt,
    deviceId: deviceId ?? this.deviceId,
    deleted: deleted ?? this.deleted,
    dirty: dirty ?? this.dirty,
  );
  PostinoSettingRow copyWithCompanion(PostinoSettingsCompanion data) {
    return PostinoSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      dirty: data.dirty.present ? data.dirty.value : this.dirty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PostinoSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(key, value, updatedAt, deviceId, deleted, dirty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PostinoSettingRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt &&
          other.deviceId == this.deviceId &&
          other.deleted == this.deleted &&
          other.dirty == this.dirty);
}

class PostinoSettingsCompanion extends UpdateCompanion<PostinoSettingRow> {
  final Value<String> key;
  final Value<String?> value;
  final Value<int> updatedAt;
  final Value<String> deviceId;
  final Value<bool> deleted;
  final Value<bool> dirty;
  final Value<int> rowid;
  const PostinoSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.deleted = const Value.absent(),
    this.dirty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PostinoSettingsCompanion.insert({
    required String key,
    this.value = const Value.absent(),
    required int updatedAt,
    required String deviceId,
    this.deleted = const Value.absent(),
    required bool dirty,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       dirty = Value(dirty);
  static Insertable<PostinoSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<String>? deviceId,
    Expression<bool>? deleted,
    Expression<bool>? dirty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (deleted != null) 'deleted': deleted,
      if (dirty != null) 'dirty': dirty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PostinoSettingsCompanion copyWith({
    Value<String>? key,
    Value<String?>? value,
    Value<int>? updatedAt,
    Value<String>? deviceId,
    Value<bool>? deleted,
    Value<bool>? dirty,
    Value<int>? rowid,
  }) {
    return PostinoSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      deviceId: deviceId ?? this.deviceId,
      deleted: deleted ?? this.deleted,
      dirty: dirty ?? this.dirty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (dirty.present) {
      map['dirty'] = Variable<bool>(dirty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PostinoSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('deleted: $deleted, ')
          ..write('dirty: $dirty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MessageEmbeddingsTable extends MessageEmbeddings
    with TableInfo<$MessageEmbeddingsTable, MessageEmbeddingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessageEmbeddingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vectorMeta = const VerificationMeta('vector');
  @override
  late final GeneratedColumn<Uint8List> vector = GeneratedColumn<Uint8List>(
    'vector',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, messageId, modelId, vector];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'message_embeddings';
  @override
  VerificationContext validateIntegrity(
    Insertable<MessageEmbeddingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('vector')) {
      context.handle(
        _vectorMeta,
        vector.isAcceptableOrUnknown(data['vector']!, _vectorMeta),
      );
    } else if (isInserting) {
      context.missing(_vectorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, messageId};
  @override
  MessageEmbeddingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MessageEmbeddingRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      vector: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}vector'],
      )!,
    );
  }

  @override
  $MessageEmbeddingsTable createAlias(String alias) {
    return $MessageEmbeddingsTable(attachedDatabase, alias);
  }
}

class MessageEmbeddingRow extends DataClass
    implements Insertable<MessageEmbeddingRow> {
  final String accountId;
  final String messageId;

  /// The model that made [vector]: a row of another model is not comparable and is ignored.
  final String modelId;

  /// Float32 little-endian.
  final Uint8List vector;
  const MessageEmbeddingRow({
    required this.accountId,
    required this.messageId,
    required this.modelId,
    required this.vector,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['message_id'] = Variable<String>(messageId);
    map['model_id'] = Variable<String>(modelId);
    map['vector'] = Variable<Uint8List>(vector);
    return map;
  }

  MessageEmbeddingsCompanion toCompanion(bool nullToAbsent) {
    return MessageEmbeddingsCompanion(
      accountId: Value(accountId),
      messageId: Value(messageId),
      modelId: Value(modelId),
      vector: Value(vector),
    );
  }

  factory MessageEmbeddingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MessageEmbeddingRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      messageId: serializer.fromJson<String>(json['messageId']),
      modelId: serializer.fromJson<String>(json['modelId']),
      vector: serializer.fromJson<Uint8List>(json['vector']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'messageId': serializer.toJson<String>(messageId),
      'modelId': serializer.toJson<String>(modelId),
      'vector': serializer.toJson<Uint8List>(vector),
    };
  }

  MessageEmbeddingRow copyWith({
    String? accountId,
    String? messageId,
    String? modelId,
    Uint8List? vector,
  }) => MessageEmbeddingRow(
    accountId: accountId ?? this.accountId,
    messageId: messageId ?? this.messageId,
    modelId: modelId ?? this.modelId,
    vector: vector ?? this.vector,
  );
  MessageEmbeddingRow copyWithCompanion(MessageEmbeddingsCompanion data) {
    return MessageEmbeddingRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      vector: data.vector.present ? data.vector.value : this.vector,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MessageEmbeddingRow(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('modelId: $modelId, ')
          ..write('vector: $vector')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    messageId,
    modelId,
    $driftBlobEquality.hash(vector),
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MessageEmbeddingRow &&
          other.accountId == this.accountId &&
          other.messageId == this.messageId &&
          other.modelId == this.modelId &&
          $driftBlobEquality.equals(other.vector, this.vector));
}

class MessageEmbeddingsCompanion extends UpdateCompanion<MessageEmbeddingRow> {
  final Value<String> accountId;
  final Value<String> messageId;
  final Value<String> modelId;
  final Value<Uint8List> vector;
  final Value<int> rowid;
  const MessageEmbeddingsCompanion({
    this.accountId = const Value.absent(),
    this.messageId = const Value.absent(),
    this.modelId = const Value.absent(),
    this.vector = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessageEmbeddingsCompanion.insert({
    required String accountId,
    required String messageId,
    required String modelId,
    required Uint8List vector,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       messageId = Value(messageId),
       modelId = Value(modelId),
       vector = Value(vector);
  static Insertable<MessageEmbeddingRow> custom({
    Expression<String>? accountId,
    Expression<String>? messageId,
    Expression<String>? modelId,
    Expression<Uint8List>? vector,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (messageId != null) 'message_id': messageId,
      if (modelId != null) 'model_id': modelId,
      if (vector != null) 'vector': vector,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessageEmbeddingsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? messageId,
    Value<String>? modelId,
    Value<Uint8List>? vector,
    Value<int>? rowid,
  }) {
    return MessageEmbeddingsCompanion(
      accountId: accountId ?? this.accountId,
      messageId: messageId ?? this.messageId,
      modelId: modelId ?? this.modelId,
      vector: vector ?? this.vector,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (vector.present) {
      map['vector'] = Variable<Uint8List>(vector.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessageEmbeddingsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('messageId: $messageId, ')
          ..write('modelId: $modelId, ')
          ..write('vector: $vector, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PostinoDatabase extends GeneratedDatabase {
  _$PostinoDatabase(QueryExecutor e) : super(e);
  $PostinoDatabaseManager get managers => $PostinoDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $LabelsTable labels = $LabelsTable(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $MessageLabelsTable messageLabels = $MessageLabelsTable(this);
  late final $BodiesTable bodies = $BodiesTable(this);
  late final $SyncCursorsTable syncCursors = $SyncCursorsTable(this);
  late final $IntentsTable intents = $IntentsTable(this);
  late final $ConflictsTable conflicts = $ConflictsTable(this);
  late final $TrustedSendersTable trustedSenders = $TrustedSendersTable(this);
  late final $DeviceSettingsTable deviceSettings = $DeviceSettingsTable(this);
  late final $DraftsTable drafts = $DraftsTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $PostinoSettingsTable postinoSettings = $PostinoSettingsTable(
    this,
  );
  late final $MessageEmbeddingsTable messageEmbeddings =
      $MessageEmbeddingsTable(this);
  late final Index messagesConversation = Index(
    'messages_conversation',
    'CREATE INDEX messages_conversation ON messages (account_id, conversation_id)',
  );
  late final AccountsDao accountsDao = AccountsDao(this as PostinoDatabase);
  late final MessagesDao messagesDao = MessagesDao(this as PostinoDatabase);
  late final LabelsDao labelsDao = LabelsDao(this as PostinoDatabase);
  late final BodiesDao bodiesDao = BodiesDao(this as PostinoDatabase);
  late final IntentsDao intentsDao = IntentsDao(this as PostinoDatabase);
  late final AttributesDao attributesDao = AttributesDao(
    this as PostinoDatabase,
  );
  late final ConflictsDao conflictsDao = ConflictsDao(this as PostinoDatabase);
  late final TrustedSendersDao trustedSendersDao = TrustedSendersDao(
    this as PostinoDatabase,
  );
  late final DeviceSettingsDao deviceSettingsDao = DeviceSettingsDao(
    this as PostinoDatabase,
  );
  late final DraftsDao draftsDao = DraftsDao(this as PostinoDatabase);
  late final OutboxDao outboxDao = OutboxDao(this as PostinoDatabase);
  late final PostinoSettingsDao postinoSettingsDao = PostinoSettingsDao(
    this as PostinoDatabase,
  );
  late final MessageEmbeddingsDao messageEmbeddingsDao = MessageEmbeddingsDao(
    this as PostinoDatabase,
  );
  late final SearchDao searchDao = SearchDao(this as PostinoDatabase);
  late final ContactsDao contactsDao = ContactsDao(this as PostinoDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    labels,
    messages,
    messageLabels,
    bodies,
    syncCursors,
    intents,
    conflicts,
    trustedSenders,
    deviceSettings,
    drafts,
    outbox,
    postinoSettings,
    messageEmbeddings,
    messagesConversation,
  ];
}

typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String address,
  required ProviderKind provider,
  required int color,
  required int position,
  required AccountStatus status,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> address,
  Value<ProviderKind> provider,
  Value<int> color,
  Value<int> position,
  Value<AccountStatus> status,
  Value<int> rowid,
});

class $$AccountsTableFilterComposer
    extends Composer<_$PostinoDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ProviderKind, ProviderKind, String>
  get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountStatus, AccountStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$AccountsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ProviderKind, String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (
            AccountRow,
            BaseReferences<_$PostinoDatabase, $AccountsTable, AccountRow>,
          ),
          AccountRow,
          PrefetchHooks Function()
        > {
  $$AccountsTableTableManager(_$PostinoDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<ProviderKind> provider = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<AccountStatus> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                address: address,
                provider: provider,
                color: color,
                position: position,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String address,
                required ProviderKind provider,
                required int color,
                required int position,
                required AccountStatus status,
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                address: address,
                provider: provider,
                color: color,
                position: position,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  BaseReferences<_$PostinoDatabase, $AccountsTable, AccountRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (
        AccountRow,
        BaseReferences<_$PostinoDatabase, $AccountsTable, AccountRow>,
      ),
      AccountRow,
      PrefetchHooks Function()
    >;
typedef $$LabelsTableCreateCompanionBuilder = LabelsCompanion Function({
  required String accountId,
  required String id,
  required String name,
  required LabelKind kind,
  Value<int> rowid,
});
typedef $$LabelsTableUpdateCompanionBuilder = LabelsCompanion Function({
  Value<String> accountId,
  Value<String> id,
  Value<String> name,
  Value<LabelKind> kind,
  Value<int> rowid,
});

class $$LabelsTableFilterComposer
    extends Composer<_$PostinoDatabase, $LabelsTable> {
  $$LabelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LabelKind, LabelKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$LabelsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $LabelsTable> {
  $$LabelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LabelsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $LabelsTable> {
  $$LabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LabelKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);
}

class $$LabelsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $LabelsTable,
          LabelRow,
          $$LabelsTableFilterComposer,
          $$LabelsTableOrderingComposer,
          $$LabelsTableAnnotationComposer,
          $$LabelsTableCreateCompanionBuilder,
          $$LabelsTableUpdateCompanionBuilder,
          (LabelRow, BaseReferences<_$PostinoDatabase, $LabelsTable, LabelRow>),
          LabelRow,
          PrefetchHooks Function()
        > {
  $$LabelsTableTableManager(_$PostinoDatabase db, $LabelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<LabelKind> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LabelsCompanion(
                accountId: accountId,
                id: id,
                name: name,
                kind: kind,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String id,
                required String name,
                required LabelKind kind,
                Value<int> rowid = const Value.absent(),
              }) => LabelsCompanion.insert(
                accountId: accountId,
                id: id,
                name: name,
                kind: kind,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LabelsTable, LabelRow>(table),
                  BaseReferences<_$PostinoDatabase, $LabelsTable, LabelRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $LabelsTable,
      LabelRow,
      $$LabelsTableFilterComposer,
      $$LabelsTableOrderingComposer,
      $$LabelsTableAnnotationComposer,
      $$LabelsTableCreateCompanionBuilder,
      $$LabelsTableUpdateCompanionBuilder,
      (LabelRow, BaseReferences<_$PostinoDatabase, $LabelsTable, LabelRow>),
      LabelRow,
      PrefetchHooks Function()
    >;
typedef $$MessagesTableCreateCompanionBuilder = MessagesCompanion Function({
  required String accountId,
  required String id,
  required String messageId,
  required String conversationId,
  required String sender,
  Value<String?> senderName,
  required String recipients,
  Value<String> cc,
  Value<String> bcc,
  Value<String?> replyTo,
  Value<String?> references,
  required String subject,
  required String snippet,
  required int date,
  required bool isRead,
  required bool isStarred,
  Value<bool?> hasAttachments,
  Value<int> rowid,
});
typedef $$MessagesTableUpdateCompanionBuilder = MessagesCompanion Function({
  Value<String> accountId,
  Value<String> id,
  Value<String> messageId,
  Value<String> conversationId,
  Value<String> sender,
  Value<String?> senderName,
  Value<String> recipients,
  Value<String> cc,
  Value<String> bcc,
  Value<String?> replyTo,
  Value<String?> references,
  Value<String> subject,
  Value<String> snippet,
  Value<int> date,
  Value<bool> isRead,
  Value<bool> isStarred,
  Value<bool?> hasAttachments,
  Value<int> rowid,
});

class $$MessagesTableFilterComposer
    extends Composer<_$PostinoDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get replyTo => $composableBuilder(
    column: $table.replyTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snippet => $composableBuilder(
    column: $table.snippet,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isStarred => $composableBuilder(
    column: $table.isStarred,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasAttachments => $composableBuilder(
    column: $table.hasAttachments,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessagesTableOrderingComposer
    extends Composer<_$PostinoDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sender => $composableBuilder(
    column: $table.sender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get replyTo => $composableBuilder(
    column: $table.replyTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snippet => $composableBuilder(
    column: $table.snippet,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isStarred => $composableBuilder(
    column: $table.isStarred,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasAttachments => $composableBuilder(
    column: $table.hasAttachments,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sender =>
      $composableBuilder(column: $table.sender, builder: (column) => column);

  GeneratedColumn<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cc =>
      $composableBuilder(column: $table.cc, builder: (column) => column);

  GeneratedColumn<String> get bcc =>
      $composableBuilder(column: $table.bcc, builder: (column) => column);

  GeneratedColumn<String> get replyTo =>
      $composableBuilder(column: $table.replyTo, builder: (column) => column);

  GeneratedColumn<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get snippet =>
      $composableBuilder(column: $table.snippet, builder: (column) => column);

  GeneratedColumn<int> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<bool> get isStarred =>
      $composableBuilder(column: $table.isStarred, builder: (column) => column);

  GeneratedColumn<bool> get hasAttachments => $composableBuilder(
    column: $table.hasAttachments,
    builder: (column) => column,
  );
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $MessagesTable,
          MessageRow,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (
            MessageRow,
            BaseReferences<_$PostinoDatabase, $MessagesTable, MessageRow>,
          ),
          MessageRow,
          PrefetchHooks Function()
        > {
  $$MessagesTableTableManager(_$PostinoDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> conversationId = const Value.absent(),
                Value<String> sender = const Value.absent(),
                Value<String?> senderName = const Value.absent(),
                Value<String> recipients = const Value.absent(),
                Value<String> cc = const Value.absent(),
                Value<String> bcc = const Value.absent(),
                Value<String?> replyTo = const Value.absent(),
                Value<String?> references = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> snippet = const Value.absent(),
                Value<int> date = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<bool> isStarred = const Value.absent(),
                Value<bool?> hasAttachments = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                accountId: accountId,
                id: id,
                messageId: messageId,
                conversationId: conversationId,
                sender: sender,
                senderName: senderName,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                replyTo: replyTo,
                references: references,
                subject: subject,
                snippet: snippet,
                date: date,
                isRead: isRead,
                isStarred: isStarred,
                hasAttachments: hasAttachments,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String id,
                required String messageId,
                required String conversationId,
                required String sender,
                Value<String?> senderName = const Value.absent(),
                required String recipients,
                Value<String> cc = const Value.absent(),
                Value<String> bcc = const Value.absent(),
                Value<String?> replyTo = const Value.absent(),
                Value<String?> references = const Value.absent(),
                required String subject,
                required String snippet,
                required int date,
                required bool isRead,
                required bool isStarred,
                Value<bool?> hasAttachments = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                accountId: accountId,
                id: id,
                messageId: messageId,
                conversationId: conversationId,
                sender: sender,
                senderName: senderName,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                replyTo: replyTo,
                references: references,
                subject: subject,
                snippet: snippet,
                date: date,
                isRead: isRead,
                isStarred: isStarred,
                hasAttachments: hasAttachments,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessagesTable, MessageRow>(table),
                  BaseReferences<_$PostinoDatabase, $MessagesTable, MessageRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $MessagesTable,
      MessageRow,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (
        MessageRow,
        BaseReferences<_$PostinoDatabase, $MessagesTable, MessageRow>,
      ),
      MessageRow,
      PrefetchHooks Function()
    >;
typedef $$MessageLabelsTableCreateCompanionBuilder =
    MessageLabelsCompanion Function({
      required String accountId,
      required String messageId,
      required String labelId,
      Value<int> rowid,
    });
typedef $$MessageLabelsTableUpdateCompanionBuilder =
    MessageLabelsCompanion Function({
      Value<String> accountId,
      Value<String> messageId,
      Value<String> labelId,
      Value<int> rowid,
    });

class $$MessageLabelsTableFilterComposer
    extends Composer<_$PostinoDatabase, $MessageLabelsTable> {
  $$MessageLabelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get labelId => $composableBuilder(
    column: $table.labelId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageLabelsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $MessageLabelsTable> {
  $$MessageLabelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get labelId => $composableBuilder(
    column: $table.labelId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageLabelsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $MessageLabelsTable> {
  $$MessageLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get labelId =>
      $composableBuilder(column: $table.labelId, builder: (column) => column);
}

class $$MessageLabelsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $MessageLabelsTable,
          MessageLabelRow,
          $$MessageLabelsTableFilterComposer,
          $$MessageLabelsTableOrderingComposer,
          $$MessageLabelsTableAnnotationComposer,
          $$MessageLabelsTableCreateCompanionBuilder,
          $$MessageLabelsTableUpdateCompanionBuilder,
          (
            MessageLabelRow,
            BaseReferences<
              _$PostinoDatabase,
              $MessageLabelsTable,
              MessageLabelRow
            >,
          ),
          MessageLabelRow,
          PrefetchHooks Function()
        > {
  $$MessageLabelsTableTableManager(
    _$PostinoDatabase db,
    $MessageLabelsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> labelId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageLabelsCompanion(
                accountId: accountId,
                messageId: messageId,
                labelId: labelId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String labelId,
                Value<int> rowid = const Value.absent(),
              }) => MessageLabelsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                labelId: labelId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageLabelsTable, MessageLabelRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $MessageLabelsTable,
                    MessageLabelRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $MessageLabelsTable,
      MessageLabelRow,
      $$MessageLabelsTableFilterComposer,
      $$MessageLabelsTableOrderingComposer,
      $$MessageLabelsTableAnnotationComposer,
      $$MessageLabelsTableCreateCompanionBuilder,
      $$MessageLabelsTableUpdateCompanionBuilder,
      (
        MessageLabelRow,
        BaseReferences<_$PostinoDatabase, $MessageLabelsTable, MessageLabelRow>,
      ),
      MessageLabelRow,
      PrefetchHooks Function()
    >;
typedef $$BodiesTableCreateCompanionBuilder = BodiesCompanion Function({
  required String accountId,
  required String messageId,
  required String body,
  Value<BodyKind> kind,
  Value<List<Attachment>?> attachments,
  Value<int> rowid,
});
typedef $$BodiesTableUpdateCompanionBuilder = BodiesCompanion Function({
  Value<String> accountId,
  Value<String> messageId,
  Value<String> body,
  Value<BodyKind> kind,
  Value<List<Attachment>?> attachments,
  Value<int> rowid,
});

class $$BodiesTableFilterComposer
    extends Composer<_$PostinoDatabase, $BodiesTable> {
  $$BodiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BodyKind, BodyKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<List<Attachment>?, List<Attachment>, String>
  get attachments => $composableBuilder(
    column: $table.attachments,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$BodiesTableOrderingComposer
    extends Composer<_$PostinoDatabase, $BodiesTable> {
  $$BodiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachments => $composableBuilder(
    column: $table.attachments,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BodiesTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $BodiesTable> {
  $$BodiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BodyKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<Attachment>?, String> get attachments =>
      $composableBuilder(
        column: $table.attachments,
        builder: (column) => column,
      );
}

class $$BodiesTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $BodiesTable,
          BodyRow,
          $$BodiesTableFilterComposer,
          $$BodiesTableOrderingComposer,
          $$BodiesTableAnnotationComposer,
          $$BodiesTableCreateCompanionBuilder,
          $$BodiesTableUpdateCompanionBuilder,
          (BodyRow, BaseReferences<_$PostinoDatabase, $BodiesTable, BodyRow>),
          BodyRow,
          PrefetchHooks Function()
        > {
  $$BodiesTableTableManager(_$PostinoDatabase db, $BodiesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BodiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BodiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BodiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<BodyKind> kind = const Value.absent(),
                Value<List<Attachment>?> attachments = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BodiesCompanion(
                accountId: accountId,
                messageId: messageId,
                body: body,
                kind: kind,
                attachments: attachments,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String body,
                Value<BodyKind> kind = const Value.absent(),
                Value<List<Attachment>?> attachments = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BodiesCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                body: body,
                kind: kind,
                attachments: attachments,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BodiesTable, BodyRow>(table),
                  BaseReferences<_$PostinoDatabase, $BodiesTable, BodyRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BodiesTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $BodiesTable,
      BodyRow,
      $$BodiesTableFilterComposer,
      $$BodiesTableOrderingComposer,
      $$BodiesTableAnnotationComposer,
      $$BodiesTableCreateCompanionBuilder,
      $$BodiesTableUpdateCompanionBuilder,
      (BodyRow, BaseReferences<_$PostinoDatabase, $BodiesTable, BodyRow>),
      BodyRow,
      PrefetchHooks Function()
    >;
typedef $$SyncCursorsTableCreateCompanionBuilder =
    SyncCursorsCompanion Function({
      required String accountId,
      required String cursor,
      Value<int> rowid,
    });
typedef $$SyncCursorsTableUpdateCompanionBuilder =
    SyncCursorsCompanion Function({
      Value<String> accountId,
      Value<String> cursor,
      Value<int> rowid,
    });

class $$SyncCursorsTableFilterComposer
    extends Composer<_$PostinoDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncCursorsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncCursorsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $SyncCursorsTable> {
  $$SyncCursorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);
}

class $$SyncCursorsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $SyncCursorsTable,
          SyncCursorRow,
          $$SyncCursorsTableFilterComposer,
          $$SyncCursorsTableOrderingComposer,
          $$SyncCursorsTableAnnotationComposer,
          $$SyncCursorsTableCreateCompanionBuilder,
          $$SyncCursorsTableUpdateCompanionBuilder,
          (
            SyncCursorRow,
            BaseReferences<_$PostinoDatabase, $SyncCursorsTable, SyncCursorRow>,
          ),
          SyncCursorRow,
          PrefetchHooks Function()
        > {
  $$SyncCursorsTableTableManager(_$PostinoDatabase db, $SyncCursorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncCursorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncCursorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncCursorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> cursor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion(
                accountId: accountId,
                cursor: cursor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String cursor,
                Value<int> rowid = const Value.absent(),
              }) => SyncCursorsCompanion.insert(
                accountId: accountId,
                cursor: cursor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncCursorsTable, SyncCursorRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $SyncCursorsTable,
                    SyncCursorRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncCursorsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $SyncCursorsTable,
      SyncCursorRow,
      $$SyncCursorsTableFilterComposer,
      $$SyncCursorsTableOrderingComposer,
      $$SyncCursorsTableAnnotationComposer,
      $$SyncCursorsTableCreateCompanionBuilder,
      $$SyncCursorsTableUpdateCompanionBuilder,
      (
        SyncCursorRow,
        BaseReferences<_$PostinoDatabase, $SyncCursorsTable, SyncCursorRow>,
      ),
      SyncCursorRow,
      PrefetchHooks Function()
    >;
typedef $$IntentsTableCreateCompanionBuilder = IntentsCompanion Function({
  required String accountId,
  required String messageId,
  required String attribute,
  required String wanted,
  Value<String?> expected,
  Value<int?> heldUntil,
  Value<String?> previous,
  Value<String?> synced,
  Value<String?> rfcMessageId,
  Value<int> rowid,
});
typedef $$IntentsTableUpdateCompanionBuilder = IntentsCompanion Function({
  Value<String> accountId,
  Value<String> messageId,
  Value<String> attribute,
  Value<String> wanted,
  Value<String?> expected,
  Value<int?> heldUntil,
  Value<String?> previous,
  Value<String?> synced,
  Value<String?> rfcMessageId,
  Value<int> rowid,
});

class $$IntentsTableFilterComposer
    extends Composer<_$PostinoDatabase, $IntentsTable> {
  $$IntentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attribute => $composableBuilder(
    column: $table.attribute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wanted => $composableBuilder(
    column: $table.wanted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expected => $composableBuilder(
    column: $table.expected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get heldUntil => $composableBuilder(
    column: $table.heldUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previous => $composableBuilder(
    column: $table.previous,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rfcMessageId => $composableBuilder(
    column: $table.rfcMessageId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IntentsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $IntentsTable> {
  $$IntentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attribute => $composableBuilder(
    column: $table.attribute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wanted => $composableBuilder(
    column: $table.wanted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expected => $composableBuilder(
    column: $table.expected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get heldUntil => $composableBuilder(
    column: $table.heldUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previous => $composableBuilder(
    column: $table.previous,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rfcMessageId => $composableBuilder(
    column: $table.rfcMessageId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IntentsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $IntentsTable> {
  $$IntentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get attribute =>
      $composableBuilder(column: $table.attribute, builder: (column) => column);

  GeneratedColumn<String> get wanted =>
      $composableBuilder(column: $table.wanted, builder: (column) => column);

  GeneratedColumn<String> get expected =>
      $composableBuilder(column: $table.expected, builder: (column) => column);

  GeneratedColumn<int> get heldUntil =>
      $composableBuilder(column: $table.heldUntil, builder: (column) => column);

  GeneratedColumn<String> get previous =>
      $composableBuilder(column: $table.previous, builder: (column) => column);

  GeneratedColumn<String> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<String> get rfcMessageId => $composableBuilder(
    column: $table.rfcMessageId,
    builder: (column) => column,
  );
}

class $$IntentsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $IntentsTable,
          IntentRow,
          $$IntentsTableFilterComposer,
          $$IntentsTableOrderingComposer,
          $$IntentsTableAnnotationComposer,
          $$IntentsTableCreateCompanionBuilder,
          $$IntentsTableUpdateCompanionBuilder,
          (
            IntentRow,
            BaseReferences<_$PostinoDatabase, $IntentsTable, IntentRow>,
          ),
          IntentRow,
          PrefetchHooks Function()
        > {
  $$IntentsTableTableManager(_$PostinoDatabase db, $IntentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IntentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IntentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IntentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> attribute = const Value.absent(),
                Value<String> wanted = const Value.absent(),
                Value<String?> expected = const Value.absent(),
                Value<int?> heldUntil = const Value.absent(),
                Value<String?> previous = const Value.absent(),
                Value<String?> synced = const Value.absent(),
                Value<String?> rfcMessageId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IntentsCompanion(
                accountId: accountId,
                messageId: messageId,
                attribute: attribute,
                wanted: wanted,
                expected: expected,
                heldUntil: heldUntil,
                previous: previous,
                synced: synced,
                rfcMessageId: rfcMessageId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String attribute,
                required String wanted,
                Value<String?> expected = const Value.absent(),
                Value<int?> heldUntil = const Value.absent(),
                Value<String?> previous = const Value.absent(),
                Value<String?> synced = const Value.absent(),
                Value<String?> rfcMessageId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IntentsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                attribute: attribute,
                wanted: wanted,
                expected: expected,
                heldUntil: heldUntil,
                previous: previous,
                synced: synced,
                rfcMessageId: rfcMessageId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IntentsTable, IntentRow>(table),
                  BaseReferences<_$PostinoDatabase, $IntentsTable, IntentRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IntentsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $IntentsTable,
      IntentRow,
      $$IntentsTableFilterComposer,
      $$IntentsTableOrderingComposer,
      $$IntentsTableAnnotationComposer,
      $$IntentsTableCreateCompanionBuilder,
      $$IntentsTableUpdateCompanionBuilder,
      (IntentRow, BaseReferences<_$PostinoDatabase, $IntentsTable, IntentRow>),
      IntentRow,
      PrefetchHooks Function()
    >;
typedef $$ConflictsTableCreateCompanionBuilder = ConflictsCompanion Function({
  required String accountId,
  required String messageId,
  required String attribute,
  required String local,
  required String provider,
  Value<int> rowid,
});
typedef $$ConflictsTableUpdateCompanionBuilder = ConflictsCompanion Function({
  Value<String> accountId,
  Value<String> messageId,
  Value<String> attribute,
  Value<String> local,
  Value<String> provider,
  Value<int> rowid,
});

class $$ConflictsTableFilterComposer
    extends Composer<_$PostinoDatabase, $ConflictsTable> {
  $$ConflictsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attribute => $composableBuilder(
    column: $table.attribute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get local => $composableBuilder(
    column: $table.local,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConflictsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $ConflictsTable> {
  $$ConflictsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attribute => $composableBuilder(
    column: $table.attribute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get local => $composableBuilder(
    column: $table.local,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConflictsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $ConflictsTable> {
  $$ConflictsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get attribute =>
      $composableBuilder(column: $table.attribute, builder: (column) => column);

  GeneratedColumn<String> get local =>
      $composableBuilder(column: $table.local, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);
}

class $$ConflictsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $ConflictsTable,
          ConflictRow,
          $$ConflictsTableFilterComposer,
          $$ConflictsTableOrderingComposer,
          $$ConflictsTableAnnotationComposer,
          $$ConflictsTableCreateCompanionBuilder,
          $$ConflictsTableUpdateCompanionBuilder,
          (
            ConflictRow,
            BaseReferences<_$PostinoDatabase, $ConflictsTable, ConflictRow>,
          ),
          ConflictRow,
          PrefetchHooks Function()
        > {
  $$ConflictsTableTableManager(_$PostinoDatabase db, $ConflictsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConflictsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConflictsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConflictsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> attribute = const Value.absent(),
                Value<String> local = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConflictsCompanion(
                accountId: accountId,
                messageId: messageId,
                attribute: attribute,
                local: local,
                provider: provider,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String attribute,
                required String local,
                required String provider,
                Value<int> rowid = const Value.absent(),
              }) => ConflictsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                attribute: attribute,
                local: local,
                provider: provider,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConflictsTable, ConflictRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $ConflictsTable,
                    ConflictRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConflictsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $ConflictsTable,
      ConflictRow,
      $$ConflictsTableFilterComposer,
      $$ConflictsTableOrderingComposer,
      $$ConflictsTableAnnotationComposer,
      $$ConflictsTableCreateCompanionBuilder,
      $$ConflictsTableUpdateCompanionBuilder,
      (
        ConflictRow,
        BaseReferences<_$PostinoDatabase, $ConflictsTable, ConflictRow>,
      ),
      ConflictRow,
      PrefetchHooks Function()
    >;
typedef $$TrustedSendersTableCreateCompanionBuilder =
    TrustedSendersCompanion Function({
      required String address,
      Value<int> rowid,
    });
typedef $$TrustedSendersTableUpdateCompanionBuilder =
    TrustedSendersCompanion Function({Value<String> address, Value<int> rowid});

class $$TrustedSendersTableFilterComposer
    extends Composer<_$PostinoDatabase, $TrustedSendersTable> {
  $$TrustedSendersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrustedSendersTableOrderingComposer
    extends Composer<_$PostinoDatabase, $TrustedSendersTable> {
  $$TrustedSendersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrustedSendersTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $TrustedSendersTable> {
  $$TrustedSendersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);
}

class $$TrustedSendersTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $TrustedSendersTable,
          TrustedSenderRow,
          $$TrustedSendersTableFilterComposer,
          $$TrustedSendersTableOrderingComposer,
          $$TrustedSendersTableAnnotationComposer,
          $$TrustedSendersTableCreateCompanionBuilder,
          $$TrustedSendersTableUpdateCompanionBuilder,
          (
            TrustedSenderRow,
            BaseReferences<
              _$PostinoDatabase,
              $TrustedSendersTable,
              TrustedSenderRow
            >,
          ),
          TrustedSenderRow,
          PrefetchHooks Function()
        > {
  $$TrustedSendersTableTableManager(
    _$PostinoDatabase db,
    $TrustedSendersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrustedSendersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrustedSendersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrustedSendersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> address = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => TrustedSendersCompanion(address: address, rowid: rowid),
          createCompanionCallback: ({
            required String address,
            Value<int> rowid = const Value.absent(),
          }) => TrustedSendersCompanion.insert(address: address, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrustedSendersTable, TrustedSenderRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $TrustedSendersTable,
                    TrustedSenderRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrustedSendersTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $TrustedSendersTable,
      TrustedSenderRow,
      $$TrustedSendersTableFilterComposer,
      $$TrustedSendersTableOrderingComposer,
      $$TrustedSendersTableAnnotationComposer,
      $$TrustedSendersTableCreateCompanionBuilder,
      $$TrustedSendersTableUpdateCompanionBuilder,
      (
        TrustedSenderRow,
        BaseReferences<
          _$PostinoDatabase,
          $TrustedSendersTable,
          TrustedSenderRow
        >,
      ),
      TrustedSenderRow,
      PrefetchHooks Function()
    >;
typedef $$DeviceSettingsTableCreateCompanionBuilder =
    DeviceSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$DeviceSettingsTableUpdateCompanionBuilder =
    DeviceSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$DeviceSettingsTableFilterComposer
    extends Composer<_$PostinoDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceSettingsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceSettingsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$DeviceSettingsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $DeviceSettingsTable,
          DeviceSettingRow,
          $$DeviceSettingsTableFilterComposer,
          $$DeviceSettingsTableOrderingComposer,
          $$DeviceSettingsTableAnnotationComposer,
          $$DeviceSettingsTableCreateCompanionBuilder,
          $$DeviceSettingsTableUpdateCompanionBuilder,
          (
            DeviceSettingRow,
            BaseReferences<
              _$PostinoDatabase,
              $DeviceSettingsTable,
              DeviceSettingRow
            >,
          ),
          DeviceSettingRow,
          PrefetchHooks Function()
        > {
  $$DeviceSettingsTableTableManager(
    _$PostinoDatabase db,
    $DeviceSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DeviceSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => DeviceSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeviceSettingsTable, DeviceSettingRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $DeviceSettingsTable,
                    DeviceSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $DeviceSettingsTable,
      DeviceSettingRow,
      $$DeviceSettingsTableFilterComposer,
      $$DeviceSettingsTableOrderingComposer,
      $$DeviceSettingsTableAnnotationComposer,
      $$DeviceSettingsTableCreateCompanionBuilder,
      $$DeviceSettingsTableUpdateCompanionBuilder,
      (
        DeviceSettingRow,
        BaseReferences<
          _$PostinoDatabase,
          $DeviceSettingsTable,
          DeviceSettingRow
        >,
      ),
      DeviceSettingRow,
      PrefetchHooks Function()
    >;
typedef $$DraftsTableCreateCompanionBuilder = DraftsCompanion Function({
  required String accountId,
  required String messageId,
  required String recipients,
  required String cc,
  required String bcc,
  required String subject,
  required String body,
  Value<String?> inReplyTo,
  Value<String?> references,
  Value<String?> conversationId,
  Value<List<ForwardedAttachment>?> attachments,
  required int updatedAt,
  required bool pending,
  required bool synced,
  required bool remoteKnown,
  Value<String?> expected,
  Value<DraftContent?> conflict,
  Value<int> rowid,
});
typedef $$DraftsTableUpdateCompanionBuilder = DraftsCompanion Function({
  Value<String> accountId,
  Value<String> messageId,
  Value<String> recipients,
  Value<String> cc,
  Value<String> bcc,
  Value<String> subject,
  Value<String> body,
  Value<String?> inReplyTo,
  Value<String?> references,
  Value<String?> conversationId,
  Value<List<ForwardedAttachment>?> attachments,
  Value<int> updatedAt,
  Value<bool> pending,
  Value<bool> synced,
  Value<bool> remoteKnown,
  Value<String?> expected,
  Value<DraftContent?> conflict,
  Value<int> rowid,
});

class $$DraftsTableFilterComposer
    extends Composer<_$PostinoDatabase, $DraftsTable> {
  $$DraftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inReplyTo => $composableBuilder(
    column: $table.inReplyTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<
    List<ForwardedAttachment>?,
    List<ForwardedAttachment>,
    String
  >
  get attachments => $composableBuilder(
    column: $table.attachments,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get remoteKnown => $composableBuilder(
    column: $table.remoteKnown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expected => $composableBuilder(
    column: $table.expected,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DraftContent?, DraftContent, String>
  get conflict => $composableBuilder(
    column: $table.conflict,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$DraftsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $DraftsTable> {
  $$DraftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inReplyTo => $composableBuilder(
    column: $table.inReplyTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachments => $composableBuilder(
    column: $table.attachments,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pending => $composableBuilder(
    column: $table.pending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get remoteKnown => $composableBuilder(
    column: $table.remoteKnown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expected => $composableBuilder(
    column: $table.expected,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conflict => $composableBuilder(
    column: $table.conflict,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DraftsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $DraftsTable> {
  $$DraftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cc =>
      $composableBuilder(column: $table.cc, builder: (column) => column);

  GeneratedColumn<String> get bcc =>
      $composableBuilder(column: $table.bcc, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get inReplyTo =>
      $composableBuilder(column: $table.inReplyTo, builder: (column) => column);

  GeneratedColumn<String> get references => $composableBuilder(
    column: $table.references,
    builder: (column) => column,
  );

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<ForwardedAttachment>?, String>
  get attachments => $composableBuilder(
    column: $table.attachments,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get pending =>
      $composableBuilder(column: $table.pending, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<bool> get remoteKnown => $composableBuilder(
    column: $table.remoteKnown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get expected =>
      $composableBuilder(column: $table.expected, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DraftContent?, String> get conflict =>
      $composableBuilder(column: $table.conflict, builder: (column) => column);
}

class $$DraftsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $DraftsTable,
          DraftRow,
          $$DraftsTableFilterComposer,
          $$DraftsTableOrderingComposer,
          $$DraftsTableAnnotationComposer,
          $$DraftsTableCreateCompanionBuilder,
          $$DraftsTableUpdateCompanionBuilder,
          (DraftRow, BaseReferences<_$PostinoDatabase, $DraftsTable, DraftRow>),
          DraftRow,
          PrefetchHooks Function()
        > {
  $$DraftsTableTableManager(_$PostinoDatabase db, $DraftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DraftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DraftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DraftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> recipients = const Value.absent(),
                Value<String> cc = const Value.absent(),
                Value<String> bcc = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> inReplyTo = const Value.absent(),
                Value<String?> references = const Value.absent(),
                Value<String?> conversationId = const Value.absent(),
                Value<List<ForwardedAttachment>?> attachments =
                    const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<bool> pending = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<bool> remoteKnown = const Value.absent(),
                Value<String?> expected = const Value.absent(),
                Value<DraftContent?> conflict = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion(
                accountId: accountId,
                messageId: messageId,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                subject: subject,
                body: body,
                inReplyTo: inReplyTo,
                references: references,
                conversationId: conversationId,
                attachments: attachments,
                updatedAt: updatedAt,
                pending: pending,
                synced: synced,
                remoteKnown: remoteKnown,
                expected: expected,
                conflict: conflict,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String recipients,
                required String cc,
                required String bcc,
                required String subject,
                required String body,
                Value<String?> inReplyTo = const Value.absent(),
                Value<String?> references = const Value.absent(),
                Value<String?> conversationId = const Value.absent(),
                Value<List<ForwardedAttachment>?> attachments =
                    const Value.absent(),
                required int updatedAt,
                required bool pending,
                required bool synced,
                required bool remoteKnown,
                Value<String?> expected = const Value.absent(),
                Value<DraftContent?> conflict = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DraftsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                subject: subject,
                body: body,
                inReplyTo: inReplyTo,
                references: references,
                conversationId: conversationId,
                attachments: attachments,
                updatedAt: updatedAt,
                pending: pending,
                synced: synced,
                remoteKnown: remoteKnown,
                expected: expected,
                conflict: conflict,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DraftsTable, DraftRow>(table),
                  BaseReferences<_$PostinoDatabase, $DraftsTable, DraftRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DraftsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $DraftsTable,
      DraftRow,
      $$DraftsTableFilterComposer,
      $$DraftsTableOrderingComposer,
      $$DraftsTableAnnotationComposer,
      $$DraftsTableCreateCompanionBuilder,
      $$DraftsTableUpdateCompanionBuilder,
      (DraftRow, BaseReferences<_$PostinoDatabase, $DraftsTable, DraftRow>),
      DraftRow,
      PrefetchHooks Function()
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  required String accountId,
  required String messageId,
  required String raw,
  required String recipients,
  required String cc,
  required String bcc,
  required String subject,
  required String body,
  Value<String?> conversationId,
  Value<String?> origin,
  required int version,
  required int sendAfter,
  Value<int?> claimedUntil,
  Value<bool> failed,
  Value<bool> attempted,
  Value<int?> smtpSentAt,
  Value<int> rowid,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<String> accountId,
  Value<String> messageId,
  Value<String> raw,
  Value<String> recipients,
  Value<String> cc,
  Value<String> bcc,
  Value<String> subject,
  Value<String> body,
  Value<String?> conversationId,
  Value<String?> origin,
  Value<int> version,
  Value<int> sendAfter,
  Value<int?> claimedUntil,
  Value<bool> failed,
  Value<bool> attempted,
  Value<int?> smtpSentAt,
  Value<int> rowid,
});

class $$OutboxTableFilterComposer
    extends Composer<_$PostinoDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get raw => $composableBuilder(
    column: $table.raw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sendAfter => $composableBuilder(
    column: $table.sendAfter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get claimedUntil => $composableBuilder(
    column: $table.claimedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get attempted => $composableBuilder(
    column: $table.attempted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get smtpSentAt => $composableBuilder(
    column: $table.smtpSentAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OutboxTableOrderingComposer
    extends Composer<_$PostinoDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get raw => $composableBuilder(
    column: $table.raw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cc => $composableBuilder(
    column: $table.cc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bcc => $composableBuilder(
    column: $table.bcc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subject => $composableBuilder(
    column: $table.subject,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sendAfter => $composableBuilder(
    column: $table.sendAfter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get claimedUntil => $composableBuilder(
    column: $table.claimedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get failed => $composableBuilder(
    column: $table.failed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get attempted => $composableBuilder(
    column: $table.attempted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get smtpSentAt => $composableBuilder(
    column: $table.smtpSentAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get raw =>
      $composableBuilder(column: $table.raw, builder: (column) => column);

  GeneratedColumn<String> get recipients => $composableBuilder(
    column: $table.recipients,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cc =>
      $composableBuilder(column: $table.cc, builder: (column) => column);

  GeneratedColumn<String> get bcc =>
      $composableBuilder(column: $table.bcc, builder: (column) => column);

  GeneratedColumn<String> get subject =>
      $composableBuilder(column: $table.subject, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get conversationId => $composableBuilder(
    column: $table.conversationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get sendAfter =>
      $composableBuilder(column: $table.sendAfter, builder: (column) => column);

  GeneratedColumn<int> get claimedUntil => $composableBuilder(
    column: $table.claimedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get failed =>
      $composableBuilder(column: $table.failed, builder: (column) => column);

  GeneratedColumn<bool> get attempted =>
      $composableBuilder(column: $table.attempted, builder: (column) => column);

  GeneratedColumn<int> get smtpSentAt => $composableBuilder(
    column: $table.smtpSentAt,
    builder: (column) => column,
  );
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $OutboxTable,
          OutboxRow,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (
            OutboxRow,
            BaseReferences<_$PostinoDatabase, $OutboxTable, OutboxRow>,
          ),
          OutboxRow,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$PostinoDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> raw = const Value.absent(),
                Value<String> recipients = const Value.absent(),
                Value<String> cc = const Value.absent(),
                Value<String> bcc = const Value.absent(),
                Value<String> subject = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> conversationId = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> sendAfter = const Value.absent(),
                Value<int?> claimedUntil = const Value.absent(),
                Value<bool> failed = const Value.absent(),
                Value<bool> attempted = const Value.absent(),
                Value<int?> smtpSentAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                accountId: accountId,
                messageId: messageId,
                raw: raw,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                subject: subject,
                body: body,
                conversationId: conversationId,
                origin: origin,
                version: version,
                sendAfter: sendAfter,
                claimedUntil: claimedUntil,
                failed: failed,
                attempted: attempted,
                smtpSentAt: smtpSentAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String raw,
                required String recipients,
                required String cc,
                required String bcc,
                required String subject,
                required String body,
                Value<String?> conversationId = const Value.absent(),
                Value<String?> origin = const Value.absent(),
                required int version,
                required int sendAfter,
                Value<int?> claimedUntil = const Value.absent(),
                Value<bool> failed = const Value.absent(),
                Value<bool> attempted = const Value.absent(),
                Value<int?> smtpSentAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                raw: raw,
                recipients: recipients,
                cc: cc,
                bcc: bcc,
                subject: subject,
                body: body,
                conversationId: conversationId,
                origin: origin,
                version: version,
                sendAfter: sendAfter,
                claimedUntil: claimedUntil,
                failed: failed,
                attempted: attempted,
                smtpSentAt: smtpSentAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxRow>(table),
                  BaseReferences<_$PostinoDatabase, $OutboxTable, OutboxRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $OutboxTable,
      OutboxRow,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxRow, BaseReferences<_$PostinoDatabase, $OutboxTable, OutboxRow>),
      OutboxRow,
      PrefetchHooks Function()
    >;
typedef $$PostinoSettingsTableCreateCompanionBuilder =
    PostinoSettingsCompanion Function({
      required String key,
      Value<String?> value,
      required int updatedAt,
      required String deviceId,
      Value<bool> deleted,
      required bool dirty,
      Value<int> rowid,
    });
typedef $$PostinoSettingsTableUpdateCompanionBuilder =
    PostinoSettingsCompanion Function({
      Value<String> key,
      Value<String?> value,
      Value<int> updatedAt,
      Value<String> deviceId,
      Value<bool> deleted,
      Value<bool> dirty,
      Value<int> rowid,
    });

class $$PostinoSettingsTableFilterComposer
    extends Composer<_$PostinoDatabase, $PostinoSettingsTable> {
  $$PostinoSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PostinoSettingsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $PostinoSettingsTable> {
  $$PostinoSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dirty => $composableBuilder(
    column: $table.dirty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PostinoSettingsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $PostinoSettingsTable> {
  $$PostinoSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<bool> get dirty =>
      $composableBuilder(column: $table.dirty, builder: (column) => column);
}

class $$PostinoSettingsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $PostinoSettingsTable,
          PostinoSettingRow,
          $$PostinoSettingsTableFilterComposer,
          $$PostinoSettingsTableOrderingComposer,
          $$PostinoSettingsTableAnnotationComposer,
          $$PostinoSettingsTableCreateCompanionBuilder,
          $$PostinoSettingsTableUpdateCompanionBuilder,
          (
            PostinoSettingRow,
            BaseReferences<
              _$PostinoDatabase,
              $PostinoSettingsTable,
              PostinoSettingRow
            >,
          ),
          PostinoSettingRow,
          PrefetchHooks Function()
        > {
  $$PostinoSettingsTableTableManager(
    _$PostinoDatabase db,
    $PostinoSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PostinoSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PostinoSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PostinoSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<bool> dirty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PostinoSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                deviceId: deviceId,
                deleted: deleted,
                dirty: dirty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                Value<String?> value = const Value.absent(),
                required int updatedAt,
                required String deviceId,
                Value<bool> deleted = const Value.absent(),
                required bool dirty,
                Value<int> rowid = const Value.absent(),
              }) => PostinoSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                deviceId: deviceId,
                deleted: deleted,
                dirty: dirty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PostinoSettingsTable, PostinoSettingRow>(table),
                  BaseReferences<
                    _$PostinoDatabase,
                    $PostinoSettingsTable,
                    PostinoSettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PostinoSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $PostinoSettingsTable,
      PostinoSettingRow,
      $$PostinoSettingsTableFilterComposer,
      $$PostinoSettingsTableOrderingComposer,
      $$PostinoSettingsTableAnnotationComposer,
      $$PostinoSettingsTableCreateCompanionBuilder,
      $$PostinoSettingsTableUpdateCompanionBuilder,
      (
        PostinoSettingRow,
        BaseReferences<
          _$PostinoDatabase,
          $PostinoSettingsTable,
          PostinoSettingRow
        >,
      ),
      PostinoSettingRow,
      PrefetchHooks Function()
    >;
typedef $$MessageEmbeddingsTableCreateCompanionBuilder =
    MessageEmbeddingsCompanion Function({
      required String accountId,
      required String messageId,
      required String modelId,
      required Uint8List vector,
      Value<int> rowid,
    });
typedef $$MessageEmbeddingsTableUpdateCompanionBuilder =
    MessageEmbeddingsCompanion Function({
      Value<String> accountId,
      Value<String> messageId,
      Value<String> modelId,
      Value<Uint8List> vector,
      Value<int> rowid,
    });

class $$MessageEmbeddingsTableFilterComposer
    extends Composer<_$PostinoDatabase, $MessageEmbeddingsTable> {
  $$MessageEmbeddingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessageEmbeddingsTableOrderingComposer
    extends Composer<_$PostinoDatabase, $MessageEmbeddingsTable> {
  $$MessageEmbeddingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelId => $composableBuilder(
    column: $table.modelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get vector => $composableBuilder(
    column: $table.vector,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessageEmbeddingsTableAnnotationComposer
    extends Composer<_$PostinoDatabase, $MessageEmbeddingsTable> {
  $$MessageEmbeddingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get modelId =>
      $composableBuilder(column: $table.modelId, builder: (column) => column);

  GeneratedColumn<Uint8List> get vector =>
      $composableBuilder(column: $table.vector, builder: (column) => column);
}

class $$MessageEmbeddingsTableTableManager
    extends
        RootTableManager<
          _$PostinoDatabase,
          $MessageEmbeddingsTable,
          MessageEmbeddingRow,
          $$MessageEmbeddingsTableFilterComposer,
          $$MessageEmbeddingsTableOrderingComposer,
          $$MessageEmbeddingsTableAnnotationComposer,
          $$MessageEmbeddingsTableCreateCompanionBuilder,
          $$MessageEmbeddingsTableUpdateCompanionBuilder,
          (
            MessageEmbeddingRow,
            BaseReferences<
              _$PostinoDatabase,
              $MessageEmbeddingsTable,
              MessageEmbeddingRow
            >,
          ),
          MessageEmbeddingRow,
          PrefetchHooks Function()
        > {
  $$MessageEmbeddingsTableTableManager(
    _$PostinoDatabase db,
    $MessageEmbeddingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessageEmbeddingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessageEmbeddingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessageEmbeddingsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> messageId = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<Uint8List> vector = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessageEmbeddingsCompanion(
                accountId: accountId,
                messageId: messageId,
                modelId: modelId,
                vector: vector,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String messageId,
                required String modelId,
                required Uint8List vector,
                Value<int> rowid = const Value.absent(),
              }) => MessageEmbeddingsCompanion.insert(
                accountId: accountId,
                messageId: messageId,
                modelId: modelId,
                vector: vector,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MessageEmbeddingsTable, MessageEmbeddingRow>(
                    table,
                  ),
                  BaseReferences<
                    _$PostinoDatabase,
                    $MessageEmbeddingsTable,
                    MessageEmbeddingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessageEmbeddingsTableProcessedTableManager =
    ProcessedTableManager<
      _$PostinoDatabase,
      $MessageEmbeddingsTable,
      MessageEmbeddingRow,
      $$MessageEmbeddingsTableFilterComposer,
      $$MessageEmbeddingsTableOrderingComposer,
      $$MessageEmbeddingsTableAnnotationComposer,
      $$MessageEmbeddingsTableCreateCompanionBuilder,
      $$MessageEmbeddingsTableUpdateCompanionBuilder,
      (
        MessageEmbeddingRow,
        BaseReferences<
          _$PostinoDatabase,
          $MessageEmbeddingsTable,
          MessageEmbeddingRow
        >,
      ),
      MessageEmbeddingRow,
      PrefetchHooks Function()
    >;

class $PostinoDatabaseManager {
  final _$PostinoDatabase _db;
  $PostinoDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$LabelsTableTableManager get labels =>
      $$LabelsTableTableManager(_db, _db.labels);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$MessageLabelsTableTableManager get messageLabels =>
      $$MessageLabelsTableTableManager(_db, _db.messageLabels);
  $$BodiesTableTableManager get bodies =>
      $$BodiesTableTableManager(_db, _db.bodies);
  $$SyncCursorsTableTableManager get syncCursors =>
      $$SyncCursorsTableTableManager(_db, _db.syncCursors);
  $$IntentsTableTableManager get intents =>
      $$IntentsTableTableManager(_db, _db.intents);
  $$ConflictsTableTableManager get conflicts =>
      $$ConflictsTableTableManager(_db, _db.conflicts);
  $$TrustedSendersTableTableManager get trustedSenders =>
      $$TrustedSendersTableTableManager(_db, _db.trustedSenders);
  $$DeviceSettingsTableTableManager get deviceSettings =>
      $$DeviceSettingsTableTableManager(_db, _db.deviceSettings);
  $$DraftsTableTableManager get drafts =>
      $$DraftsTableTableManager(_db, _db.drafts);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$PostinoSettingsTableTableManager get postinoSettings =>
      $$PostinoSettingsTableTableManager(_db, _db.postinoSettings);
  $$MessageEmbeddingsTableTableManager get messageEmbeddings =>
      $$MessageEmbeddingsTableTableManager(_db, _db.messageEmbeddings);
}
