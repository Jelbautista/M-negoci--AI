// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxOp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  @override
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceSeqMeta = const VerificationMeta('deviceSeq');
  @override
  late final GeneratedColumn<int> deviceSeq = GeneratedColumn<int>(
    'device_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _opTypeMeta = const VerificationMeta('opType');
  @override
  late final GeneratedColumn<String> opType = GeneratedColumn<String>(
    'op_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta('entityType');
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta('nextAttemptAt');
  @override
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    opId,
    deviceSeq,
    opType,
    entityType,
    entityId,
    payload,
    occurredAt,
    createdAt,
    status,
    attempts,
    nextAttemptAt,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(Insertable<OutboxOp> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('op_id')) {
      context.handle(_opIdMeta, opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta));
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('device_seq')) {
      context.handle(_deviceSeqMeta, deviceSeq.isAcceptableOrUnknown(data['device_seq']!, _deviceSeqMeta));
    } else if (isInserting) {
      context.missing(_deviceSeqMeta);
    }
    if (data.containsKey('op_type')) {
      context.handle(_opTypeMeta, opType.isAcceptableOrUnknown(data['op_type']!, _opTypeMeta));
    } else if (isInserting) {
      context.missing(_opTypeMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta, entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta, payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta, attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(data['next_attempt_at']!, _nextAttemptAtMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta, lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {opId};
  @override
  OutboxOp map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxOp(
      opId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}op_id'])!,
      deviceSeq: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}device_seq'])!,
      opType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}op_type'])!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      payload: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      attempts: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}last_error']),
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxOp extends DataClass implements Insertable<OutboxOp> {
  final String opId;
  final int deviceSeq;
  final String opType;
  final String entityType;
  final String entityId;
  final String payload;
  final int occurredAt;
  final int createdAt;
  final String status;
  final int attempts;
  final int? nextAttemptAt;
  final String? lastError;
  const OutboxOp({
    required this.opId,
    required this.deviceSeq,
    required this.opType,
    required this.entityType,
    required this.entityId,
    required this.payload,
    required this.occurredAt,
    required this.createdAt,
    required this.status,
    required this.attempts,
    this.nextAttemptAt,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['op_id'] = Variable<String>(opId);
    map['device_seq'] = Variable<int>(deviceSeq);
    map['op_type'] = Variable<String>(opType);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['payload'] = Variable<String>(payload);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['created_at'] = Variable<int>(createdAt);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(
      opId: Value(opId),
      deviceSeq: Value(deviceSeq),
      opType: Value(opType),
      entityType: Value(entityType),
      entityId: Value(entityId),
      payload: Value(payload),
      occurredAt: Value(occurredAt),
      createdAt: Value(createdAt),
      status: Value(status),
      attempts: Value(attempts),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent ? const Value.absent() : Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent ? const Value.absent() : Value(lastError),
    );
  }

  factory OutboxOp.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxOp(
      opId: serializer.fromJson<String>(json['opId']),
      deviceSeq: serializer.fromJson<int>(json['deviceSeq']),
      opType: serializer.fromJson<String>(json['opType']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      payload: serializer.fromJson<String>(json['payload']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextAttemptAt: serializer.fromJson<int?>(json['nextAttemptAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'opId': serializer.toJson<String>(opId),
      'deviceSeq': serializer.toJson<int>(deviceSeq),
      'opType': serializer.toJson<String>(opType),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'payload': serializer.toJson<String>(payload),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'nextAttemptAt': serializer.toJson<int?>(nextAttemptAt),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  OutboxOp copyWith({
    String? opId,
    int? deviceSeq,
    String? opType,
    String? entityType,
    String? entityId,
    String? payload,
    int? occurredAt,
    int? createdAt,
    String? status,
    int? attempts,
    Value<int?> nextAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => OutboxOp(
    opId: opId ?? this.opId,
    deviceSeq: deviceSeq ?? this.deviceSeq,
    opType: opType ?? this.opType,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    payload: payload ?? this.payload,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt ?? this.createdAt,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt.present ? nextAttemptAt.value : this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OutboxOp copyWithCompanion(OutboxCompanion data) {
    return OutboxOp(
      opId: data.opId.present ? data.opId.value : this.opId,
      deviceSeq: data.deviceSeq.present ? data.deviceSeq.value : this.deviceSeq,
      opType: data.opType.present ? data.opType.value : this.opType,
      entityType: data.entityType.present ? data.entityType.value : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      payload: data.payload.present ? data.payload.value : this.payload,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextAttemptAt: data.nextAttemptAt.present ? data.nextAttemptAt.value : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOp(')
          ..write('opId: $opId, ')
          ..write('deviceSeq: $deviceSeq, ')
          ..write('opType: $opType, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    opId,
    deviceSeq,
    opType,
    entityType,
    entityId,
    payload,
    occurredAt,
    createdAt,
    status,
    attempts,
    nextAttemptAt,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxOp &&
          other.opId == this.opId &&
          other.deviceSeq == this.deviceSeq &&
          other.opType == this.opType &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.payload == this.payload &&
          other.occurredAt == this.occurredAt &&
          other.createdAt == this.createdAt &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError);
}

class OutboxCompanion extends UpdateCompanion<OutboxOp> {
  final Value<String> opId;
  final Value<int> deviceSeq;
  final Value<String> opType;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> payload;
  final Value<int> occurredAt;
  final Value<int> createdAt;
  final Value<String> status;
  final Value<int> attempts;
  final Value<int?> nextAttemptAt;
  final Value<String?> lastError;
  final Value<int> rowid;
  const OutboxCompanion({
    this.opId = const Value.absent(),
    this.deviceSeq = const Value.absent(),
    this.opType = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.payload = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String opId,
    required int deviceSeq,
    required String opType,
    required String entityType,
    required String entityId,
    required String payload,
    required int occurredAt,
    required int createdAt,
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : opId = Value(opId),
       deviceSeq = Value(deviceSeq),
       opType = Value(opType),
       entityType = Value(entityType),
       entityId = Value(entityId),
       payload = Value(payload),
       occurredAt = Value(occurredAt),
       createdAt = Value(createdAt);
  static Insertable<OutboxOp> custom({
    Expression<String>? opId,
    Expression<int>? deviceSeq,
    Expression<String>? opType,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? payload,
    Expression<int>? occurredAt,
    Expression<int>? createdAt,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<int>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (opId != null) 'op_id': opId,
      if (deviceSeq != null) 'device_seq': deviceSeq,
      if (opType != null) 'op_type': opType,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (payload != null) 'payload': payload,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdAt != null) 'created_at': createdAt,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({
    Value<String>? opId,
    Value<int>? deviceSeq,
    Value<String>? opType,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? payload,
    Value<int>? occurredAt,
    Value<int>? createdAt,
    Value<String>? status,
    Value<int>? attempts,
    Value<int?>? nextAttemptAt,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return OutboxCompanion(
      opId: opId ?? this.opId,
      deviceSeq: deviceSeq ?? this.deviceSeq,
      opType: opType ?? this.opType,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      payload: payload ?? this.payload,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (deviceSeq.present) {
      map['device_seq'] = Variable<int>(deviceSeq.value);
    }
    if (opType.present) {
      map['op_type'] = Variable<String>(opType.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('opId: $opId, ')
          ..write('deviceSeq: $deviceSeq, ')
          ..write('opType: $opType, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('payload: $payload, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalCountersTable extends LocalCounters with TableInfo<$LocalCountersTable, LocalCounter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalCountersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<int> value = GeneratedColumn<int>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_counters';
  @override
  VerificationContext validateIntegrity(Insertable<LocalCounter> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  LocalCounter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCounter(
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $LocalCountersTable createAlias(String alias) {
    return $LocalCountersTable(attachedDatabase, alias);
  }
}

class LocalCounter extends DataClass implements Insertable<LocalCounter> {
  final String name;
  final int value;
  const LocalCounter({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<int>(value);
    return map;
  }

  LocalCountersCompanion toCompanion(bool nullToAbsent) {
    return LocalCountersCompanion(name: Value(name), value: Value(value));
  }

  factory LocalCounter.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCounter(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<int>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'name': serializer.toJson<String>(name), 'value': serializer.toJson<int>(value)};
  }

  LocalCounter copyWith({String? name, int? value}) =>
      LocalCounter(name: name ?? this.name, value: value ?? this.value);
  LocalCounter copyWithCompanion(LocalCountersCompanion data) {
    return LocalCounter(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCounter(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCounter && other.name == this.name && other.value == this.value);
}

class LocalCountersCompanion extends UpdateCompanion<LocalCounter> {
  final Value<String> name;
  final Value<int> value;
  final Value<int> rowid;
  const LocalCountersCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCountersCompanion.insert({required String name, required int value, this.rowid = const Value.absent()})
    : name = Value(name),
      value = Value(value);
  static Insertable<LocalCounter> custom({
    Expression<String>? name,
    Expression<int>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCountersCompanion copyWith({Value<String>? name, Value<int>? value, Value<int>? rowid}) {
    return LocalCountersCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<int>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCountersCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppStateTable extends AppState with TableInfo<$AppStateTable, AppStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppStateTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'app_state';
  @override
  VerificationContext validateIntegrity(Insertable<AppStateData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppStateData(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $AppStateTable createAlias(String alias) {
    return $AppStateTable(attachedDatabase, alias);
  }
}

class AppStateData extends DataClass implements Insertable<AppStateData> {
  final String key;
  final String value;
  const AppStateData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppStateCompanion toCompanion(bool nullToAbsent) {
    return AppStateCompanion(key: Value(key), value: Value(value));
  }

  factory AppStateData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppStateData(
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

  AppStateData copyWith({String? key, String? value}) =>
      AppStateData(key: key ?? this.key, value: value ?? this.value);
  AppStateData copyWithCompanion(AppStateCompanion data) {
    return AppStateData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppStateData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AppStateData && other.key == this.key && other.value == this.value);
}

class AppStateCompanion extends UpdateCompanion<AppStateData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppStateCompanion.insert({required String key, required String value, this.rowid = const Value.absent()})
    : key = Value(key),
      value = Value(value);
  static Insertable<AppStateData> custom({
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

  AppStateCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return AppStateCompanion(key: key ?? this.key, value: value ?? this.value, rowid: rowid ?? this.rowid);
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
    return (StringBuffer('AppStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalProductsTable extends LocalProducts with TableInfo<$LocalProductsTable, LocalProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalProductsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _tracksStockMeta = const VerificationMeta('tracksStock');
  @override
  late final GeneratedColumn<bool> tracksStock = GeneratedColumn<bool>(
    'tracks_stock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("tracks_stock" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta('isFavorite');
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_favorite" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _igvAffectationCodeMeta = const VerificationMeta('igvAffectationCode');
  @override
  late final GeneratedColumn<String> igvAffectationCode = GeneratedColumn<String>(
    'igv_affectation_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('10'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta('archived');
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("archived" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    tracksStock,
    isFavorite,
    igvAffectationCode,
    version,
    archived,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_products';
  @override
  VerificationContext validateIntegrity(Insertable<LocalProduct> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('tracks_stock')) {
      context.handle(
        _tracksStockMeta,
        tracksStock.isAcceptableOrUnknown(data['tracks_stock']!, _tracksStockMeta),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('igv_affectation_code')) {
      context.handle(
        _igvAffectationCodeMeta,
        igvAffectationCode.isAcceptableOrUnknown(data['igv_affectation_code']!, _igvAffectationCodeMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('archived')) {
      context.handle(_archivedMeta, archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProduct(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      tracksStock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tracks_stock'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      igvAffectationCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}igv_affectation_code'],
      )!,
      version: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}version'])!,
      archived: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}archived'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalProductsTable createAlias(String alias) {
    return $LocalProductsTable(attachedDatabase, alias);
  }
}

class LocalProduct extends DataClass implements Insertable<LocalProduct> {
  final String id;
  final String name;
  final bool tracksStock;
  final bool isFavorite;
  final String igvAffectationCode;
  final int version;
  final bool archived;
  final int updatedAt;
  const LocalProduct({
    required this.id,
    required this.name,
    required this.tracksStock,
    required this.isFavorite,
    required this.igvAffectationCode,
    required this.version,
    required this.archived,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['tracks_stock'] = Variable<bool>(tracksStock);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['igv_affectation_code'] = Variable<String>(igvAffectationCode);
    map['version'] = Variable<int>(version);
    map['archived'] = Variable<bool>(archived);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  LocalProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductsCompanion(
      id: Value(id),
      name: Value(name),
      tracksStock: Value(tracksStock),
      isFavorite: Value(isFavorite),
      igvAffectationCode: Value(igvAffectationCode),
      version: Value(version),
      archived: Value(archived),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalProduct.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProduct(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      tracksStock: serializer.fromJson<bool>(json['tracksStock']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      igvAffectationCode: serializer.fromJson<String>(json['igvAffectationCode']),
      version: serializer.fromJson<int>(json['version']),
      archived: serializer.fromJson<bool>(json['archived']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'tracksStock': serializer.toJson<bool>(tracksStock),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'igvAffectationCode': serializer.toJson<String>(igvAffectationCode),
      'version': serializer.toJson<int>(version),
      'archived': serializer.toJson<bool>(archived),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  LocalProduct copyWith({
    String? id,
    String? name,
    bool? tracksStock,
    bool? isFavorite,
    String? igvAffectationCode,
    int? version,
    bool? archived,
    int? updatedAt,
  }) => LocalProduct(
    id: id ?? this.id,
    name: name ?? this.name,
    tracksStock: tracksStock ?? this.tracksStock,
    isFavorite: isFavorite ?? this.isFavorite,
    igvAffectationCode: igvAffectationCode ?? this.igvAffectationCode,
    version: version ?? this.version,
    archived: archived ?? this.archived,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalProduct copyWithCompanion(LocalProductsCompanion data) {
    return LocalProduct(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      tracksStock: data.tracksStock.present ? data.tracksStock.value : this.tracksStock,
      isFavorite: data.isFavorite.present ? data.isFavorite.value : this.isFavorite,
      igvAffectationCode: data.igvAffectationCode.present
          ? data.igvAffectationCode.value
          : this.igvAffectationCode,
      version: data.version.present ? data.version.value : this.version,
      archived: data.archived.present ? data.archived.value : this.archived,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProduct(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tracksStock: $tracksStock, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('igvAffectationCode: $igvAffectationCode, ')
          ..write('version: $version, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, tracksStock, isFavorite, igvAffectationCode, version, archived, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProduct &&
          other.id == this.id &&
          other.name == this.name &&
          other.tracksStock == this.tracksStock &&
          other.isFavorite == this.isFavorite &&
          other.igvAffectationCode == this.igvAffectationCode &&
          other.version == this.version &&
          other.archived == this.archived &&
          other.updatedAt == this.updatedAt);
}

class LocalProductsCompanion extends UpdateCompanion<LocalProduct> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> tracksStock;
  final Value<bool> isFavorite;
  final Value<String> igvAffectationCode;
  final Value<int> version;
  final Value<bool> archived;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const LocalProductsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.tracksStock = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.igvAffectationCode = const Value.absent(),
    this.version = const Value.absent(),
    this.archived = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProductsCompanion.insert({
    required String id,
    required String name,
    this.tracksStock = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.igvAffectationCode = const Value.absent(),
    this.version = const Value.absent(),
    this.archived = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<LocalProduct> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? tracksStock,
    Expression<bool>? isFavorite,
    Expression<String>? igvAffectationCode,
    Expression<int>? version,
    Expression<bool>? archived,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (tracksStock != null) 'tracks_stock': tracksStock,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (igvAffectationCode != null) 'igv_affectation_code': igvAffectationCode,
      if (version != null) 'version': version,
      if (archived != null) 'archived': archived,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? tracksStock,
    Value<bool>? isFavorite,
    Value<String>? igvAffectationCode,
    Value<int>? version,
    Value<bool>? archived,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalProductsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      tracksStock: tracksStock ?? this.tracksStock,
      isFavorite: isFavorite ?? this.isFavorite,
      igvAffectationCode: igvAffectationCode ?? this.igvAffectationCode,
      version: version ?? this.version,
      archived: archived ?? this.archived,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (tracksStock.present) {
      map['tracks_stock'] = Variable<bool>(tracksStock.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (igvAffectationCode.present) {
      map['igv_affectation_code'] = Variable<String>(igvAffectationCode.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tracksStock: $tracksStock, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('igvAffectationCode: $igvAffectationCode, ')
          ..write('version: $version, ')
          ..write('archived: $archived, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalVariantsTable extends LocalVariants with TableInfo<$LocalVariantsTable, LocalVariant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalVariantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta('productId');
  @override
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES local_products (id)'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta('barcode');
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _salePriceMeta = const VerificationMeta('salePrice');
  @override
  late final GeneratedColumn<String> salePrice = GeneratedColumn<String>(
    'sale_price',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta('isDefault');
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_default" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, productId, name, barcode, salePrice, isDefault];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_variants';
  @override
  VerificationContext validateIntegrity(Insertable<LocalVariant> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(_productIdMeta, productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta));
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    }
    if (data.containsKey('barcode')) {
      context.handle(_barcodeMeta, barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta));
    }
    if (data.containsKey('sale_price')) {
      context.handle(_salePriceMeta, salePrice.isAcceptableOrUnknown(data['sale_price']!, _salePriceMeta));
    } else if (isInserting) {
      context.missing(_salePriceMeta);
    }
    if (data.containsKey('is_default')) {
      context.handle(_isDefaultMeta, isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalVariant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVariant(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name']),
      barcode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}barcode']),
      salePrice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sale_price'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_default'])!,
    );
  }

  @override
  $LocalVariantsTable createAlias(String alias) {
    return $LocalVariantsTable(attachedDatabase, alias);
  }
}

class LocalVariant extends DataClass implements Insertable<LocalVariant> {
  final String id;
  final String productId;
  final String? name;
  final String? barcode;
  final String salePrice;
  final bool isDefault;
  const LocalVariant({
    required this.id,
    required this.productId,
    this.name,
    this.barcode,
    required this.salePrice,
    required this.isDefault,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['sale_price'] = Variable<String>(salePrice);
    map['is_default'] = Variable<bool>(isDefault);
    return map;
  }

  LocalVariantsCompanion toCompanion(bool nullToAbsent) {
    return LocalVariantsCompanion(
      id: Value(id),
      productId: Value(productId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      barcode: barcode == null && nullToAbsent ? const Value.absent() : Value(barcode),
      salePrice: Value(salePrice),
      isDefault: Value(isDefault),
    );
  }

  factory LocalVariant.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVariant(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['productId']),
      name: serializer.fromJson<String?>(json['name']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      salePrice: serializer.fromJson<String>(json['salePrice']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'productId': serializer.toJson<String>(productId),
      'name': serializer.toJson<String?>(name),
      'barcode': serializer.toJson<String?>(barcode),
      'salePrice': serializer.toJson<String>(salePrice),
      'isDefault': serializer.toJson<bool>(isDefault),
    };
  }

  LocalVariant copyWith({
    String? id,
    String? productId,
    Value<String?> name = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    String? salePrice,
    bool? isDefault,
  }) => LocalVariant(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    name: name.present ? name.value : this.name,
    barcode: barcode.present ? barcode.value : this.barcode,
    salePrice: salePrice ?? this.salePrice,
    isDefault: isDefault ?? this.isDefault,
  );
  LocalVariant copyWithCompanion(LocalVariantsCompanion data) {
    return LocalVariant(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      name: data.name.present ? data.name.value : this.name,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      salePrice: data.salePrice.present ? data.salePrice.value : this.salePrice,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVariant(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('barcode: $barcode, ')
          ..write('salePrice: $salePrice, ')
          ..write('isDefault: $isDefault')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, productId, name, barcode, salePrice, isDefault);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVariant &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.name == this.name &&
          other.barcode == this.barcode &&
          other.salePrice == this.salePrice &&
          other.isDefault == this.isDefault);
}

class LocalVariantsCompanion extends UpdateCompanion<LocalVariant> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String?> name;
  final Value<String?> barcode;
  final Value<String> salePrice;
  final Value<bool> isDefault;
  final Value<int> rowid;
  const LocalVariantsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.name = const Value.absent(),
    this.barcode = const Value.absent(),
    this.salePrice = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalVariantsCompanion.insert({
    required String id,
    required String productId,
    this.name = const Value.absent(),
    this.barcode = const Value.absent(),
    required String salePrice,
    this.isDefault = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       salePrice = Value(salePrice);
  static Insertable<LocalVariant> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? name,
    Expression<String>? barcode,
    Expression<String>? salePrice,
    Expression<bool>? isDefault,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (name != null) 'name': name,
      if (barcode != null) 'barcode': barcode,
      if (salePrice != null) 'sale_price': salePrice,
      if (isDefault != null) 'is_default': isDefault,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalVariantsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String?>? name,
    Value<String?>? barcode,
    Value<String>? salePrice,
    Value<bool>? isDefault,
    Value<int>? rowid,
  }) {
    return LocalVariantsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      salePrice: salePrice ?? this.salePrice,
      isDefault: isDefault ?? this.isDefault,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (salePrice.present) {
      map['sale_price'] = Variable<String>(salePrice.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalVariantsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('name: $name, ')
          ..write('barcode: $barcode, ')
          ..write('salePrice: $salePrice, ')
          ..write('isDefault: $isDefault, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalStockTable extends LocalStock with TableInfo<$LocalStockTable, LocalStockData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalStockTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _variantIdMeta = const VerificationMeta('variantId');
  @override
  late final GeneratedColumn<String> variantId = GeneratedColumn<String>(
    'variant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<String> quantity = GeneratedColumn<String>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [variantId, quantity, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stock';
  @override
  VerificationContext validateIntegrity(Insertable<LocalStockData> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('variant_id')) {
      context.handle(_variantIdMeta, variantId.isAcceptableOrUnknown(data['variant_id']!, _variantIdMeta));
    } else if (isInserting) {
      context.missing(_variantIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta, quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {variantId};
  @override
  LocalStockData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStockData(
      variantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}quantity'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalStockTable createAlias(String alias) {
    return $LocalStockTable(attachedDatabase, alias);
  }
}

class LocalStockData extends DataClass implements Insertable<LocalStockData> {
  final String variantId;
  final String quantity;
  final int updatedAt;
  const LocalStockData({required this.variantId, required this.quantity, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['variant_id'] = Variable<String>(variantId);
    map['quantity'] = Variable<String>(quantity);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  LocalStockCompanion toCompanion(bool nullToAbsent) {
    return LocalStockCompanion(
      variantId: Value(variantId),
      quantity: Value(quantity),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalStockData.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStockData(
      variantId: serializer.fromJson<String>(json['variantId']),
      quantity: serializer.fromJson<String>(json['quantity']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'variantId': serializer.toJson<String>(variantId),
      'quantity': serializer.toJson<String>(quantity),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  LocalStockData copyWith({String? variantId, String? quantity, int? updatedAt}) => LocalStockData(
    variantId: variantId ?? this.variantId,
    quantity: quantity ?? this.quantity,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalStockData copyWithCompanion(LocalStockCompanion data) {
    return LocalStockData(
      variantId: data.variantId.present ? data.variantId.value : this.variantId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockData(')
          ..write('variantId: $variantId, ')
          ..write('quantity: $quantity, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(variantId, quantity, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStockData &&
          other.variantId == this.variantId &&
          other.quantity == this.quantity &&
          other.updatedAt == this.updatedAt);
}

class LocalStockCompanion extends UpdateCompanion<LocalStockData> {
  final Value<String> variantId;
  final Value<String> quantity;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const LocalStockCompanion({
    this.variantId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStockCompanion.insert({
    required String variantId,
    required String quantity,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : variantId = Value(variantId),
       quantity = Value(quantity),
       updatedAt = Value(updatedAt);
  static Insertable<LocalStockData> custom({
    Expression<String>? variantId,
    Expression<String>? quantity,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (variantId != null) 'variant_id': variantId,
      if (quantity != null) 'quantity': quantity,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStockCompanion copyWith({
    Value<String>? variantId,
    Value<String>? quantity,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalStockCompanion(
      variantId: variantId ?? this.variantId,
      quantity: quantity ?? this.quantity,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (variantId.present) {
      map['variant_id'] = Variable<String>(variantId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<String>(quantity.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockCompanion(')
          ..write('variantId: $variantId, ')
          ..write('quantity: $quantity, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSalesTable extends LocalSales with TableInfo<$LocalSalesTable, LocalSale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSalesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localNumberMeta = const VerificationMeta('localNumber');
  @override
  late final GeneratedColumn<String> localNumber = GeneratedColumn<String>(
    'local_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtotalMeta = const VerificationMeta('subtotal');
  @override
  late final GeneratedColumn<String> subtotal = GeneratedColumn<String>(
    'subtotal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taxTotalMeta = const VerificationMeta('taxTotal');
  @override
  late final GeneratedColumn<String> taxTotal = GeneratedColumn<String>(
    'tax_total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<String> total = GeneratedColumn<String>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('completed'),
  );
  static const VerificationMeta _fromThisDeviceMeta = const VerificationMeta('fromThisDevice');
  @override
  late final GeneratedColumn<bool> fromThisDevice = GeneratedColumn<bool>(
    'from_this_device',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("from_this_device" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("synced" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    localNumber,
    occurredAt,
    subtotal,
    taxTotal,
    total,
    status,
    fromThisDevice,
    synced,
    customerId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sales';
  @override
  VerificationContext validateIntegrity(Insertable<LocalSale> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('local_number')) {
      context.handle(
        _localNumberMeta,
        localNumber.isAcceptableOrUnknown(data['local_number']!, _localNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_localNumberMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('subtotal')) {
      context.handle(_subtotalMeta, subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta));
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    if (data.containsKey('tax_total')) {
      context.handle(_taxTotalMeta, taxTotal.isAcceptableOrUnknown(data['tax_total']!, _taxTotalMeta));
    } else if (isInserting) {
      context.missing(_taxTotalMeta);
    }
    if (data.containsKey('total')) {
      context.handle(_totalMeta, total.isAcceptableOrUnknown(data['total']!, _totalMeta));
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('from_this_device')) {
      context.handle(
        _fromThisDeviceMeta,
        fromThisDevice.isAcceptableOrUnknown(data['from_this_device']!, _fromThisDeviceMeta),
      );
    }
    if (data.containsKey('synced')) {
      context.handle(_syncedMeta, synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta));
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSale(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      localNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_number'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      subtotal: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}subtotal'])!,
      taxTotal: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tax_total'])!,
      total: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      fromThisDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}from_this_device'],
      )!,
      synced: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}synced'])!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      ),
    );
  }

  @override
  $LocalSalesTable createAlias(String alias) {
    return $LocalSalesTable(attachedDatabase, alias);
  }
}

class LocalSale extends DataClass implements Insertable<LocalSale> {
  final String id;
  final String localNumber;
  final int occurredAt;
  final String subtotal;
  final String taxTotal;
  final String total;
  final String status;
  final bool fromThisDevice;
  final bool synced;
  final String? customerId;
  const LocalSale({
    required this.id,
    required this.localNumber,
    required this.occurredAt,
    required this.subtotal,
    required this.taxTotal,
    required this.total,
    required this.status,
    required this.fromThisDevice,
    required this.synced,
    this.customerId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['local_number'] = Variable<String>(localNumber);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['subtotal'] = Variable<String>(subtotal);
    map['tax_total'] = Variable<String>(taxTotal);
    map['total'] = Variable<String>(total);
    map['status'] = Variable<String>(status);
    map['from_this_device'] = Variable<bool>(fromThisDevice);
    map['synced'] = Variable<bool>(synced);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<String>(customerId);
    }
    return map;
  }

  LocalSalesCompanion toCompanion(bool nullToAbsent) {
    return LocalSalesCompanion(
      id: Value(id),
      localNumber: Value(localNumber),
      occurredAt: Value(occurredAt),
      subtotal: Value(subtotal),
      taxTotal: Value(taxTotal),
      total: Value(total),
      status: Value(status),
      fromThisDevice: Value(fromThisDevice),
      synced: Value(synced),
      customerId: customerId == null && nullToAbsent ? const Value.absent() : Value(customerId),
    );
  }

  factory LocalSale.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSale(
      id: serializer.fromJson<String>(json['id']),
      localNumber: serializer.fromJson<String>(json['localNumber']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      subtotal: serializer.fromJson<String>(json['subtotal']),
      taxTotal: serializer.fromJson<String>(json['taxTotal']),
      total: serializer.fromJson<String>(json['total']),
      status: serializer.fromJson<String>(json['status']),
      fromThisDevice: serializer.fromJson<bool>(json['fromThisDevice']),
      synced: serializer.fromJson<bool>(json['synced']),
      customerId: serializer.fromJson<String?>(json['customerId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'localNumber': serializer.toJson<String>(localNumber),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'subtotal': serializer.toJson<String>(subtotal),
      'taxTotal': serializer.toJson<String>(taxTotal),
      'total': serializer.toJson<String>(total),
      'status': serializer.toJson<String>(status),
      'fromThisDevice': serializer.toJson<bool>(fromThisDevice),
      'synced': serializer.toJson<bool>(synced),
      'customerId': serializer.toJson<String?>(customerId),
    };
  }

  LocalSale copyWith({
    String? id,
    String? localNumber,
    int? occurredAt,
    String? subtotal,
    String? taxTotal,
    String? total,
    String? status,
    bool? fromThisDevice,
    bool? synced,
    Value<String?> customerId = const Value.absent(),
  }) => LocalSale(
    id: id ?? this.id,
    localNumber: localNumber ?? this.localNumber,
    occurredAt: occurredAt ?? this.occurredAt,
    subtotal: subtotal ?? this.subtotal,
    taxTotal: taxTotal ?? this.taxTotal,
    total: total ?? this.total,
    status: status ?? this.status,
    fromThisDevice: fromThisDevice ?? this.fromThisDevice,
    synced: synced ?? this.synced,
    customerId: customerId.present ? customerId.value : this.customerId,
  );
  LocalSale copyWithCompanion(LocalSalesCompanion data) {
    return LocalSale(
      id: data.id.present ? data.id.value : this.id,
      localNumber: data.localNumber.present ? data.localNumber.value : this.localNumber,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      taxTotal: data.taxTotal.present ? data.taxTotal.value : this.taxTotal,
      total: data.total.present ? data.total.value : this.total,
      status: data.status.present ? data.status.value : this.status,
      fromThisDevice: data.fromThisDevice.present ? data.fromThisDevice.value : this.fromThisDevice,
      synced: data.synced.present ? data.synced.value : this.synced,
      customerId: data.customerId.present ? data.customerId.value : this.customerId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSale(')
          ..write('id: $id, ')
          ..write('localNumber: $localNumber, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('subtotal: $subtotal, ')
          ..write('taxTotal: $taxTotal, ')
          ..write('total: $total, ')
          ..write('status: $status, ')
          ..write('fromThisDevice: $fromThisDevice, ')
          ..write('synced: $synced, ')
          ..write('customerId: $customerId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    localNumber,
    occurredAt,
    subtotal,
    taxTotal,
    total,
    status,
    fromThisDevice,
    synced,
    customerId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSale &&
          other.id == this.id &&
          other.localNumber == this.localNumber &&
          other.occurredAt == this.occurredAt &&
          other.subtotal == this.subtotal &&
          other.taxTotal == this.taxTotal &&
          other.total == this.total &&
          other.status == this.status &&
          other.fromThisDevice == this.fromThisDevice &&
          other.synced == this.synced &&
          other.customerId == this.customerId);
}

class LocalSalesCompanion extends UpdateCompanion<LocalSale> {
  final Value<String> id;
  final Value<String> localNumber;
  final Value<int> occurredAt;
  final Value<String> subtotal;
  final Value<String> taxTotal;
  final Value<String> total;
  final Value<String> status;
  final Value<bool> fromThisDevice;
  final Value<bool> synced;
  final Value<String?> customerId;
  final Value<int> rowid;
  const LocalSalesCompanion({
    this.id = const Value.absent(),
    this.localNumber = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.taxTotal = const Value.absent(),
    this.total = const Value.absent(),
    this.status = const Value.absent(),
    this.fromThisDevice = const Value.absent(),
    this.synced = const Value.absent(),
    this.customerId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSalesCompanion.insert({
    required String id,
    required String localNumber,
    required int occurredAt,
    required String subtotal,
    required String taxTotal,
    required String total,
    this.status = const Value.absent(),
    this.fromThisDevice = const Value.absent(),
    this.synced = const Value.absent(),
    this.customerId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       localNumber = Value(localNumber),
       occurredAt = Value(occurredAt),
       subtotal = Value(subtotal),
       taxTotal = Value(taxTotal),
       total = Value(total);
  static Insertable<LocalSale> custom({
    Expression<String>? id,
    Expression<String>? localNumber,
    Expression<int>? occurredAt,
    Expression<String>? subtotal,
    Expression<String>? taxTotal,
    Expression<String>? total,
    Expression<String>? status,
    Expression<bool>? fromThisDevice,
    Expression<bool>? synced,
    Expression<String>? customerId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (localNumber != null) 'local_number': localNumber,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (subtotal != null) 'subtotal': subtotal,
      if (taxTotal != null) 'tax_total': taxTotal,
      if (total != null) 'total': total,
      if (status != null) 'status': status,
      if (fromThisDevice != null) 'from_this_device': fromThisDevice,
      if (synced != null) 'synced': synced,
      if (customerId != null) 'customer_id': customerId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSalesCompanion copyWith({
    Value<String>? id,
    Value<String>? localNumber,
    Value<int>? occurredAt,
    Value<String>? subtotal,
    Value<String>? taxTotal,
    Value<String>? total,
    Value<String>? status,
    Value<bool>? fromThisDevice,
    Value<bool>? synced,
    Value<String?>? customerId,
    Value<int>? rowid,
  }) {
    return LocalSalesCompanion(
      id: id ?? this.id,
      localNumber: localNumber ?? this.localNumber,
      occurredAt: occurredAt ?? this.occurredAt,
      subtotal: subtotal ?? this.subtotal,
      taxTotal: taxTotal ?? this.taxTotal,
      total: total ?? this.total,
      status: status ?? this.status,
      fromThisDevice: fromThisDevice ?? this.fromThisDevice,
      synced: synced ?? this.synced,
      customerId: customerId ?? this.customerId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (localNumber.present) {
      map['local_number'] = Variable<String>(localNumber.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<String>(subtotal.value);
    }
    if (taxTotal.present) {
      map['tax_total'] = Variable<String>(taxTotal.value);
    }
    if (total.present) {
      map['total'] = Variable<String>(total.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (fromThisDevice.present) {
      map['from_this_device'] = Variable<bool>(fromThisDevice.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSalesCompanion(')
          ..write('id: $id, ')
          ..write('localNumber: $localNumber, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('subtotal: $subtotal, ')
          ..write('taxTotal: $taxTotal, ')
          ..write('total: $total, ')
          ..write('status: $status, ')
          ..write('fromThisDevice: $fromThisDevice, ')
          ..write('synced: $synced, ')
          ..write('customerId: $customerId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSaleItemsTable extends LocalSaleItems with TableInfo<$LocalSaleItemsTable, LocalSaleItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSaleItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES local_sales (id)'),
  );
  static const VerificationMeta _lineNoMeta = const VerificationMeta('lineNo');
  @override
  late final GeneratedColumn<int> lineNo = GeneratedColumn<int>(
    'line_no',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _variantIdMeta = const VerificationMeta('variantId');
  @override
  late final GeneratedColumn<String> variantId = GeneratedColumn<String>(
    'variant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<String> quantity = GeneratedColumn<String>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitPriceMeta = const VerificationMeta('unitPrice');
  @override
  late final GeneratedColumn<String> unitPrice = GeneratedColumn<String>(
    'unit_price',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineTotalMeta = const VerificationMeta('lineTotal');
  @override
  late final GeneratedColumn<String> lineTotal = GeneratedColumn<String>(
    'line_total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    saleId,
    lineNo,
    variantId,
    description,
    quantity,
    unitPrice,
    lineTotal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_sale_items';
  @override
  VerificationContext validateIntegrity(Insertable<LocalSaleItem> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta, saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('line_no')) {
      context.handle(_lineNoMeta, lineNo.isAcceptableOrUnknown(data['line_no']!, _lineNoMeta));
    } else if (isInserting) {
      context.missing(_lineNoMeta);
    }
    if (data.containsKey('variant_id')) {
      context.handle(_variantIdMeta, variantId.isAcceptableOrUnknown(data['variant_id']!, _variantIdMeta));
    } else if (isInserting) {
      context.missing(_variantIdMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta, quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('unit_price')) {
      context.handle(_unitPriceMeta, unitPrice.isAcceptableOrUnknown(data['unit_price']!, _unitPriceMeta));
    } else if (isInserting) {
      context.missing(_unitPriceMeta);
    }
    if (data.containsKey('line_total')) {
      context.handle(_lineTotalMeta, lineTotal.isAcceptableOrUnknown(data['line_total']!, _lineTotalMeta));
    } else if (isInserting) {
      context.missing(_lineTotalMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSaleItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSaleItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      saleId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sale_id'])!,
      lineNo: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}line_no'])!,
      variantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_id'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      quantity: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}quantity'])!,
      unitPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_price'],
      )!,
      lineTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}line_total'],
      )!,
    );
  }

  @override
  $LocalSaleItemsTable createAlias(String alias) {
    return $LocalSaleItemsTable(attachedDatabase, alias);
  }
}

class LocalSaleItem extends DataClass implements Insertable<LocalSaleItem> {
  final String id;
  final String saleId;
  final int lineNo;
  final String variantId;
  final String description;
  final String quantity;
  final String unitPrice;
  final String lineTotal;
  const LocalSaleItem({
    required this.id,
    required this.saleId,
    required this.lineNo,
    required this.variantId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sale_id'] = Variable<String>(saleId);
    map['line_no'] = Variable<int>(lineNo);
    map['variant_id'] = Variable<String>(variantId);
    map['description'] = Variable<String>(description);
    map['quantity'] = Variable<String>(quantity);
    map['unit_price'] = Variable<String>(unitPrice);
    map['line_total'] = Variable<String>(lineTotal);
    return map;
  }

  LocalSaleItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalSaleItemsCompanion(
      id: Value(id),
      saleId: Value(saleId),
      lineNo: Value(lineNo),
      variantId: Value(variantId),
      description: Value(description),
      quantity: Value(quantity),
      unitPrice: Value(unitPrice),
      lineTotal: Value(lineTotal),
    );
  }

  factory LocalSaleItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSaleItem(
      id: serializer.fromJson<String>(json['id']),
      saleId: serializer.fromJson<String>(json['saleId']),
      lineNo: serializer.fromJson<int>(json['lineNo']),
      variantId: serializer.fromJson<String>(json['variantId']),
      description: serializer.fromJson<String>(json['description']),
      quantity: serializer.fromJson<String>(json['quantity']),
      unitPrice: serializer.fromJson<String>(json['unitPrice']),
      lineTotal: serializer.fromJson<String>(json['lineTotal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saleId': serializer.toJson<String>(saleId),
      'lineNo': serializer.toJson<int>(lineNo),
      'variantId': serializer.toJson<String>(variantId),
      'description': serializer.toJson<String>(description),
      'quantity': serializer.toJson<String>(quantity),
      'unitPrice': serializer.toJson<String>(unitPrice),
      'lineTotal': serializer.toJson<String>(lineTotal),
    };
  }

  LocalSaleItem copyWith({
    String? id,
    String? saleId,
    int? lineNo,
    String? variantId,
    String? description,
    String? quantity,
    String? unitPrice,
    String? lineTotal,
  }) => LocalSaleItem(
    id: id ?? this.id,
    saleId: saleId ?? this.saleId,
    lineNo: lineNo ?? this.lineNo,
    variantId: variantId ?? this.variantId,
    description: description ?? this.description,
    quantity: quantity ?? this.quantity,
    unitPrice: unitPrice ?? this.unitPrice,
    lineTotal: lineTotal ?? this.lineTotal,
  );
  LocalSaleItem copyWithCompanion(LocalSaleItemsCompanion data) {
    return LocalSaleItem(
      id: data.id.present ? data.id.value : this.id,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      lineNo: data.lineNo.present ? data.lineNo.value : this.lineNo,
      variantId: data.variantId.present ? data.variantId.value : this.variantId,
      description: data.description.present ? data.description.value : this.description,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      lineTotal: data.lineTotal.present ? data.lineTotal.value : this.lineTotal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSaleItem(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('lineNo: $lineNo, ')
          ..write('variantId: $variantId, ')
          ..write('description: $description, ')
          ..write('quantity: $quantity, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('lineTotal: $lineTotal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, saleId, lineNo, variantId, description, quantity, unitPrice, lineTotal);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSaleItem &&
          other.id == this.id &&
          other.saleId == this.saleId &&
          other.lineNo == this.lineNo &&
          other.variantId == this.variantId &&
          other.description == this.description &&
          other.quantity == this.quantity &&
          other.unitPrice == this.unitPrice &&
          other.lineTotal == this.lineTotal);
}

class LocalSaleItemsCompanion extends UpdateCompanion<LocalSaleItem> {
  final Value<String> id;
  final Value<String> saleId;
  final Value<int> lineNo;
  final Value<String> variantId;
  final Value<String> description;
  final Value<String> quantity;
  final Value<String> unitPrice;
  final Value<String> lineTotal;
  final Value<int> rowid;
  const LocalSaleItemsCompanion({
    this.id = const Value.absent(),
    this.saleId = const Value.absent(),
    this.lineNo = const Value.absent(),
    this.variantId = const Value.absent(),
    this.description = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.lineTotal = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSaleItemsCompanion.insert({
    required String id,
    required String saleId,
    required int lineNo,
    required String variantId,
    required String description,
    required String quantity,
    required String unitPrice,
    required String lineTotal,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       saleId = Value(saleId),
       lineNo = Value(lineNo),
       variantId = Value(variantId),
       description = Value(description),
       quantity = Value(quantity),
       unitPrice = Value(unitPrice),
       lineTotal = Value(lineTotal);
  static Insertable<LocalSaleItem> custom({
    Expression<String>? id,
    Expression<String>? saleId,
    Expression<int>? lineNo,
    Expression<String>? variantId,
    Expression<String>? description,
    Expression<String>? quantity,
    Expression<String>? unitPrice,
    Expression<String>? lineTotal,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (saleId != null) 'sale_id': saleId,
      if (lineNo != null) 'line_no': lineNo,
      if (variantId != null) 'variant_id': variantId,
      if (description != null) 'description': description,
      if (quantity != null) 'quantity': quantity,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (lineTotal != null) 'line_total': lineTotal,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSaleItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? saleId,
    Value<int>? lineNo,
    Value<String>? variantId,
    Value<String>? description,
    Value<String>? quantity,
    Value<String>? unitPrice,
    Value<String>? lineTotal,
    Value<int>? rowid,
  }) {
    return LocalSaleItemsCompanion(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      lineNo: lineNo ?? this.lineNo,
      variantId: variantId ?? this.variantId,
      description: description ?? this.description,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      lineTotal: lineTotal ?? this.lineTotal,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (lineNo.present) {
      map['line_no'] = Variable<int>(lineNo.value);
    }
    if (variantId.present) {
      map['variant_id'] = Variable<String>(variantId.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<String>(quantity.value);
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<String>(unitPrice.value);
    }
    if (lineTotal.present) {
      map['line_total'] = Variable<String>(lineTotal.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSaleItemsCompanion(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('lineNo: $lineNo, ')
          ..write('variantId: $variantId, ')
          ..write('description: $description, ')
          ..write('quantity: $quantity, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('lineTotal: $lineTotal, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPaymentsTable extends LocalPayments with TableInfo<$LocalPaymentsTable, LocalPayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _saleIdMeta = const VerificationMeta('saleId');
  @override
  late final GeneratedColumn<String> saleId = GeneratedColumn<String>(
    'sale_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES local_sales (id)'),
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tenderedMeta = const VerificationMeta('tendered');
  @override
  late final GeneratedColumn<String> tendered = GeneratedColumn<String>(
    'tendered',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta('reference');
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, saleId, method, amount, tendered, reference];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_payments';
  @override
  VerificationContext validateIntegrity(Insertable<LocalPayment> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sale_id')) {
      context.handle(_saleIdMeta, saleId.isAcceptableOrUnknown(data['sale_id']!, _saleIdMeta));
    } else if (isInserting) {
      context.missing(_saleIdMeta);
    }
    if (data.containsKey('method')) {
      context.handle(_methodMeta, method.isAcceptableOrUnknown(data['method']!, _methodMeta));
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('tendered')) {
      context.handle(_tenderedMeta, tendered.isAcceptableOrUnknown(data['tendered']!, _tenderedMeta));
    }
    if (data.containsKey('reference')) {
      context.handle(_referenceMeta, reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPayment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPayment(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      saleId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sale_id'])!,
      method: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}method'])!,
      amount: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      tendered: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}tendered']),
      reference: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}reference']),
    );
  }

  @override
  $LocalPaymentsTable createAlias(String alias) {
    return $LocalPaymentsTable(attachedDatabase, alias);
  }
}

class LocalPayment extends DataClass implements Insertable<LocalPayment> {
  final String id;
  final String saleId;
  final String method;
  final String amount;
  final String? tendered;
  final String? reference;
  const LocalPayment({
    required this.id,
    required this.saleId,
    required this.method,
    required this.amount,
    this.tendered,
    this.reference,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sale_id'] = Variable<String>(saleId);
    map['method'] = Variable<String>(method);
    map['amount'] = Variable<String>(amount);
    if (!nullToAbsent || tendered != null) {
      map['tendered'] = Variable<String>(tendered);
    }
    if (!nullToAbsent || reference != null) {
      map['reference'] = Variable<String>(reference);
    }
    return map;
  }

  LocalPaymentsCompanion toCompanion(bool nullToAbsent) {
    return LocalPaymentsCompanion(
      id: Value(id),
      saleId: Value(saleId),
      method: Value(method),
      amount: Value(amount),
      tendered: tendered == null && nullToAbsent ? const Value.absent() : Value(tendered),
      reference: reference == null && nullToAbsent ? const Value.absent() : Value(reference),
    );
  }

  factory LocalPayment.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPayment(
      id: serializer.fromJson<String>(json['id']),
      saleId: serializer.fromJson<String>(json['saleId']),
      method: serializer.fromJson<String>(json['method']),
      amount: serializer.fromJson<String>(json['amount']),
      tendered: serializer.fromJson<String?>(json['tendered']),
      reference: serializer.fromJson<String?>(json['reference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'saleId': serializer.toJson<String>(saleId),
      'method': serializer.toJson<String>(method),
      'amount': serializer.toJson<String>(amount),
      'tendered': serializer.toJson<String?>(tendered),
      'reference': serializer.toJson<String?>(reference),
    };
  }

  LocalPayment copyWith({
    String? id,
    String? saleId,
    String? method,
    String? amount,
    Value<String?> tendered = const Value.absent(),
    Value<String?> reference = const Value.absent(),
  }) => LocalPayment(
    id: id ?? this.id,
    saleId: saleId ?? this.saleId,
    method: method ?? this.method,
    amount: amount ?? this.amount,
    tendered: tendered.present ? tendered.value : this.tendered,
    reference: reference.present ? reference.value : this.reference,
  );
  LocalPayment copyWithCompanion(LocalPaymentsCompanion data) {
    return LocalPayment(
      id: data.id.present ? data.id.value : this.id,
      saleId: data.saleId.present ? data.saleId.value : this.saleId,
      method: data.method.present ? data.method.value : this.method,
      amount: data.amount.present ? data.amount.value : this.amount,
      tendered: data.tendered.present ? data.tendered.value : this.tendered,
      reference: data.reference.present ? data.reference.value : this.reference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPayment(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('method: $method, ')
          ..write('amount: $amount, ')
          ..write('tendered: $tendered, ')
          ..write('reference: $reference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, saleId, method, amount, tendered, reference);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPayment &&
          other.id == this.id &&
          other.saleId == this.saleId &&
          other.method == this.method &&
          other.amount == this.amount &&
          other.tendered == this.tendered &&
          other.reference == this.reference);
}

class LocalPaymentsCompanion extends UpdateCompanion<LocalPayment> {
  final Value<String> id;
  final Value<String> saleId;
  final Value<String> method;
  final Value<String> amount;
  final Value<String?> tendered;
  final Value<String?> reference;
  final Value<int> rowid;
  const LocalPaymentsCompanion({
    this.id = const Value.absent(),
    this.saleId = const Value.absent(),
    this.method = const Value.absent(),
    this.amount = const Value.absent(),
    this.tendered = const Value.absent(),
    this.reference = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPaymentsCompanion.insert({
    required String id,
    required String saleId,
    required String method,
    required String amount,
    this.tendered = const Value.absent(),
    this.reference = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       saleId = Value(saleId),
       method = Value(method),
       amount = Value(amount);
  static Insertable<LocalPayment> custom({
    Expression<String>? id,
    Expression<String>? saleId,
    Expression<String>? method,
    Expression<String>? amount,
    Expression<String>? tendered,
    Expression<String>? reference,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (saleId != null) 'sale_id': saleId,
      if (method != null) 'method': method,
      if (amount != null) 'amount': amount,
      if (tendered != null) 'tendered': tendered,
      if (reference != null) 'reference': reference,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? saleId,
    Value<String>? method,
    Value<String>? amount,
    Value<String?>? tendered,
    Value<String?>? reference,
    Value<int>? rowid,
  }) {
    return LocalPaymentsCompanion(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      tendered: tendered ?? this.tendered,
      reference: reference ?? this.reference,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (saleId.present) {
      map['sale_id'] = Variable<String>(saleId.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (tendered.present) {
      map['tendered'] = Variable<String>(tendered.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('saleId: $saleId, ')
          ..write('method: $method, ')
          ..write('amount: $amount, ')
          ..write('tendered: $tendered, ')
          ..write('reference: $reference, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalCustomersTable extends LocalCustomers with TableInfo<$LocalCustomersTable, LocalCustomer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalCustomersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _docTypeMeta = const VerificationMeta('docType');
  @override
  late final GeneratedColumn<String> docType = GeneratedColumn<String>(
    'doc_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('NONE'),
  );
  static const VerificationMeta _docNumberMeta = const VerificationMeta('docNumber');
  @override
  late final GeneratedColumn<String> docNumber = GeneratedColumn<String>(
    'doc_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceMeta = const VerificationMeta('balance');
  @override
  late final GeneratedColumn<String> balance = GeneratedColumn<String>(
    'balance',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('0.00'),
  );
  static const VerificationMeta _confirmedMeta = const VerificationMeta('confirmed');
  @override
  late final GeneratedColumn<bool> confirmed = GeneratedColumn<bool>(
    'confirmed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("confirmed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, docType, docNumber, phone, balance, confirmed, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_customers';
  @override
  VerificationContext validateIntegrity(Insertable<LocalCustomer> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('doc_type')) {
      context.handle(_docTypeMeta, docType.isAcceptableOrUnknown(data['doc_type']!, _docTypeMeta));
    }
    if (data.containsKey('doc_number')) {
      context.handle(_docNumberMeta, docNumber.isAcceptableOrUnknown(data['doc_number']!, _docNumberMeta));
    }
    if (data.containsKey('phone')) {
      context.handle(_phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('balance')) {
      context.handle(_balanceMeta, balance.isAcceptableOrUnknown(data['balance']!, _balanceMeta));
    }
    if (data.containsKey('confirmed')) {
      context.handle(_confirmedMeta, confirmed.isAcceptableOrUnknown(data['confirmed']!, _confirmedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCustomer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCustomer(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      docType: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}doc_type'])!,
      docNumber: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}doc_number']),
      phone: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phone']),
      balance: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}balance'])!,
      confirmed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}confirmed'])!,
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $LocalCustomersTable createAlias(String alias) {
    return $LocalCustomersTable(attachedDatabase, alias);
  }
}

class LocalCustomer extends DataClass implements Insertable<LocalCustomer> {
  final String id;
  final String name;
  final String docType;
  final String? docNumber;
  final String? phone;
  final String balance;
  final bool confirmed;
  final int updatedAt;
  const LocalCustomer({
    required this.id,
    required this.name,
    required this.docType,
    this.docNumber,
    this.phone,
    required this.balance,
    required this.confirmed,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['doc_type'] = Variable<String>(docType);
    if (!nullToAbsent || docNumber != null) {
      map['doc_number'] = Variable<String>(docNumber);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    map['balance'] = Variable<String>(balance);
    map['confirmed'] = Variable<bool>(confirmed);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  LocalCustomersCompanion toCompanion(bool nullToAbsent) {
    return LocalCustomersCompanion(
      id: Value(id),
      name: Value(name),
      docType: Value(docType),
      docNumber: docNumber == null && nullToAbsent ? const Value.absent() : Value(docNumber),
      phone: phone == null && nullToAbsent ? const Value.absent() : Value(phone),
      balance: Value(balance),
      confirmed: Value(confirmed),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalCustomer.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCustomer(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      docType: serializer.fromJson<String>(json['docType']),
      docNumber: serializer.fromJson<String?>(json['docNumber']),
      phone: serializer.fromJson<String?>(json['phone']),
      balance: serializer.fromJson<String>(json['balance']),
      confirmed: serializer.fromJson<bool>(json['confirmed']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'docType': serializer.toJson<String>(docType),
      'docNumber': serializer.toJson<String?>(docNumber),
      'phone': serializer.toJson<String?>(phone),
      'balance': serializer.toJson<String>(balance),
      'confirmed': serializer.toJson<bool>(confirmed),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  LocalCustomer copyWith({
    String? id,
    String? name,
    String? docType,
    Value<String?> docNumber = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    String? balance,
    bool? confirmed,
    int? updatedAt,
  }) => LocalCustomer(
    id: id ?? this.id,
    name: name ?? this.name,
    docType: docType ?? this.docType,
    docNumber: docNumber.present ? docNumber.value : this.docNumber,
    phone: phone.present ? phone.value : this.phone,
    balance: balance ?? this.balance,
    confirmed: confirmed ?? this.confirmed,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalCustomer copyWithCompanion(LocalCustomersCompanion data) {
    return LocalCustomer(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      docType: data.docType.present ? data.docType.value : this.docType,
      docNumber: data.docNumber.present ? data.docNumber.value : this.docNumber,
      phone: data.phone.present ? data.phone.value : this.phone,
      balance: data.balance.present ? data.balance.value : this.balance,
      confirmed: data.confirmed.present ? data.confirmed.value : this.confirmed,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomer(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('docType: $docType, ')
          ..write('docNumber: $docNumber, ')
          ..write('phone: $phone, ')
          ..write('balance: $balance, ')
          ..write('confirmed: $confirmed, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, docType, docNumber, phone, balance, confirmed, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCustomer &&
          other.id == this.id &&
          other.name == this.name &&
          other.docType == this.docType &&
          other.docNumber == this.docNumber &&
          other.phone == this.phone &&
          other.balance == this.balance &&
          other.confirmed == this.confirmed &&
          other.updatedAt == this.updatedAt);
}

class LocalCustomersCompanion extends UpdateCompanion<LocalCustomer> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> docType;
  final Value<String?> docNumber;
  final Value<String?> phone;
  final Value<String> balance;
  final Value<bool> confirmed;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const LocalCustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.docType = const Value.absent(),
    this.docNumber = const Value.absent(),
    this.phone = const Value.absent(),
    this.balance = const Value.absent(),
    this.confirmed = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCustomersCompanion.insert({
    required String id,
    required String name,
    this.docType = const Value.absent(),
    this.docNumber = const Value.absent(),
    this.phone = const Value.absent(),
    this.balance = const Value.absent(),
    this.confirmed = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<LocalCustomer> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? docType,
    Expression<String>? docNumber,
    Expression<String>? phone,
    Expression<String>? balance,
    Expression<bool>? confirmed,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (docType != null) 'doc_type': docType,
      if (docNumber != null) 'doc_number': docNumber,
      if (phone != null) 'phone': phone,
      if (balance != null) 'balance': balance,
      if (confirmed != null) 'confirmed': confirmed,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCustomersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? docType,
    Value<String?>? docNumber,
    Value<String?>? phone,
    Value<String>? balance,
    Value<bool>? confirmed,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalCustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      docType: docType ?? this.docType,
      docNumber: docNumber ?? this.docNumber,
      phone: phone ?? this.phone,
      balance: balance ?? this.balance,
      confirmed: confirmed ?? this.confirmed,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (docType.present) {
      map['doc_type'] = Variable<String>(docType.value);
    }
    if (docNumber.present) {
      map['doc_number'] = Variable<String>(docNumber.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (balance.present) {
      map['balance'] = Variable<String>(balance.value);
    }
    if (confirmed.present) {
      map['confirmed'] = Variable<bool>(confirmed.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('docType: $docType, ')
          ..write('docNumber: $docNumber, ')
          ..write('phone: $phone, ')
          ..write('balance: $balance, ')
          ..write('confirmed: $confirmed, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAccountPaymentsTable extends LocalAccountPayments
    with TableInfo<$LocalAccountPaymentsTable, LocalAccountPayment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAccountPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta('customerId');
  @override
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('confirmed'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, customerId, method, amount, occurredAt, status];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_account_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAccountPayment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('method')) {
      context.handle(_methodMeta, method.isAcceptableOrUnknown(data['method']!, _methodMeta));
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAccountPayment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAccountPayment(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      method: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}method'])!,
      amount: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $LocalAccountPaymentsTable createAlias(String alias) {
    return $LocalAccountPaymentsTable(attachedDatabase, alias);
  }
}

class LocalAccountPayment extends DataClass implements Insertable<LocalAccountPayment> {
  final String id;
  final String customerId;
  final String method;
  final String amount;
  final int occurredAt;
  final String status;
  const LocalAccountPayment({
    required this.id,
    required this.customerId,
    required this.method,
    required this.amount,
    required this.occurredAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['customer_id'] = Variable<String>(customerId);
    map['method'] = Variable<String>(method);
    map['amount'] = Variable<String>(amount);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  LocalAccountPaymentsCompanion toCompanion(bool nullToAbsent) {
    return LocalAccountPaymentsCompanion(
      id: Value(id),
      customerId: Value(customerId),
      method: Value(method),
      amount: Value(amount),
      occurredAt: Value(occurredAt),
      status: Value(status),
    );
  }

  factory LocalAccountPayment.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAccountPayment(
      id: serializer.fromJson<String>(json['id']),
      customerId: serializer.fromJson<String>(json['customerId']),
      method: serializer.fromJson<String>(json['method']),
      amount: serializer.fromJson<String>(json['amount']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'customerId': serializer.toJson<String>(customerId),
      'method': serializer.toJson<String>(method),
      'amount': serializer.toJson<String>(amount),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'status': serializer.toJson<String>(status),
    };
  }

  LocalAccountPayment copyWith({
    String? id,
    String? customerId,
    String? method,
    String? amount,
    int? occurredAt,
    String? status,
  }) => LocalAccountPayment(
    id: id ?? this.id,
    customerId: customerId ?? this.customerId,
    method: method ?? this.method,
    amount: amount ?? this.amount,
    occurredAt: occurredAt ?? this.occurredAt,
    status: status ?? this.status,
  );
  LocalAccountPayment copyWithCompanion(LocalAccountPaymentsCompanion data) {
    return LocalAccountPayment(
      id: data.id.present ? data.id.value : this.id,
      customerId: data.customerId.present ? data.customerId.value : this.customerId,
      method: data.method.present ? data.method.value : this.method,
      amount: data.amount.present ? data.amount.value : this.amount,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAccountPayment(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('method: $method, ')
          ..write('amount: $amount, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, customerId, method, amount, occurredAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAccountPayment &&
          other.id == this.id &&
          other.customerId == this.customerId &&
          other.method == this.method &&
          other.amount == this.amount &&
          other.occurredAt == this.occurredAt &&
          other.status == this.status);
}

class LocalAccountPaymentsCompanion extends UpdateCompanion<LocalAccountPayment> {
  final Value<String> id;
  final Value<String> customerId;
  final Value<String> method;
  final Value<String> amount;
  final Value<int> occurredAt;
  final Value<String> status;
  final Value<int> rowid;
  const LocalAccountPaymentsCompanion({
    this.id = const Value.absent(),
    this.customerId = const Value.absent(),
    this.method = const Value.absent(),
    this.amount = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAccountPaymentsCompanion.insert({
    required String id,
    required String customerId,
    required String method,
    required String amount,
    required int occurredAt,
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       customerId = Value(customerId),
       method = Value(method),
       amount = Value(amount),
       occurredAt = Value(occurredAt);
  static Insertable<LocalAccountPayment> custom({
    Expression<String>? id,
    Expression<String>? customerId,
    Expression<String>? method,
    Expression<String>? amount,
    Expression<int>? occurredAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (customerId != null) 'customer_id': customerId,
      if (method != null) 'method': method,
      if (amount != null) 'amount': amount,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAccountPaymentsCompanion copyWith({
    Value<String>? id,
    Value<String>? customerId,
    Value<String>? method,
    Value<String>? amount,
    Value<int>? occurredAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return LocalAccountPaymentsCompanion(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      method: method ?? this.method,
      amount: amount ?? this.amount,
      occurredAt: occurredAt ?? this.occurredAt,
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
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAccountPaymentsCompanion(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('method: $method, ')
          ..write('amount: $amount, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalCashSessionsTable extends LocalCashSessions
    with TableInfo<$LocalCashSessionsTable, LocalCashSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalCashSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta('openedAt');
  @override
  late final GeneratedColumn<int> openedAt = GeneratedColumn<int>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openingAmountMeta = const VerificationMeta('openingAmount');
  @override
  late final GeneratedColumn<String> openingAmount = GeneratedColumn<String>(
    'opening_amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta('closedAt');
  @override
  late final GeneratedColumn<int> closedAt = GeneratedColumn<int>(
    'closed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expectedCashMeta = const VerificationMeta('expectedCash');
  @override
  late final GeneratedColumn<String> expectedCash = GeneratedColumn<String>(
    'expected_cash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countedCashMeta = const VerificationMeta('countedCash');
  @override
  late final GeneratedColumn<String> countedCash = GeneratedColumn<String>(
    'counted_cash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromThisDeviceMeta = const VerificationMeta('fromThisDevice');
  @override
  late final GeneratedColumn<bool> fromThisDevice = GeneratedColumn<bool>(
    'from_this_device',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("from_this_device" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    status,
    openedAt,
    openingAmount,
    closedAt,
    expectedCash,
    countedCash,
    fromThisDevice,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_cash_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<LocalCashSession> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('opened_at')) {
      context.handle(_openedAtMeta, openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta));
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    if (data.containsKey('opening_amount')) {
      context.handle(
        _openingAmountMeta,
        openingAmount.isAcceptableOrUnknown(data['opening_amount']!, _openingAmountMeta),
      );
    } else if (isInserting) {
      context.missing(_openingAmountMeta);
    }
    if (data.containsKey('closed_at')) {
      context.handle(_closedAtMeta, closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta));
    }
    if (data.containsKey('expected_cash')) {
      context.handle(
        _expectedCashMeta,
        expectedCash.isAcceptableOrUnknown(data['expected_cash']!, _expectedCashMeta),
      );
    }
    if (data.containsKey('counted_cash')) {
      context.handle(
        _countedCashMeta,
        countedCash.isAcceptableOrUnknown(data['counted_cash']!, _countedCashMeta),
      );
    }
    if (data.containsKey('from_this_device')) {
      context.handle(
        _fromThisDeviceMeta,
        fromThisDevice.isAcceptableOrUnknown(data['from_this_device']!, _fromThisDeviceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCashSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCashSession(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      openedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}opened_at'])!,
      openingAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opening_amount'],
      )!,
      closedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}closed_at']),
      expectedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expected_cash'],
      ),
      countedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counted_cash'],
      ),
      fromThisDevice: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}from_this_device'],
      )!,
    );
  }

  @override
  $LocalCashSessionsTable createAlias(String alias) {
    return $LocalCashSessionsTable(attachedDatabase, alias);
  }
}

class LocalCashSession extends DataClass implements Insertable<LocalCashSession> {
  final String id;
  final String status;
  final int openedAt;
  final String openingAmount;
  final int? closedAt;
  final String? expectedCash;
  final String? countedCash;
  final bool fromThisDevice;
  const LocalCashSession({
    required this.id,
    required this.status,
    required this.openedAt,
    required this.openingAmount,
    this.closedAt,
    this.expectedCash,
    this.countedCash,
    required this.fromThisDevice,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['status'] = Variable<String>(status);
    map['opened_at'] = Variable<int>(openedAt);
    map['opening_amount'] = Variable<String>(openingAmount);
    if (!nullToAbsent || closedAt != null) {
      map['closed_at'] = Variable<int>(closedAt);
    }
    if (!nullToAbsent || expectedCash != null) {
      map['expected_cash'] = Variable<String>(expectedCash);
    }
    if (!nullToAbsent || countedCash != null) {
      map['counted_cash'] = Variable<String>(countedCash);
    }
    map['from_this_device'] = Variable<bool>(fromThisDevice);
    return map;
  }

  LocalCashSessionsCompanion toCompanion(bool nullToAbsent) {
    return LocalCashSessionsCompanion(
      id: Value(id),
      status: Value(status),
      openedAt: Value(openedAt),
      openingAmount: Value(openingAmount),
      closedAt: closedAt == null && nullToAbsent ? const Value.absent() : Value(closedAt),
      expectedCash: expectedCash == null && nullToAbsent ? const Value.absent() : Value(expectedCash),
      countedCash: countedCash == null && nullToAbsent ? const Value.absent() : Value(countedCash),
      fromThisDevice: Value(fromThisDevice),
    );
  }

  factory LocalCashSession.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCashSession(
      id: serializer.fromJson<String>(json['id']),
      status: serializer.fromJson<String>(json['status']),
      openedAt: serializer.fromJson<int>(json['openedAt']),
      openingAmount: serializer.fromJson<String>(json['openingAmount']),
      closedAt: serializer.fromJson<int?>(json['closedAt']),
      expectedCash: serializer.fromJson<String?>(json['expectedCash']),
      countedCash: serializer.fromJson<String?>(json['countedCash']),
      fromThisDevice: serializer.fromJson<bool>(json['fromThisDevice']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'status': serializer.toJson<String>(status),
      'openedAt': serializer.toJson<int>(openedAt),
      'openingAmount': serializer.toJson<String>(openingAmount),
      'closedAt': serializer.toJson<int?>(closedAt),
      'expectedCash': serializer.toJson<String?>(expectedCash),
      'countedCash': serializer.toJson<String?>(countedCash),
      'fromThisDevice': serializer.toJson<bool>(fromThisDevice),
    };
  }

  LocalCashSession copyWith({
    String? id,
    String? status,
    int? openedAt,
    String? openingAmount,
    Value<int?> closedAt = const Value.absent(),
    Value<String?> expectedCash = const Value.absent(),
    Value<String?> countedCash = const Value.absent(),
    bool? fromThisDevice,
  }) => LocalCashSession(
    id: id ?? this.id,
    status: status ?? this.status,
    openedAt: openedAt ?? this.openedAt,
    openingAmount: openingAmount ?? this.openingAmount,
    closedAt: closedAt.present ? closedAt.value : this.closedAt,
    expectedCash: expectedCash.present ? expectedCash.value : this.expectedCash,
    countedCash: countedCash.present ? countedCash.value : this.countedCash,
    fromThisDevice: fromThisDevice ?? this.fromThisDevice,
  );
  LocalCashSession copyWithCompanion(LocalCashSessionsCompanion data) {
    return LocalCashSession(
      id: data.id.present ? data.id.value : this.id,
      status: data.status.present ? data.status.value : this.status,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      openingAmount: data.openingAmount.present ? data.openingAmount.value : this.openingAmount,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      expectedCash: data.expectedCash.present ? data.expectedCash.value : this.expectedCash,
      countedCash: data.countedCash.present ? data.countedCash.value : this.countedCash,
      fromThisDevice: data.fromThisDevice.present ? data.fromThisDevice.value : this.fromThisDevice,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCashSession(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('openedAt: $openedAt, ')
          ..write('openingAmount: $openingAmount, ')
          ..write('closedAt: $closedAt, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('countedCash: $countedCash, ')
          ..write('fromThisDevice: $fromThisDevice')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, status, openedAt, openingAmount, closedAt, expectedCash, countedCash, fromThisDevice);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCashSession &&
          other.id == this.id &&
          other.status == this.status &&
          other.openedAt == this.openedAt &&
          other.openingAmount == this.openingAmount &&
          other.closedAt == this.closedAt &&
          other.expectedCash == this.expectedCash &&
          other.countedCash == this.countedCash &&
          other.fromThisDevice == this.fromThisDevice);
}

class LocalCashSessionsCompanion extends UpdateCompanion<LocalCashSession> {
  final Value<String> id;
  final Value<String> status;
  final Value<int> openedAt;
  final Value<String> openingAmount;
  final Value<int?> closedAt;
  final Value<String?> expectedCash;
  final Value<String?> countedCash;
  final Value<bool> fromThisDevice;
  final Value<int> rowid;
  const LocalCashSessionsCompanion({
    this.id = const Value.absent(),
    this.status = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.openingAmount = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.countedCash = const Value.absent(),
    this.fromThisDevice = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCashSessionsCompanion.insert({
    required String id,
    this.status = const Value.absent(),
    required int openedAt,
    required String openingAmount,
    this.closedAt = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.countedCash = const Value.absent(),
    this.fromThisDevice = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       openedAt = Value(openedAt),
       openingAmount = Value(openingAmount);
  static Insertable<LocalCashSession> custom({
    Expression<String>? id,
    Expression<String>? status,
    Expression<int>? openedAt,
    Expression<String>? openingAmount,
    Expression<int>? closedAt,
    Expression<String>? expectedCash,
    Expression<String>? countedCash,
    Expression<bool>? fromThisDevice,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (status != null) 'status': status,
      if (openedAt != null) 'opened_at': openedAt,
      if (openingAmount != null) 'opening_amount': openingAmount,
      if (closedAt != null) 'closed_at': closedAt,
      if (expectedCash != null) 'expected_cash': expectedCash,
      if (countedCash != null) 'counted_cash': countedCash,
      if (fromThisDevice != null) 'from_this_device': fromThisDevice,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCashSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? status,
    Value<int>? openedAt,
    Value<String>? openingAmount,
    Value<int?>? closedAt,
    Value<String?>? expectedCash,
    Value<String?>? countedCash,
    Value<bool>? fromThisDevice,
    Value<int>? rowid,
  }) {
    return LocalCashSessionsCompanion(
      id: id ?? this.id,
      status: status ?? this.status,
      openedAt: openedAt ?? this.openedAt,
      openingAmount: openingAmount ?? this.openingAmount,
      closedAt: closedAt ?? this.closedAt,
      expectedCash: expectedCash ?? this.expectedCash,
      countedCash: countedCash ?? this.countedCash,
      fromThisDevice: fromThisDevice ?? this.fromThisDevice,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(openedAt.value);
    }
    if (openingAmount.present) {
      map['opening_amount'] = Variable<String>(openingAmount.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<int>(closedAt.value);
    }
    if (expectedCash.present) {
      map['expected_cash'] = Variable<String>(expectedCash.value);
    }
    if (countedCash.present) {
      map['counted_cash'] = Variable<String>(countedCash.value);
    }
    if (fromThisDevice.present) {
      map['from_this_device'] = Variable<bool>(fromThisDevice.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCashSessionsCompanion(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('openedAt: $openedAt, ')
          ..write('openingAmount: $openingAmount, ')
          ..write('closedAt: $closedAt, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('countedCash: $countedCash, ')
          ..write('fromThisDevice: $fromThisDevice, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPurchasesTable extends LocalPurchases with TableInfo<$LocalPurchasesTable, LocalPurchase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPurchasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<String> total = GeneratedColumn<String>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentStatusMeta = const VerificationMeta('paymentStatus');
  @override
  late final GeneratedColumn<String> paymentStatus = GeneratedColumn<String>(
    'payment_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('received'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, occurredAt, total, paymentStatus, paymentMethod, status];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_purchases';
  @override
  VerificationContext validateIntegrity(Insertable<LocalPurchase> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('total')) {
      context.handle(_totalMeta, total.isAcceptableOrUnknown(data['total']!, _totalMeta));
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('payment_status')) {
      context.handle(
        _paymentStatusMeta,
        paymentStatus.isAcceptableOrUnknown(data['payment_status']!, _paymentStatusMeta),
      );
    } else if (isInserting) {
      context.missing(_paymentStatusMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(data['payment_method']!, _paymentMethodMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPurchase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPurchase(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      total: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}total'])!,
      paymentStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_status'],
      )!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      ),
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $LocalPurchasesTable createAlias(String alias) {
    return $LocalPurchasesTable(attachedDatabase, alias);
  }
}

class LocalPurchase extends DataClass implements Insertable<LocalPurchase> {
  final String id;
  final int occurredAt;
  final String total;
  final String paymentStatus;
  final String? paymentMethod;
  final String status;
  const LocalPurchase({
    required this.id,
    required this.occurredAt,
    required this.total,
    required this.paymentStatus,
    this.paymentMethod,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['total'] = Variable<String>(total);
    map['payment_status'] = Variable<String>(paymentStatus);
    if (!nullToAbsent || paymentMethod != null) {
      map['payment_method'] = Variable<String>(paymentMethod);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  LocalPurchasesCompanion toCompanion(bool nullToAbsent) {
    return LocalPurchasesCompanion(
      id: Value(id),
      occurredAt: Value(occurredAt),
      total: Value(total),
      paymentStatus: Value(paymentStatus),
      paymentMethod: paymentMethod == null && nullToAbsent ? const Value.absent() : Value(paymentMethod),
      status: Value(status),
    );
  }

  factory LocalPurchase.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPurchase(
      id: serializer.fromJson<String>(json['id']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      total: serializer.fromJson<String>(json['total']),
      paymentStatus: serializer.fromJson<String>(json['paymentStatus']),
      paymentMethod: serializer.fromJson<String?>(json['paymentMethod']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'total': serializer.toJson<String>(total),
      'paymentStatus': serializer.toJson<String>(paymentStatus),
      'paymentMethod': serializer.toJson<String?>(paymentMethod),
      'status': serializer.toJson<String>(status),
    };
  }

  LocalPurchase copyWith({
    String? id,
    int? occurredAt,
    String? total,
    String? paymentStatus,
    Value<String?> paymentMethod = const Value.absent(),
    String? status,
  }) => LocalPurchase(
    id: id ?? this.id,
    occurredAt: occurredAt ?? this.occurredAt,
    total: total ?? this.total,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    paymentMethod: paymentMethod.present ? paymentMethod.value : this.paymentMethod,
    status: status ?? this.status,
  );
  LocalPurchase copyWithCompanion(LocalPurchasesCompanion data) {
    return LocalPurchase(
      id: data.id.present ? data.id.value : this.id,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      total: data.total.present ? data.total.value : this.total,
      paymentStatus: data.paymentStatus.present ? data.paymentStatus.value : this.paymentStatus,
      paymentMethod: data.paymentMethod.present ? data.paymentMethod.value : this.paymentMethod,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPurchase(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('total: $total, ')
          ..write('paymentStatus: $paymentStatus, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, occurredAt, total, paymentStatus, paymentMethod, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPurchase &&
          other.id == this.id &&
          other.occurredAt == this.occurredAt &&
          other.total == this.total &&
          other.paymentStatus == this.paymentStatus &&
          other.paymentMethod == this.paymentMethod &&
          other.status == this.status);
}

class LocalPurchasesCompanion extends UpdateCompanion<LocalPurchase> {
  final Value<String> id;
  final Value<int> occurredAt;
  final Value<String> total;
  final Value<String> paymentStatus;
  final Value<String?> paymentMethod;
  final Value<String> status;
  final Value<int> rowid;
  const LocalPurchasesCompanion({
    this.id = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.total = const Value.absent(),
    this.paymentStatus = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPurchasesCompanion.insert({
    required String id,
    required int occurredAt,
    required String total,
    required String paymentStatus,
    this.paymentMethod = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       occurredAt = Value(occurredAt),
       total = Value(total),
       paymentStatus = Value(paymentStatus);
  static Insertable<LocalPurchase> custom({
    Expression<String>? id,
    Expression<int>? occurredAt,
    Expression<String>? total,
    Expression<String>? paymentStatus,
    Expression<String>? paymentMethod,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (total != null) 'total': total,
      if (paymentStatus != null) 'payment_status': paymentStatus,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPurchasesCompanion copyWith({
    Value<String>? id,
    Value<int>? occurredAt,
    Value<String>? total,
    Value<String>? paymentStatus,
    Value<String?>? paymentMethod,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return LocalPurchasesCompanion(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      total: total ?? this.total,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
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
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (total.present) {
      map['total'] = Variable<String>(total.value);
    }
    if (paymentStatus.present) {
      map['payment_status'] = Variable<String>(paymentStatus.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPurchasesCompanion(')
          ..write('id: $id, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('total: $total, ')
          ..write('paymentStatus: $paymentStatus, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalExpensesTable extends LocalExpenses with TableInfo<$LocalExpensesTable, LocalExpense> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalExpensesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<String> amount = GeneratedColumn<String>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta('occurredAt');
  @override
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('recorded'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    category,
    description,
    amount,
    paymentMethod,
    occurredAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_expenses';
  @override
  VerificationContext validateIntegrity(Insertable<LocalExpense> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta, category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(data['description']!, _descriptionMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(_amountMeta, amount.isAcceptableOrUnknown(data['amount']!, _amountMeta));
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(data['payment_method']!, _paymentMethodMeta),
      );
    } else if (isInserting) {
      context.missing(_paymentMethodMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalExpense map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalExpense(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      category: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      amount: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}amount'])!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}occurred_at'])!,
      status: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
    );
  }

  @override
  $LocalExpensesTable createAlias(String alias) {
    return $LocalExpensesTable(attachedDatabase, alias);
  }
}

class LocalExpense extends DataClass implements Insertable<LocalExpense> {
  final String id;
  final String category;
  final String? description;
  final String amount;
  final String paymentMethod;
  final int occurredAt;
  final String status;
  const LocalExpense({
    required this.id,
    required this.category,
    this.description,
    required this.amount,
    required this.paymentMethod,
    required this.occurredAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['category'] = Variable<String>(category);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['amount'] = Variable<String>(amount);
    map['payment_method'] = Variable<String>(paymentMethod);
    map['occurred_at'] = Variable<int>(occurredAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  LocalExpensesCompanion toCompanion(bool nullToAbsent) {
    return LocalExpensesCompanion(
      id: Value(id),
      category: Value(category),
      description: description == null && nullToAbsent ? const Value.absent() : Value(description),
      amount: Value(amount),
      paymentMethod: Value(paymentMethod),
      occurredAt: Value(occurredAt),
      status: Value(status),
    );
  }

  factory LocalExpense.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalExpense(
      id: serializer.fromJson<String>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      description: serializer.fromJson<String?>(json['description']),
      amount: serializer.fromJson<String>(json['amount']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      occurredAt: serializer.fromJson<int>(json['occurredAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'category': serializer.toJson<String>(category),
      'description': serializer.toJson<String?>(description),
      'amount': serializer.toJson<String>(amount),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'occurredAt': serializer.toJson<int>(occurredAt),
      'status': serializer.toJson<String>(status),
    };
  }

  LocalExpense copyWith({
    String? id,
    String? category,
    Value<String?> description = const Value.absent(),
    String? amount,
    String? paymentMethod,
    int? occurredAt,
    String? status,
  }) => LocalExpense(
    id: id ?? this.id,
    category: category ?? this.category,
    description: description.present ? description.value : this.description,
    amount: amount ?? this.amount,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    occurredAt: occurredAt ?? this.occurredAt,
    status: status ?? this.status,
  );
  LocalExpense copyWithCompanion(LocalExpensesCompanion data) {
    return LocalExpense(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      description: data.description.present ? data.description.value : this.description,
      amount: data.amount.present ? data.amount.value : this.amount,
      paymentMethod: data.paymentMethod.present ? data.paymentMethod.value : this.paymentMethod,
      occurredAt: data.occurredAt.present ? data.occurredAt.value : this.occurredAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpense(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, category, description, amount, paymentMethod, occurredAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalExpense &&
          other.id == this.id &&
          other.category == this.category &&
          other.description == this.description &&
          other.amount == this.amount &&
          other.paymentMethod == this.paymentMethod &&
          other.occurredAt == this.occurredAt &&
          other.status == this.status);
}

class LocalExpensesCompanion extends UpdateCompanion<LocalExpense> {
  final Value<String> id;
  final Value<String> category;
  final Value<String?> description;
  final Value<String> amount;
  final Value<String> paymentMethod;
  final Value<int> occurredAt;
  final Value<String> status;
  final Value<int> rowid;
  const LocalExpensesCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.description = const Value.absent(),
    this.amount = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalExpensesCompanion.insert({
    required String id,
    required String category,
    this.description = const Value.absent(),
    required String amount,
    required String paymentMethod,
    required int occurredAt,
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       category = Value(category),
       amount = Value(amount),
       paymentMethod = Value(paymentMethod),
       occurredAt = Value(occurredAt);
  static Insertable<LocalExpense> custom({
    Expression<String>? id,
    Expression<String>? category,
    Expression<String>? description,
    Expression<String>? amount,
    Expression<String>? paymentMethod,
    Expression<int>? occurredAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (amount != null) 'amount': amount,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalExpensesCompanion copyWith({
    Value<String>? id,
    Value<String>? category,
    Value<String?>? description,
    Value<String>? amount,
    Value<String>? paymentMethod,
    Value<int>? occurredAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return LocalExpensesCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      occurredAt: occurredAt ?? this.occurredAt,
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
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (amount.present) {
      map['amount'] = Variable<String>(amount.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpensesCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('description: $description, ')
          ..write('amount: $amount, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $LocalCountersTable localCounters = $LocalCountersTable(this);
  late final $AppStateTable appState = $AppStateTable(this);
  late final $LocalProductsTable localProducts = $LocalProductsTable(this);
  late final $LocalVariantsTable localVariants = $LocalVariantsTable(this);
  late final $LocalStockTable localStock = $LocalStockTable(this);
  late final $LocalSalesTable localSales = $LocalSalesTable(this);
  late final $LocalSaleItemsTable localSaleItems = $LocalSaleItemsTable(this);
  late final $LocalPaymentsTable localPayments = $LocalPaymentsTable(this);
  late final $LocalCustomersTable localCustomers = $LocalCustomersTable(this);
  late final $LocalAccountPaymentsTable localAccountPayments = $LocalAccountPaymentsTable(this);
  late final $LocalCashSessionsTable localCashSessions = $LocalCashSessionsTable(this);
  late final $LocalPurchasesTable localPurchases = $LocalPurchasesTable(this);
  late final $LocalExpensesTable localExpenses = $LocalExpensesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    outbox,
    localCounters,
    appState,
    localProducts,
    localVariants,
    localStock,
    localSales,
    localSaleItems,
    localPayments,
    localCustomers,
    localAccountPayments,
    localCashSessions,
    localPurchases,
    localExpenses,
  ];
}

typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  required String opId,
  required int deviceSeq,
  required String opType,
  required String entityType,
  required String entityId,
  required String payload,
  required int occurredAt,
  required int createdAt,
  Value<String> status,
  Value<int> attempts,
  Value<int?> nextAttemptAt,
  Value<String?> lastError,
  Value<int> rowid,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<String> opId,
  Value<int> deviceSeq,
  Value<String> opType,
  Value<String> entityType,
  Value<String> entityId,
  Value<String> payload,
  Value<int> occurredAt,
  Value<int> createdAt,
  Value<String> status,
  Value<int> attempts,
  Value<int?> nextAttemptAt,
  Value<String?> lastError,
  Value<int> rowid,
});

class $$OutboxTableFilterComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deviceSeq =>
      $composableBuilder(column: $table.deviceSeq, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityType =>
      $composableBuilder(column: $table.entityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnFilters(column));
}

class $$OutboxTableOrderingComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deviceSeq =>
      $composableBuilder(column: $table.deviceSeq, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityType =>
      $composableBuilder(column: $table.entityType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnOrderings(column));
}

class $$OutboxTableAnnotationComposer extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get opId => $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<int> get deviceSeq =>
      $composableBuilder(column: $table.deviceSeq, builder: (column) => column);

  GeneratedColumn<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => column);

  GeneratedColumn<String> get entityType =>
      $composableBuilder(column: $table.entityType, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<int> get nextAttemptAt =>
      $composableBuilder(column: $table.nextAttemptAt, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxOp,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxOp, BaseReferences<_$AppDatabase, $OutboxTable, OutboxOp>),
          OutboxOp,
          PrefetchHooks Function()
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> opId = const Value.absent(),
                Value<int> deviceSeq = const Value.absent(),
                Value<String> opType = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion(
                opId: opId,
                deviceSeq: deviceSeq,
                opType: opType,
                entityType: entityType,
                entityId: entityId,
                payload: payload,
                occurredAt: occurredAt,
                createdAt: createdAt,
                status: status,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String opId,
                required int deviceSeq,
                required String opType,
                required String entityType,
                required String entityId,
                required String payload,
                required int occurredAt,
                required int createdAt,
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxCompanion.insert(
                opId: opId,
                deviceSeq: deviceSeq,
                opType: opType,
                entityType: entityType,
                entityId: entityId,
                payload: payload,
                occurredAt: occurredAt,
                createdAt: createdAt,
                status: status,
                attempts: attempts,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxOp>(table),
                  BaseReferences<_$AppDatabase, $OutboxTable, OutboxOp>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxOp,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxOp, BaseReferences<_$AppDatabase, $OutboxTable, OutboxOp>),
      OutboxOp,
      PrefetchHooks Function()
    >;
typedef $$LocalCountersTableCreateCompanionBuilder = LocalCountersCompanion Function({
  required String name,
  required int value,
  Value<int> rowid,
});
typedef $$LocalCountersTableUpdateCompanionBuilder = LocalCountersCompanion Function({
  Value<String> name,
  Value<int> value,
  Value<int> rowid,
});

class $$LocalCountersTableFilterComposer extends Composer<_$AppDatabase, $LocalCountersTable> {
  $$LocalCountersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$LocalCountersTableOrderingComposer extends Composer<_$AppDatabase, $LocalCountersTable> {
  $$LocalCountersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$LocalCountersTableAnnotationComposer extends Composer<_$AppDatabase, $LocalCountersTable> {
  $$LocalCountersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$LocalCountersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalCountersTable,
          LocalCounter,
          $$LocalCountersTableFilterComposer,
          $$LocalCountersTableOrderingComposer,
          $$LocalCountersTableAnnotationComposer,
          $$LocalCountersTableCreateCompanionBuilder,
          $$LocalCountersTableUpdateCompanionBuilder,
          (LocalCounter, BaseReferences<_$AppDatabase, $LocalCountersTable, LocalCounter>),
          LocalCounter,
          PrefetchHooks Function()
        > {
  $$LocalCountersTableTableManager(_$AppDatabase db, $LocalCountersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalCountersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalCountersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalCountersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<int> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LocalCountersCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String name,
            required int value,
            Value<int> rowid = const Value.absent(),
          }) => LocalCountersCompanion.insert(name: name, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalCountersTable, LocalCounter>(table),
                  BaseReferences<_$AppDatabase, $LocalCountersTable, LocalCounter>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalCountersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalCountersTable,
      LocalCounter,
      $$LocalCountersTableFilterComposer,
      $$LocalCountersTableOrderingComposer,
      $$LocalCountersTableAnnotationComposer,
      $$LocalCountersTableCreateCompanionBuilder,
      $$LocalCountersTableUpdateCompanionBuilder,
      (LocalCounter, BaseReferences<_$AppDatabase, $LocalCountersTable, LocalCounter>),
      LocalCounter,
      PrefetchHooks Function()
    >;
typedef $$AppStateTableCreateCompanionBuilder = AppStateCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$AppStateTableUpdateCompanionBuilder = AppStateCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$AppStateTableFilterComposer extends Composer<_$AppDatabase, $AppStateTable> {
  $$AppStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$AppStateTableOrderingComposer extends Composer<_$AppDatabase, $AppStateTable> {
  $$AppStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$AppStateTableAnnotationComposer extends Composer<_$AppDatabase, $AppStateTable> {
  $$AppStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppStateTable,
          AppStateData,
          $$AppStateTableFilterComposer,
          $$AppStateTableOrderingComposer,
          $$AppStateTableAnnotationComposer,
          $$AppStateTableCreateCompanionBuilder,
          $$AppStateTableUpdateCompanionBuilder,
          (AppStateData, BaseReferences<_$AppDatabase, $AppStateTable, AppStateData>),
          AppStateData,
          PrefetchHooks Function()
        > {
  $$AppStateTableTableManager(_$AppDatabase db, $AppStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AppStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AppStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AppStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppStateCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => AppStateCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppStateTable, AppStateData>(table),
                  BaseReferences<_$AppDatabase, $AppStateTable, AppStateData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppStateTable,
      AppStateData,
      $$AppStateTableFilterComposer,
      $$AppStateTableOrderingComposer,
      $$AppStateTableAnnotationComposer,
      $$AppStateTableCreateCompanionBuilder,
      $$AppStateTableUpdateCompanionBuilder,
      (AppStateData, BaseReferences<_$AppDatabase, $AppStateTable, AppStateData>),
      AppStateData,
      PrefetchHooks Function()
    >;
typedef $$LocalProductsTableCreateCompanionBuilder = LocalProductsCompanion Function({
  required String id,
  required String name,
  Value<bool> tracksStock,
  Value<bool> isFavorite,
  Value<String> igvAffectationCode,
  Value<int> version,
  Value<bool> archived,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$LocalProductsTableUpdateCompanionBuilder = LocalProductsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<bool> tracksStock,
  Value<bool> isFavorite,
  Value<String> igvAffectationCode,
  Value<int> version,
  Value<bool> archived,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $$LocalProductsTableReferences
    extends BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct> {
  $$LocalProductsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LocalVariantsTable, List<LocalVariant>> _localVariantsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.localVariants,
    aliasName: 'local_products__id__local_variants__product_id',
  );

  $$LocalVariantsTableProcessedTableManager get localVariantsRefs {
    final manager = $$LocalVariantsTableTableManager(
      $_db,
      $_db.localVariants,
    ).filter((f) => f.productId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_localVariantsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$LocalProductsTableFilterComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get tracksStock =>
      $composableBuilder(column: $table.tracksStock, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isFavorite =>
      $composableBuilder(column: $table.isFavorite, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get igvAffectationCode =>
      $composableBuilder(column: $table.igvAffectationCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> localVariantsRefs(Expression<bool> Function($$LocalVariantsTableFilterComposer f) f) {
    final $$LocalVariantsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localVariants,
      getReferencedColumn: (t) => t.productId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalVariantsTableFilterComposer(
            $db: $db,
            $table: $db.localVariants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalProductsTableOrderingComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get tracksStock =>
      $composableBuilder(column: $table.tracksStock, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isFavorite =>
      $composableBuilder(column: $table.isFavorite, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get igvAffectationCode =>
      $composableBuilder(column: $table.igvAffectationCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalProductsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get tracksStock =>
      $composableBuilder(column: $table.tracksStock, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite =>
      $composableBuilder(column: $table.isFavorite, builder: (column) => column);

  GeneratedColumn<String> get igvAffectationCode =>
      $composableBuilder(column: $table.igvAffectationCode, builder: (column) => column);

  GeneratedColumn<int> get version => $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> localVariantsRefs<T extends Object>(
    Expression<T> Function($$LocalVariantsTableAnnotationComposer a) f,
  ) {
    final $$LocalVariantsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localVariants,
      getReferencedColumn: (t) => t.productId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalVariantsTableAnnotationComposer(
            $db: $db,
            $table: $db.localVariants,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalProductsTable,
          LocalProduct,
          $$LocalProductsTableFilterComposer,
          $$LocalProductsTableOrderingComposer,
          $$LocalProductsTableAnnotationComposer,
          $$LocalProductsTableCreateCompanionBuilder,
          $$LocalProductsTableUpdateCompanionBuilder,
          (LocalProduct, $$LocalProductsTableReferences),
          LocalProduct,
          PrefetchHooks Function({bool localVariantsRefs})
        > {
  $$LocalProductsTableTableManager(_$AppDatabase db, $LocalProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> tracksStock = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<String> igvAffectationCode = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion(
                id: id,
                name: name,
                tracksStock: tracksStock,
                isFavorite: isFavorite,
                igvAffectationCode: igvAffectationCode,
                version: version,
                archived: archived,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<bool> tracksStock = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<String> igvAffectationCode = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion.insert(
                id: id,
                name: name,
                tracksStock: tracksStock,
                isFavorite: isFavorite,
                igvAffectationCode: igvAffectationCode,
                version: version,
                archived: archived,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalProductsTable, LocalProduct>(table),
                  $$LocalProductsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localVariantsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (localVariantsRefs) db.localVariants],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localVariantsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalProduct,
                      $LocalProductsTable,
                      LocalVariant,
                      $LocalVariantsTable
                    >(
                      currentTable: table,
                      referencedTable: $$LocalProductsTableReferences._localVariantsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LocalProductsTableReferences(db, table, p0).localVariantsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'product_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LocalProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalProductsTable,
      LocalProduct,
      $$LocalProductsTableFilterComposer,
      $$LocalProductsTableOrderingComposer,
      $$LocalProductsTableAnnotationComposer,
      $$LocalProductsTableCreateCompanionBuilder,
      $$LocalProductsTableUpdateCompanionBuilder,
      (LocalProduct, $$LocalProductsTableReferences),
      LocalProduct,
      PrefetchHooks Function({bool localVariantsRefs})
    >;
typedef $$LocalVariantsTableCreateCompanionBuilder = LocalVariantsCompanion Function({
  required String id,
  required String productId,
  Value<String?> name,
  Value<String?> barcode,
  required String salePrice,
  Value<bool> isDefault,
  Value<int> rowid,
});
typedef $$LocalVariantsTableUpdateCompanionBuilder = LocalVariantsCompanion Function({
  Value<String> id,
  Value<String> productId,
  Value<String?> name,
  Value<String?> barcode,
  Value<String> salePrice,
  Value<bool> isDefault,
  Value<int> rowid,
});

final class $$LocalVariantsTableReferences
    extends BaseReferences<_$AppDatabase, $LocalVariantsTable, LocalVariant> {
  $$LocalVariantsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalProductsTable _productIdTable(_$AppDatabase db) =>
      db.localProducts.createAlias('local_variants__product_id__local_products__id');

  $$LocalProductsTableProcessedTableManager get productId {
    final $_column = $_itemColumn<String>('product_id')!;

    final manager = $$LocalProductsTableTableManager(
      $_db,
      $_db.localProducts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_productIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LocalVariantsTableFilterComposer extends Composer<_$AppDatabase, $LocalVariantsTable> {
  $$LocalVariantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => ColumnFilters(column));

  $$LocalProductsTableFilterComposer get productId {
    final $$LocalProductsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.localProducts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalProductsTableFilterComposer(
            $db: $db,
            $table: $db.localProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalVariantsTableOrderingComposer extends Composer<_$AppDatabase, $LocalVariantsTable> {
  $$LocalVariantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => ColumnOrderings(column));

  $$LocalProductsTableOrderingComposer get productId {
    final $$LocalProductsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.localProducts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalProductsTableOrderingComposer(
            $db: $db,
            $table: $db.localProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalVariantsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalVariantsTable> {
  $$LocalVariantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get salePrice =>
      $composableBuilder(column: $table.salePrice, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  $$LocalProductsTableAnnotationComposer get productId {
    final $$LocalProductsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.productId,
      referencedTable: $db.localProducts,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalProductsTableAnnotationComposer(
            $db: $db,
            $table: $db.localProducts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalVariantsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalVariantsTable,
          LocalVariant,
          $$LocalVariantsTableFilterComposer,
          $$LocalVariantsTableOrderingComposer,
          $$LocalVariantsTableAnnotationComposer,
          $$LocalVariantsTableCreateCompanionBuilder,
          $$LocalVariantsTableUpdateCompanionBuilder,
          (LocalVariant, $$LocalVariantsTableReferences),
          LocalVariant,
          PrefetchHooks Function({bool productId})
        > {
  $$LocalVariantsTableTableManager(_$AppDatabase db, $LocalVariantsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalVariantsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalVariantsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalVariantsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String> salePrice = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVariantsCompanion(
                id: id,
                productId: productId,
                name: name,
                barcode: barcode,
                salePrice: salePrice,
                isDefault: isDefault,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                Value<String?> name = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                required String salePrice,
                Value<bool> isDefault = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVariantsCompanion.insert(
                id: id,
                productId: productId,
                name: name,
                barcode: barcode,
                salePrice: salePrice,
                isDefault: isDefault,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalVariantsTable, LocalVariant>(table),
                  $$LocalVariantsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({productId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (productId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.productId,
                        referencedTable: $$LocalVariantsTableReferences._productIdTable(db),
                        referencedColumn: $$LocalVariantsTableReferences._productIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalVariantsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalVariantsTable,
      LocalVariant,
      $$LocalVariantsTableFilterComposer,
      $$LocalVariantsTableOrderingComposer,
      $$LocalVariantsTableAnnotationComposer,
      $$LocalVariantsTableCreateCompanionBuilder,
      $$LocalVariantsTableUpdateCompanionBuilder,
      (LocalVariant, $$LocalVariantsTableReferences),
      LocalVariant,
      PrefetchHooks Function({bool productId})
    >;
typedef $$LocalStockTableCreateCompanionBuilder = LocalStockCompanion Function({
  required String variantId,
  required String quantity,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$LocalStockTableUpdateCompanionBuilder = LocalStockCompanion Function({
  Value<String> variantId,
  Value<String> quantity,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$LocalStockTableFilterComposer extends Composer<_$AppDatabase, $LocalStockTable> {
  $$LocalStockTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalStockTableOrderingComposer extends Composer<_$AppDatabase, $LocalStockTable> {
  $$LocalStockTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalStockTableAnnotationComposer extends Composer<_$AppDatabase, $LocalStockTable> {
  $$LocalStockTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => column);

  GeneratedColumn<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalStockTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalStockTable,
          LocalStockData,
          $$LocalStockTableFilterComposer,
          $$LocalStockTableOrderingComposer,
          $$LocalStockTableAnnotationComposer,
          $$LocalStockTableCreateCompanionBuilder,
          $$LocalStockTableUpdateCompanionBuilder,
          (LocalStockData, BaseReferences<_$AppDatabase, $LocalStockTable, LocalStockData>),
          LocalStockData,
          PrefetchHooks Function()
        > {
  $$LocalStockTableTableManager(_$AppDatabase db, $LocalStockTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalStockTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalStockTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalStockTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> variantId = const Value.absent(),
                Value<String> quantity = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockCompanion(
                variantId: variantId,
                quantity: quantity,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String variantId,
                required String quantity,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalStockCompanion.insert(
                variantId: variantId,
                quantity: quantity,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalStockTable, LocalStockData>(table),
                  BaseReferences<_$AppDatabase, $LocalStockTable, LocalStockData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalStockTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalStockTable,
      LocalStockData,
      $$LocalStockTableFilterComposer,
      $$LocalStockTableOrderingComposer,
      $$LocalStockTableAnnotationComposer,
      $$LocalStockTableCreateCompanionBuilder,
      $$LocalStockTableUpdateCompanionBuilder,
      (LocalStockData, BaseReferences<_$AppDatabase, $LocalStockTable, LocalStockData>),
      LocalStockData,
      PrefetchHooks Function()
    >;
typedef $$LocalSalesTableCreateCompanionBuilder = LocalSalesCompanion Function({
  required String id,
  required String localNumber,
  required int occurredAt,
  required String subtotal,
  required String taxTotal,
  required String total,
  Value<String> status,
  Value<bool> fromThisDevice,
  Value<bool> synced,
  Value<String?> customerId,
  Value<int> rowid,
});
typedef $$LocalSalesTableUpdateCompanionBuilder = LocalSalesCompanion Function({
  Value<String> id,
  Value<String> localNumber,
  Value<int> occurredAt,
  Value<String> subtotal,
  Value<String> taxTotal,
  Value<String> total,
  Value<String> status,
  Value<bool> fromThisDevice,
  Value<bool> synced,
  Value<String?> customerId,
  Value<int> rowid,
});

final class $$LocalSalesTableReferences extends BaseReferences<_$AppDatabase, $LocalSalesTable, LocalSale> {
  $$LocalSalesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LocalSaleItemsTable, List<LocalSaleItem>> _localSaleItemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.localSaleItems,
    aliasName: 'local_sales__id__local_sale_items__sale_id',
  );

  $$LocalSaleItemsTableProcessedTableManager get localSaleItemsRefs {
    final manager = $$LocalSaleItemsTableTableManager(
      $_db,
      $_db.localSaleItems,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_localSaleItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LocalPaymentsTable, List<LocalPayment>> _localPaymentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.localPayments, aliasName: 'local_sales__id__local_payments__sale_id');

  $$LocalPaymentsTableProcessedTableManager get localPaymentsRefs {
    final manager = $$LocalPaymentsTableTableManager(
      $_db,
      $_db.localPayments,
    ).filter((f) => f.saleId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_localPaymentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$LocalSalesTableFilterComposer extends Composer<_$AppDatabase, $LocalSalesTable> {
  $$LocalSalesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localNumber =>
      $composableBuilder(column: $table.localNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get taxTotal =>
      $composableBuilder(column: $table.taxTotal, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => ColumnFilters(column));

  Expression<bool> localSaleItemsRefs(Expression<bool> Function($$LocalSaleItemsTableFilterComposer f) f) {
    final $$LocalSaleItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localSaleItems,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSaleItemsTableFilterComposer(
            $db: $db,
            $table: $db.localSaleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localPaymentsRefs(Expression<bool> Function($$LocalPaymentsTableFilterComposer f) f) {
    final $$LocalPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localPayments,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.localPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalSalesTableOrderingComposer extends Composer<_$AppDatabase, $LocalSalesTable> {
  $$LocalSalesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localNumber =>
      $composableBuilder(column: $table.localNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxTotal =>
      $composableBuilder(column: $table.taxTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => ColumnOrderings(column));
}

class $$LocalSalesTableAnnotationComposer extends Composer<_$AppDatabase, $LocalSalesTable> {
  $$LocalSalesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get localNumber =>
      $composableBuilder(column: $table.localNumber, builder: (column) => column);

  GeneratedColumn<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<String> get taxTotal =>
      $composableBuilder(column: $table.taxTotal, builder: (column) => column);

  GeneratedColumn<String> get total => $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => column);

  GeneratedColumn<bool> get synced => $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => column);

  Expression<T> localSaleItemsRefs<T extends Object>(
    Expression<T> Function($$LocalSaleItemsTableAnnotationComposer a) f,
  ) {
    final $$LocalSaleItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localSaleItems,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSaleItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.localSaleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localPaymentsRefs<T extends Object>(
    Expression<T> Function($$LocalPaymentsTableAnnotationComposer a) f,
  ) {
    final $$LocalPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localPayments,
      getReferencedColumn: (t) => t.saleId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.localPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalSalesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSalesTable,
          LocalSale,
          $$LocalSalesTableFilterComposer,
          $$LocalSalesTableOrderingComposer,
          $$LocalSalesTableAnnotationComposer,
          $$LocalSalesTableCreateCompanionBuilder,
          $$LocalSalesTableUpdateCompanionBuilder,
          (LocalSale, $$LocalSalesTableReferences),
          LocalSale,
          PrefetchHooks Function({bool localSaleItemsRefs, bool localPaymentsRefs})
        > {
  $$LocalSalesTableTableManager(_$AppDatabase db, $LocalSalesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalSalesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalSalesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalSalesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> localNumber = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> subtotal = const Value.absent(),
                Value<String> taxTotal = const Value.absent(),
                Value<String> total = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> fromThisDevice = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSalesCompanion(
                id: id,
                localNumber: localNumber,
                occurredAt: occurredAt,
                subtotal: subtotal,
                taxTotal: taxTotal,
                total: total,
                status: status,
                fromThisDevice: fromThisDevice,
                synced: synced,
                customerId: customerId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String localNumber,
                required int occurredAt,
                required String subtotal,
                required String taxTotal,
                required String total,
                Value<String> status = const Value.absent(),
                Value<bool> fromThisDevice = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSalesCompanion.insert(
                id: id,
                localNumber: localNumber,
                occurredAt: occurredAt,
                subtotal: subtotal,
                taxTotal: taxTotal,
                total: total,
                status: status,
                fromThisDevice: fromThisDevice,
                synced: synced,
                customerId: customerId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSalesTable, LocalSale>(table),
                  $$LocalSalesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localSaleItemsRefs = false, localPaymentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localSaleItemsRefs) db.localSaleItems,
                if (localPaymentsRefs) db.localPayments,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localSaleItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalSale,
                      $LocalSalesTable,
                      LocalSaleItem,
                      $LocalSaleItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$LocalSalesTableReferences._localSaleItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LocalSalesTableReferences(db, table, p0).localSaleItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'sale_id',
                      typedResults: items,
                    ),
                  if (localPaymentsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalSale,
                      $LocalSalesTable,
                      LocalPayment,
                      $LocalPaymentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$LocalSalesTableReferences._localPaymentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LocalSalesTableReferences(db, table, p0).localPaymentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'sale_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LocalSalesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSalesTable,
      LocalSale,
      $$LocalSalesTableFilterComposer,
      $$LocalSalesTableOrderingComposer,
      $$LocalSalesTableAnnotationComposer,
      $$LocalSalesTableCreateCompanionBuilder,
      $$LocalSalesTableUpdateCompanionBuilder,
      (LocalSale, $$LocalSalesTableReferences),
      LocalSale,
      PrefetchHooks Function({bool localSaleItemsRefs, bool localPaymentsRefs})
    >;
typedef $$LocalSaleItemsTableCreateCompanionBuilder = LocalSaleItemsCompanion Function({
  required String id,
  required String saleId,
  required int lineNo,
  required String variantId,
  required String description,
  required String quantity,
  required String unitPrice,
  required String lineTotal,
  Value<int> rowid,
});
typedef $$LocalSaleItemsTableUpdateCompanionBuilder = LocalSaleItemsCompanion Function({
  Value<String> id,
  Value<String> saleId,
  Value<int> lineNo,
  Value<String> variantId,
  Value<String> description,
  Value<String> quantity,
  Value<String> unitPrice,
  Value<String> lineTotal,
  Value<int> rowid,
});

final class $$LocalSaleItemsTableReferences
    extends BaseReferences<_$AppDatabase, $LocalSaleItemsTable, LocalSaleItem> {
  $$LocalSaleItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalSalesTable _saleIdTable(_$AppDatabase db) =>
      db.localSales.createAlias('local_sale_items__sale_id__local_sales__id');

  $$LocalSalesTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<String>('sale_id')!;

    final manager = $$LocalSalesTableTableManager(
      $_db,
      $_db.localSales,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LocalSaleItemsTableFilterComposer extends Composer<_$AppDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lineNo =>
      $composableBuilder(column: $table.lineNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lineTotal =>
      $composableBuilder(column: $table.lineTotal, builder: (column) => ColumnFilters(column));

  $$LocalSalesTableFilterComposer get saleId {
    final $$LocalSalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableFilterComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalSaleItemsTableOrderingComposer extends Composer<_$AppDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lineNo =>
      $composableBuilder(column: $table.lineNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lineTotal =>
      $composableBuilder(column: $table.lineTotal, builder: (column) => ColumnOrderings(column));

  $$LocalSalesTableOrderingComposer get saleId {
    final $$LocalSalesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableOrderingComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalSaleItemsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalSaleItemsTable> {
  $$LocalSaleItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get lineNo => $composableBuilder(column: $table.lineNo, builder: (column) => column);

  GeneratedColumn<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<String> get lineTotal =>
      $composableBuilder(column: $table.lineTotal, builder: (column) => column);

  $$LocalSalesTableAnnotationComposer get saleId {
    final $$LocalSalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableAnnotationComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalSaleItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSaleItemsTable,
          LocalSaleItem,
          $$LocalSaleItemsTableFilterComposer,
          $$LocalSaleItemsTableOrderingComposer,
          $$LocalSaleItemsTableAnnotationComposer,
          $$LocalSaleItemsTableCreateCompanionBuilder,
          $$LocalSaleItemsTableUpdateCompanionBuilder,
          (LocalSaleItem, $$LocalSaleItemsTableReferences),
          LocalSaleItem,
          PrefetchHooks Function({bool saleId})
        > {
  $$LocalSaleItemsTableTableManager(_$AppDatabase db, $LocalSaleItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalSaleItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalSaleItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalSaleItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> saleId = const Value.absent(),
                Value<int> lineNo = const Value.absent(),
                Value<String> variantId = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> quantity = const Value.absent(),
                Value<String> unitPrice = const Value.absent(),
                Value<String> lineTotal = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSaleItemsCompanion(
                id: id,
                saleId: saleId,
                lineNo: lineNo,
                variantId: variantId,
                description: description,
                quantity: quantity,
                unitPrice: unitPrice,
                lineTotal: lineTotal,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String saleId,
                required int lineNo,
                required String variantId,
                required String description,
                required String quantity,
                required String unitPrice,
                required String lineTotal,
                Value<int> rowid = const Value.absent(),
              }) => LocalSaleItemsCompanion.insert(
                id: id,
                saleId: saleId,
                lineNo: lineNo,
                variantId: variantId,
                description: description,
                quantity: quantity,
                unitPrice: unitPrice,
                lineTotal: lineTotal,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSaleItemsTable, LocalSaleItem>(table),
                  $$LocalSaleItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({saleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$LocalSaleItemsTableReferences._saleIdTable(db),
                        referencedColumn: $$LocalSaleItemsTableReferences._saleIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalSaleItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSaleItemsTable,
      LocalSaleItem,
      $$LocalSaleItemsTableFilterComposer,
      $$LocalSaleItemsTableOrderingComposer,
      $$LocalSaleItemsTableAnnotationComposer,
      $$LocalSaleItemsTableCreateCompanionBuilder,
      $$LocalSaleItemsTableUpdateCompanionBuilder,
      (LocalSaleItem, $$LocalSaleItemsTableReferences),
      LocalSaleItem,
      PrefetchHooks Function({bool saleId})
    >;
typedef $$LocalPaymentsTableCreateCompanionBuilder = LocalPaymentsCompanion Function({
  required String id,
  required String saleId,
  required String method,
  required String amount,
  Value<String?> tendered,
  Value<String?> reference,
  Value<int> rowid,
});
typedef $$LocalPaymentsTableUpdateCompanionBuilder = LocalPaymentsCompanion Function({
  Value<String> id,
  Value<String> saleId,
  Value<String> method,
  Value<String> amount,
  Value<String?> tendered,
  Value<String?> reference,
  Value<int> rowid,
});

final class $$LocalPaymentsTableReferences
    extends BaseReferences<_$AppDatabase, $LocalPaymentsTable, LocalPayment> {
  $$LocalPaymentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocalSalesTable _saleIdTable(_$AppDatabase db) =>
      db.localSales.createAlias('local_payments__sale_id__local_sales__id');

  $$LocalSalesTableProcessedTableManager get saleId {
    final $_column = $_itemColumn<String>('sale_id')!;

    final manager = $$LocalSalesTableTableManager(
      $_db,
      $_db.localSales,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_saleIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LocalPaymentsTableFilterComposer extends Composer<_$AppDatabase, $LocalPaymentsTable> {
  $$LocalPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tendered =>
      $composableBuilder(column: $table.tendered, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnFilters(column));

  $$LocalSalesTableFilterComposer get saleId {
    final $$LocalSalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableFilterComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalPaymentsTableOrderingComposer extends Composer<_$AppDatabase, $LocalPaymentsTable> {
  $$LocalPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tendered =>
      $composableBuilder(column: $table.tendered, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => ColumnOrderings(column));

  $$LocalSalesTableOrderingComposer get saleId {
    final $$LocalSalesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableOrderingComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalPaymentsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalPaymentsTable> {
  $$LocalPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get tendered =>
      $composableBuilder(column: $table.tendered, builder: (column) => column);

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  $$LocalSalesTableAnnotationComposer get saleId {
    final $$LocalSalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.saleId,
      referencedTable: $db.localSales,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LocalSalesTableAnnotationComposer(
            $db: $db,
            $table: $db.localSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPaymentsTable,
          LocalPayment,
          $$LocalPaymentsTableFilterComposer,
          $$LocalPaymentsTableOrderingComposer,
          $$LocalPaymentsTableAnnotationComposer,
          $$LocalPaymentsTableCreateCompanionBuilder,
          $$LocalPaymentsTableUpdateCompanionBuilder,
          (LocalPayment, $$LocalPaymentsTableReferences),
          LocalPayment,
          PrefetchHooks Function({bool saleId})
        > {
  $$LocalPaymentsTableTableManager(_$AppDatabase db, $LocalPaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> saleId = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String> amount = const Value.absent(),
                Value<String?> tendered = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPaymentsCompanion(
                id: id,
                saleId: saleId,
                method: method,
                amount: amount,
                tendered: tendered,
                reference: reference,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String saleId,
                required String method,
                required String amount,
                Value<String?> tendered = const Value.absent(),
                Value<String?> reference = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPaymentsCompanion.insert(
                id: id,
                saleId: saleId,
                method: method,
                amount: amount,
                tendered: tendered,
                reference: reference,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPaymentsTable, LocalPayment>(table),
                  $$LocalPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({saleId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (saleId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.saleId,
                        referencedTable: $$LocalPaymentsTableReferences._saleIdTable(db),
                        referencedColumn: $$LocalPaymentsTableReferences._saleIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPaymentsTable,
      LocalPayment,
      $$LocalPaymentsTableFilterComposer,
      $$LocalPaymentsTableOrderingComposer,
      $$LocalPaymentsTableAnnotationComposer,
      $$LocalPaymentsTableCreateCompanionBuilder,
      $$LocalPaymentsTableUpdateCompanionBuilder,
      (LocalPayment, $$LocalPaymentsTableReferences),
      LocalPayment,
      PrefetchHooks Function({bool saleId})
    >;
typedef $$LocalCustomersTableCreateCompanionBuilder = LocalCustomersCompanion Function({
  required String id,
  required String name,
  Value<String> docType,
  Value<String?> docNumber,
  Value<String?> phone,
  Value<String> balance,
  Value<bool> confirmed,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$LocalCustomersTableUpdateCompanionBuilder = LocalCustomersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> docType,
  Value<String?> docNumber,
  Value<String?> phone,
  Value<String> balance,
  Value<bool> confirmed,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$LocalCustomersTableFilterComposer extends Composer<_$AppDatabase, $LocalCustomersTable> {
  $$LocalCustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get docType =>
      $composableBuilder(column: $table.docType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get docNumber =>
      $composableBuilder(column: $table.docNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$LocalCustomersTableOrderingComposer extends Composer<_$AppDatabase, $LocalCustomersTable> {
  $$LocalCustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get docType =>
      $composableBuilder(column: $table.docType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get docNumber =>
      $composableBuilder(column: $table.docNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalCustomersTableAnnotationComposer extends Composer<_$AppDatabase, $LocalCustomersTable> {
  $$LocalCustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get docType =>
      $composableBuilder(column: $table.docType, builder: (column) => column);

  GeneratedColumn<String> get docNumber =>
      $composableBuilder(column: $table.docNumber, builder: (column) => column);

  GeneratedColumn<String> get phone => $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get balance =>
      $composableBuilder(column: $table.balance, builder: (column) => column);

  GeneratedColumn<bool> get confirmed =>
      $composableBuilder(column: $table.confirmed, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalCustomersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalCustomersTable,
          LocalCustomer,
          $$LocalCustomersTableFilterComposer,
          $$LocalCustomersTableOrderingComposer,
          $$LocalCustomersTableAnnotationComposer,
          $$LocalCustomersTableCreateCompanionBuilder,
          $$LocalCustomersTableUpdateCompanionBuilder,
          (LocalCustomer, BaseReferences<_$AppDatabase, $LocalCustomersTable, LocalCustomer>),
          LocalCustomer,
          PrefetchHooks Function()
        > {
  $$LocalCustomersTableTableManager(_$AppDatabase db, $LocalCustomersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalCustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalCustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalCustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> docType = const Value.absent(),
                Value<String?> docNumber = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String> balance = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomersCompanion(
                id: id,
                name: name,
                docType: docType,
                docNumber: docNumber,
                phone: phone,
                balance: balance,
                confirmed: confirmed,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> docType = const Value.absent(),
                Value<String?> docNumber = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String> balance = const Value.absent(),
                Value<bool> confirmed = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomersCompanion.insert(
                id: id,
                name: name,
                docType: docType,
                docNumber: docNumber,
                phone: phone,
                balance: balance,
                confirmed: confirmed,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalCustomersTable, LocalCustomer>(table),
                  BaseReferences<_$AppDatabase, $LocalCustomersTable, LocalCustomer>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalCustomersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalCustomersTable,
      LocalCustomer,
      $$LocalCustomersTableFilterComposer,
      $$LocalCustomersTableOrderingComposer,
      $$LocalCustomersTableAnnotationComposer,
      $$LocalCustomersTableCreateCompanionBuilder,
      $$LocalCustomersTableUpdateCompanionBuilder,
      (LocalCustomer, BaseReferences<_$AppDatabase, $LocalCustomersTable, LocalCustomer>),
      LocalCustomer,
      PrefetchHooks Function()
    >;
typedef $$LocalAccountPaymentsTableCreateCompanionBuilder = LocalAccountPaymentsCompanion Function({
  required String id,
  required String customerId,
  required String method,
  required String amount,
  required int occurredAt,
  Value<String> status,
  Value<int> rowid,
});
typedef $$LocalAccountPaymentsTableUpdateCompanionBuilder = LocalAccountPaymentsCompanion Function({
  Value<String> id,
  Value<String> customerId,
  Value<String> method,
  Value<String> amount,
  Value<int> occurredAt,
  Value<String> status,
  Value<int> rowid,
});

class $$LocalAccountPaymentsTableFilterComposer extends Composer<_$AppDatabase, $LocalAccountPaymentsTable> {
  $$LocalAccountPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));
}

class $$LocalAccountPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAccountPaymentsTable> {
  $$LocalAccountPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));
}

class $$LocalAccountPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAccountPaymentsTable> {
  $$LocalAccountPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get customerId =>
      $composableBuilder(column: $table.customerId, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$LocalAccountPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAccountPaymentsTable,
          LocalAccountPayment,
          $$LocalAccountPaymentsTableFilterComposer,
          $$LocalAccountPaymentsTableOrderingComposer,
          $$LocalAccountPaymentsTableAnnotationComposer,
          $$LocalAccountPaymentsTableCreateCompanionBuilder,
          $$LocalAccountPaymentsTableUpdateCompanionBuilder,
          (
            LocalAccountPayment,
            BaseReferences<_$AppDatabase, $LocalAccountPaymentsTable, LocalAccountPayment>,
          ),
          LocalAccountPayment,
          PrefetchHooks Function()
        > {
  $$LocalAccountPaymentsTableTableManager(_$AppDatabase db, $LocalAccountPaymentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalAccountPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalAccountPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAccountPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String> amount = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAccountPaymentsCompanion(
                id: id,
                customerId: customerId,
                method: method,
                amount: amount,
                occurredAt: occurredAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String customerId,
                required String method,
                required String amount,
                required int occurredAt,
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAccountPaymentsCompanion.insert(
                id: id,
                customerId: customerId,
                method: method,
                amount: amount,
                occurredAt: occurredAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAccountPaymentsTable, LocalAccountPayment>(table),
                  BaseReferences<_$AppDatabase, $LocalAccountPaymentsTable, LocalAccountPayment>(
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

typedef $$LocalAccountPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAccountPaymentsTable,
      LocalAccountPayment,
      $$LocalAccountPaymentsTableFilterComposer,
      $$LocalAccountPaymentsTableOrderingComposer,
      $$LocalAccountPaymentsTableAnnotationComposer,
      $$LocalAccountPaymentsTableCreateCompanionBuilder,
      $$LocalAccountPaymentsTableUpdateCompanionBuilder,
      (LocalAccountPayment, BaseReferences<_$AppDatabase, $LocalAccountPaymentsTable, LocalAccountPayment>),
      LocalAccountPayment,
      PrefetchHooks Function()
    >;
typedef $$LocalCashSessionsTableCreateCompanionBuilder = LocalCashSessionsCompanion Function({
  required String id,
  Value<String> status,
  required int openedAt,
  required String openingAmount,
  Value<int?> closedAt,
  Value<String?> expectedCash,
  Value<String?> countedCash,
  Value<bool> fromThisDevice,
  Value<int> rowid,
});
typedef $$LocalCashSessionsTableUpdateCompanionBuilder = LocalCashSessionsCompanion Function({
  Value<String> id,
  Value<String> status,
  Value<int> openedAt,
  Value<String> openingAmount,
  Value<int?> closedAt,
  Value<String?> expectedCash,
  Value<String?> countedCash,
  Value<bool> fromThisDevice,
  Value<int> rowid,
});

class $$LocalCashSessionsTableFilterComposer extends Composer<_$AppDatabase, $LocalCashSessionsTable> {
  $$LocalCashSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get openingAmount =>
      $composableBuilder(column: $table.openingAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expectedCash =>
      $composableBuilder(column: $table.expectedCash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get countedCash =>
      $composableBuilder(column: $table.countedCash, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => ColumnFilters(column));
}

class $$LocalCashSessionsTableOrderingComposer extends Composer<_$AppDatabase, $LocalCashSessionsTable> {
  $$LocalCashSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get openingAmount =>
      $composableBuilder(column: $table.openingAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expectedCash =>
      $composableBuilder(column: $table.expectedCash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get countedCash =>
      $composableBuilder(column: $table.countedCash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => ColumnOrderings(column));
}

class $$LocalCashSessionsTableAnnotationComposer extends Composer<_$AppDatabase, $LocalCashSessionsTable> {
  $$LocalCashSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<String> get openingAmount =>
      $composableBuilder(column: $table.openingAmount, builder: (column) => column);

  GeneratedColumn<int> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<String> get expectedCash =>
      $composableBuilder(column: $table.expectedCash, builder: (column) => column);

  GeneratedColumn<String> get countedCash =>
      $composableBuilder(column: $table.countedCash, builder: (column) => column);

  GeneratedColumn<bool> get fromThisDevice =>
      $composableBuilder(column: $table.fromThisDevice, builder: (column) => column);
}

class $$LocalCashSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalCashSessionsTable,
          LocalCashSession,
          $$LocalCashSessionsTableFilterComposer,
          $$LocalCashSessionsTableOrderingComposer,
          $$LocalCashSessionsTableAnnotationComposer,
          $$LocalCashSessionsTableCreateCompanionBuilder,
          $$LocalCashSessionsTableUpdateCompanionBuilder,
          (LocalCashSession, BaseReferences<_$AppDatabase, $LocalCashSessionsTable, LocalCashSession>),
          LocalCashSession,
          PrefetchHooks Function()
        > {
  $$LocalCashSessionsTableTableManager(_$AppDatabase db, $LocalCashSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalCashSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalCashSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalCashSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> openedAt = const Value.absent(),
                Value<String> openingAmount = const Value.absent(),
                Value<int?> closedAt = const Value.absent(),
                Value<String?> expectedCash = const Value.absent(),
                Value<String?> countedCash = const Value.absent(),
                Value<bool> fromThisDevice = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCashSessionsCompanion(
                id: id,
                status: status,
                openedAt: openedAt,
                openingAmount: openingAmount,
                closedAt: closedAt,
                expectedCash: expectedCash,
                countedCash: countedCash,
                fromThisDevice: fromThisDevice,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> status = const Value.absent(),
                required int openedAt,
                required String openingAmount,
                Value<int?> closedAt = const Value.absent(),
                Value<String?> expectedCash = const Value.absent(),
                Value<String?> countedCash = const Value.absent(),
                Value<bool> fromThisDevice = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCashSessionsCompanion.insert(
                id: id,
                status: status,
                openedAt: openedAt,
                openingAmount: openingAmount,
                closedAt: closedAt,
                expectedCash: expectedCash,
                countedCash: countedCash,
                fromThisDevice: fromThisDevice,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalCashSessionsTable, LocalCashSession>(table),
                  BaseReferences<_$AppDatabase, $LocalCashSessionsTable, LocalCashSession>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalCashSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalCashSessionsTable,
      LocalCashSession,
      $$LocalCashSessionsTableFilterComposer,
      $$LocalCashSessionsTableOrderingComposer,
      $$LocalCashSessionsTableAnnotationComposer,
      $$LocalCashSessionsTableCreateCompanionBuilder,
      $$LocalCashSessionsTableUpdateCompanionBuilder,
      (LocalCashSession, BaseReferences<_$AppDatabase, $LocalCashSessionsTable, LocalCashSession>),
      LocalCashSession,
      PrefetchHooks Function()
    >;
typedef $$LocalPurchasesTableCreateCompanionBuilder = LocalPurchasesCompanion Function({
  required String id,
  required int occurredAt,
  required String total,
  required String paymentStatus,
  Value<String?> paymentMethod,
  Value<String> status,
  Value<int> rowid,
});
typedef $$LocalPurchasesTableUpdateCompanionBuilder = LocalPurchasesCompanion Function({
  Value<String> id,
  Value<int> occurredAt,
  Value<String> total,
  Value<String> paymentStatus,
  Value<String?> paymentMethod,
  Value<String> status,
  Value<int> rowid,
});

class $$LocalPurchasesTableFilterComposer extends Composer<_$AppDatabase, $LocalPurchasesTable> {
  $$LocalPurchasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentStatus =>
      $composableBuilder(column: $table.paymentStatus, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));
}

class $$LocalPurchasesTableOrderingComposer extends Composer<_$AppDatabase, $LocalPurchasesTable> {
  $$LocalPurchasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get total =>
      $composableBuilder(column: $table.total, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentStatus =>
      $composableBuilder(column: $table.paymentStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));
}

class $$LocalPurchasesTableAnnotationComposer extends Composer<_$AppDatabase, $LocalPurchasesTable> {
  $$LocalPurchasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get total => $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get paymentStatus =>
      $composableBuilder(column: $table.paymentStatus, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$LocalPurchasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPurchasesTable,
          LocalPurchase,
          $$LocalPurchasesTableFilterComposer,
          $$LocalPurchasesTableOrderingComposer,
          $$LocalPurchasesTableAnnotationComposer,
          $$LocalPurchasesTableCreateCompanionBuilder,
          $$LocalPurchasesTableUpdateCompanionBuilder,
          (LocalPurchase, BaseReferences<_$AppDatabase, $LocalPurchasesTable, LocalPurchase>),
          LocalPurchase,
          PrefetchHooks Function()
        > {
  $$LocalPurchasesTableTableManager(_$AppDatabase db, $LocalPurchasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalPurchasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalPurchasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalPurchasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> total = const Value.absent(),
                Value<String> paymentStatus = const Value.absent(),
                Value<String?> paymentMethod = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPurchasesCompanion(
                id: id,
                occurredAt: occurredAt,
                total: total,
                paymentStatus: paymentStatus,
                paymentMethod: paymentMethod,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int occurredAt,
                required String total,
                required String paymentStatus,
                Value<String?> paymentMethod = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPurchasesCompanion.insert(
                id: id,
                occurredAt: occurredAt,
                total: total,
                paymentStatus: paymentStatus,
                paymentMethod: paymentMethod,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPurchasesTable, LocalPurchase>(table),
                  BaseReferences<_$AppDatabase, $LocalPurchasesTable, LocalPurchase>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPurchasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPurchasesTable,
      LocalPurchase,
      $$LocalPurchasesTableFilterComposer,
      $$LocalPurchasesTableOrderingComposer,
      $$LocalPurchasesTableAnnotationComposer,
      $$LocalPurchasesTableCreateCompanionBuilder,
      $$LocalPurchasesTableUpdateCompanionBuilder,
      (LocalPurchase, BaseReferences<_$AppDatabase, $LocalPurchasesTable, LocalPurchase>),
      LocalPurchase,
      PrefetchHooks Function()
    >;
typedef $$LocalExpensesTableCreateCompanionBuilder = LocalExpensesCompanion Function({
  required String id,
  required String category,
  Value<String?> description,
  required String amount,
  required String paymentMethod,
  required int occurredAt,
  Value<String> status,
  Value<int> rowid,
});
typedef $$LocalExpensesTableUpdateCompanionBuilder = LocalExpensesCompanion Function({
  Value<String> id,
  Value<String> category,
  Value<String?> description,
  Value<String> amount,
  Value<String> paymentMethod,
  Value<int> occurredAt,
  Value<String> status,
  Value<int> rowid,
});

class $$LocalExpensesTableFilterComposer extends Composer<_$AppDatabase, $LocalExpensesTable> {
  $$LocalExpensesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));
}

class $$LocalExpensesTableOrderingComposer extends Composer<_$AppDatabase, $LocalExpensesTable> {
  $$LocalExpensesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));
}

class $$LocalExpensesTableAnnotationComposer extends Composer<_$AppDatabase, $LocalExpensesTable> {
  $$LocalExpensesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get description =>
      $composableBuilder(column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod =>
      $composableBuilder(column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<int> get occurredAt =>
      $composableBuilder(column: $table.occurredAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $$LocalExpensesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalExpensesTable,
          LocalExpense,
          $$LocalExpensesTableFilterComposer,
          $$LocalExpensesTableOrderingComposer,
          $$LocalExpensesTableAnnotationComposer,
          $$LocalExpensesTableCreateCompanionBuilder,
          $$LocalExpensesTableUpdateCompanionBuilder,
          (LocalExpense, BaseReferences<_$AppDatabase, $LocalExpensesTable, LocalExpense>),
          LocalExpense,
          PrefetchHooks Function()
        > {
  $$LocalExpensesTableTableManager(_$AppDatabase db, $LocalExpensesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LocalExpensesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$LocalExpensesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$LocalExpensesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> amount = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalExpensesCompanion(
                id: id,
                category: category,
                description: description,
                amount: amount,
                paymentMethod: paymentMethod,
                occurredAt: occurredAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String category,
                Value<String?> description = const Value.absent(),
                required String amount,
                required String paymentMethod,
                required int occurredAt,
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalExpensesCompanion.insert(
                id: id,
                category: category,
                description: description,
                amount: amount,
                paymentMethod: paymentMethod,
                occurredAt: occurredAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalExpensesTable, LocalExpense>(table),
                  BaseReferences<_$AppDatabase, $LocalExpensesTable, LocalExpense>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalExpensesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalExpensesTable,
      LocalExpense,
      $$LocalExpensesTableFilterComposer,
      $$LocalExpensesTableOrderingComposer,
      $$LocalExpensesTableAnnotationComposer,
      $$LocalExpensesTableCreateCompanionBuilder,
      $$LocalExpensesTableUpdateCompanionBuilder,
      (LocalExpense, BaseReferences<_$AppDatabase, $LocalExpensesTable, LocalExpense>),
      LocalExpense,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$OutboxTableTableManager get outbox => $$OutboxTableTableManager(_db, _db.outbox);
  $$LocalCountersTableTableManager get localCounters =>
      $$LocalCountersTableTableManager(_db, _db.localCounters);
  $$AppStateTableTableManager get appState => $$AppStateTableTableManager(_db, _db.appState);
  $$LocalProductsTableTableManager get localProducts =>
      $$LocalProductsTableTableManager(_db, _db.localProducts);
  $$LocalVariantsTableTableManager get localVariants =>
      $$LocalVariantsTableTableManager(_db, _db.localVariants);
  $$LocalStockTableTableManager get localStock => $$LocalStockTableTableManager(_db, _db.localStock);
  $$LocalSalesTableTableManager get localSales => $$LocalSalesTableTableManager(_db, _db.localSales);
  $$LocalSaleItemsTableTableManager get localSaleItems =>
      $$LocalSaleItemsTableTableManager(_db, _db.localSaleItems);
  $$LocalPaymentsTableTableManager get localPayments =>
      $$LocalPaymentsTableTableManager(_db, _db.localPayments);
  $$LocalCustomersTableTableManager get localCustomers =>
      $$LocalCustomersTableTableManager(_db, _db.localCustomers);
  $$LocalAccountPaymentsTableTableManager get localAccountPayments =>
      $$LocalAccountPaymentsTableTableManager(_db, _db.localAccountPayments);
  $$LocalCashSessionsTableTableManager get localCashSessions =>
      $$LocalCashSessionsTableTableManager(_db, _db.localCashSessions);
  $$LocalPurchasesTableTableManager get localPurchases =>
      $$LocalPurchasesTableTableManager(_db, _db.localPurchases);
  $$LocalExpensesTableTableManager get localExpenses =>
      $$LocalExpensesTableTableManager(_db, _db.localExpenses);
}
