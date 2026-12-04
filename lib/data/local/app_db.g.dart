// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_db.dart';

// ignore_for_file: type=lint
class $BabyProfilesTable extends BabyProfiles
    with TableInfo<$BabyProfilesTable, BabyProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BabyProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _birthDateMeta =
      const VerificationMeta('birthDate');
  @override
  late final GeneratedColumn<int> birthDate = GeneratedColumn<int>(
      'birth_date', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
      'is_active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
      defaultValue: const Constant(true));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, birthDate, isActive, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'baby_profiles';
  @override
  VerificationContext validateIntegrity(Insertable<BabyProfile> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('birth_date')) {
      context.handle(_birthDateMeta,
          birthDate.isAcceptableOrUnknown(data['birth_date']!, _birthDateMeta));
    } else if (isInserting) {
      context.missing(_birthDateMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BabyProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BabyProfile(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      birthDate: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}birth_date'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $BabyProfilesTable createAlias(String alias) {
    return $BabyProfilesTable(attachedDatabase, alias);
  }
}

class BabyProfile extends DataClass implements Insertable<BabyProfile> {
  final String id;
  final String name;
  final int birthDate;
  final bool isActive;

  /// Epoch ms of the last **edit of the baby itself** — a rename, a corrected
  /// birth date. Schema v15 (Phase A, `PLAN-sync-phase-a.md` §3).
  ///
  /// This is not a "row was touched" column, and the difference is load-bearing
  /// (`PLAN-v1.5.0.md` D10): `is_active` says which baby *this phone* is
  /// showing, so `setActiveProfile` and the B31 self-heal deliberately do **not**
  /// stamp it. Were they to stamp it, a parent tapping the other baby's name at
  /// 11:00 would make this row "newer" than a rename performed on the other
  /// phone at 10:00, and latest-write-wins would push the old name back across —
  /// a tap undoing data on a device that is not in the room.
  ///
  /// No Drift default, on purpose (`PLAN-v1.5.0.md` D12, the `unit` precedent
  /// below): the insert companion then *requires* the value, so no write path
  /// can leave the poison `0` behind, which would lose every comparison to a
  /// file silently. The `DEFAULT 0` exists only in the v15 `ALTER TABLE`, where
  /// SQLite needs one to touch a populated table at all; the backfill removes it
  /// and the migration test asserts that it did.
  final int updatedAt;
  const BabyProfile(
      {required this.id,
      required this.name,
      required this.birthDate,
      required this.isActive,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['birth_date'] = Variable<int>(birthDate);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BabyProfilesCompanion toCompanion(bool nullToAbsent) {
    return BabyProfilesCompanion(
      id: Value(id),
      name: Value(name),
      birthDate: Value(birthDate),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory BabyProfile.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BabyProfile(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      birthDate: serializer.fromJson<int>(json['birthDate']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'birthDate': serializer.toJson<int>(birthDate),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BabyProfile copyWith(
          {String? id,
          String? name,
          int? birthDate,
          bool? isActive,
          int? updatedAt}) =>
      BabyProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        birthDate: birthDate ?? this.birthDate,
        isActive: isActive ?? this.isActive,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  BabyProfile copyWithCompanion(BabyProfilesCompanion data) {
    return BabyProfile(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      birthDate: data.birthDate.present ? data.birthDate.value : this.birthDate,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BabyProfile(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('birthDate: $birthDate, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, birthDate, isActive, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BabyProfile &&
          other.id == this.id &&
          other.name == this.name &&
          other.birthDate == this.birthDate &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class BabyProfilesCompanion extends UpdateCompanion<BabyProfile> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> birthDate;
  final Value<bool> isActive;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const BabyProfilesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.birthDate = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BabyProfilesCompanion.insert({
    required String id,
    required String name,
    required int birthDate,
    this.isActive = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        birthDate = Value(birthDate),
        updatedAt = Value(updatedAt);
  static Insertable<BabyProfile> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? birthDate,
    Expression<bool>? isActive,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (birthDate != null) 'birth_date': birthDate,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BabyProfilesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? birthDate,
      Value<bool>? isActive,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return BabyProfilesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      birthDate: birthDate ?? this.birthDate,
      isActive: isActive ?? this.isActive,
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
    if (birthDate.present) {
      map['birth_date'] = Variable<int>(birthDate.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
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
    return (StringBuffer('BabyProfilesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('birthDate: $birthDate, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackingEventsTable extends TrackingEvents
    with TableInfo<$TrackingEventsTable, TrackingEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackingEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _durationMeta =
      const VerificationMeta('duration');
  @override
  late final GeneratedColumn<double> duration = GeneratedColumn<double>(
      'duration', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _subtypeMeta =
      const VerificationMeta('subtype');
  @override
  late final GeneratedColumn<String> subtype = GeneratedColumn<String>(
      'subtype', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _wasteTypeMeta =
      const VerificationMeta('wasteType');
  @override
  late final GeneratedColumn<String> wasteType = GeneratedColumn<String>(
      'waste_type', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
      'color', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _textureMeta =
      const VerificationMeta('texture');
  @override
  late final GeneratedColumn<String> texture = GeneratedColumn<String>(
      'texture', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _quantityMeta =
      const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
      'quantity', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
      'unit', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
      'uuid', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        type,
        timestamp,
        duration,
        subtype,
        notes,
        wasteType,
        color,
        texture,
        babyId,
        quantity,
        unit,
        uuid,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracking_events';
  @override
  VerificationContext validateIntegrity(Insertable<TrackingEvent> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('duration')) {
      context.handle(_durationMeta,
          duration.isAcceptableOrUnknown(data['duration']!, _durationMeta));
    }
    if (data.containsKey('subtype')) {
      context.handle(_subtypeMeta,
          subtype.isAcceptableOrUnknown(data['subtype']!, _subtypeMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('waste_type')) {
      context.handle(_wasteTypeMeta,
          wasteType.isAcceptableOrUnknown(data['waste_type']!, _wasteTypeMeta));
    }
    if (data.containsKey('color')) {
      context.handle(
          _colorMeta, color.isAcceptableOrUnknown(data['color']!, _colorMeta));
    }
    if (data.containsKey('texture')) {
      context.handle(_textureMeta,
          texture.isAcceptableOrUnknown(data['texture']!, _textureMeta));
    }
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta,
          quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    }
    if (data.containsKey('unit')) {
      context.handle(
          _unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
          _uuidMeta, uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta));
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackingEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackingEvent(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}timestamp'])!,
      duration: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}duration']),
      subtype: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subtype']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      wasteType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}waste_type']),
      color: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}color']),
      texture: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}texture']),
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id']),
      quantity: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}quantity']),
      unit: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      uuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}uuid'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $TrackingEventsTable createAlias(String alias) {
    return $TrackingEventsTable(attachedDatabase, alias);
  }
}

class TrackingEvent extends DataClass implements Insertable<TrackingEvent> {
  final int id;
  final String type;
  final DateTime timestamp;
  final double? duration;
  final String? subtype;
  final String? notes;
  final String? wasteType;
  final String? color;
  final String? texture;
  final String? babyId;
  final double? quantity;

  /// Unit of [quantity] — `ml` | `min` | `g`. Schema v12.
  ///
  /// NOT NULL with **no Drift-side default**, on purpose: a default would let
  /// an insert silently write `ml` next to a nap recorded in minutes — exactly
  /// the false health figure this column exists to prevent. Without a default,
  /// `TrackingEventsCompanion.insert` only compiles when the caller names the
  /// unit. The `DEFAULT 'ml'` in the v12 `ALTER TABLE` statement is migration
  /// backfill only: it populates the rows that already existed on disk.
  final String unit;

  /// ── Phase A: cross-device identity, write stamp, tombstone (schema v15) ──
  ///
  /// `uuid` exists because the primary key cannot serve: `id` is a local
  /// autoincrement exported verbatim, so two phones both tracking this baby each
  /// hold an event 47, an event 48 … and a merge cannot tell a copy from a second
  /// event (plan §0 fact 2). Identity therefore travels beside the key, never in
  /// it — which is also what lets the merge insert a file row under a new local
  /// id without losing anything (D1).
  ///
  /// Random v4 from `newUuid()`, generated where the row is born, **never derived
  /// from content**: a deterministic id would be a stable fingerprint of a named
  /// infant, and a derived value breaks the moment the content changes.
  ///
  /// No Drift default (`PLAN-v1.5.0.md` D12): the insert companion requires the
  /// caller to name it, so the migration sentinel `''` cannot be written by an
  /// application code path — and `''` is the one value the UNIQUE index below
  /// would collide on the instant a second un-stamped row appears.
  final String uuid;

  /// Epoch ms of the last write to this row. The whole conflict rule is a
  /// comparison of this number (D3), so `0` means "older than anything" — which
  /// is why no insert may leave it unset.
  final int updatedAt;

  /// The parent's delete, `null` = the row is alive (D4).
  ///
  /// A delete stops being an erasure and becomes a fact that can travel: the
  /// merge applies a file tombstone to a local row, and the symmetric case — file
  /// row alive and newer than the local tombstone — **restores** it. That is the
  /// only way a deletion loses, and it is documented behaviour, not an accident of
  /// the algorithm.
  ///
  /// Reads that serve the UI or reminder logic must filter this column
  /// (`deleted_at IS NULL`); the `getAll*` reads deliberately do **not**, because a
  /// tombstone that cannot be exported cannot propagate. The convention and the two
  /// highest-risk unfiltered reads are in `SYNC-AUDIT-v150.md` §2 — a deleted event
  /// that still settles a reminder is a B31-class silent failure.
  final int? deletedAt;
  const TrackingEvent(
      {required this.id,
      required this.type,
      required this.timestamp,
      this.duration,
      this.subtype,
      this.notes,
      this.wasteType,
      this.color,
      this.texture,
      this.babyId,
      this.quantity,
      required this.unit,
      required this.uuid,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['timestamp'] = Variable<DateTime>(timestamp);
    if (!nullToAbsent || duration != null) {
      map['duration'] = Variable<double>(duration);
    }
    if (!nullToAbsent || subtype != null) {
      map['subtype'] = Variable<String>(subtype);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || wasteType != null) {
      map['waste_type'] = Variable<String>(wasteType);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<String>(color);
    }
    if (!nullToAbsent || texture != null) {
      map['texture'] = Variable<String>(texture);
    }
    if (!nullToAbsent || babyId != null) {
      map['baby_id'] = Variable<String>(babyId);
    }
    if (!nullToAbsent || quantity != null) {
      map['quantity'] = Variable<double>(quantity);
    }
    map['unit'] = Variable<String>(unit);
    map['uuid'] = Variable<String>(uuid);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  TrackingEventsCompanion toCompanion(bool nullToAbsent) {
    return TrackingEventsCompanion(
      id: Value(id),
      type: Value(type),
      timestamp: Value(timestamp),
      duration: duration == null && nullToAbsent
          ? const Value.absent()
          : Value(duration),
      subtype: subtype == null && nullToAbsent
          ? const Value.absent()
          : Value(subtype),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      wasteType: wasteType == null && nullToAbsent
          ? const Value.absent()
          : Value(wasteType),
      color:
          color == null && nullToAbsent ? const Value.absent() : Value(color),
      texture: texture == null && nullToAbsent
          ? const Value.absent()
          : Value(texture),
      babyId:
          babyId == null && nullToAbsent ? const Value.absent() : Value(babyId),
      quantity: quantity == null && nullToAbsent
          ? const Value.absent()
          : Value(quantity),
      unit: Value(unit),
      uuid: Value(uuid),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory TrackingEvent.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackingEvent(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      duration: serializer.fromJson<double?>(json['duration']),
      subtype: serializer.fromJson<String?>(json['subtype']),
      notes: serializer.fromJson<String?>(json['notes']),
      wasteType: serializer.fromJson<String?>(json['wasteType']),
      color: serializer.fromJson<String?>(json['color']),
      texture: serializer.fromJson<String?>(json['texture']),
      babyId: serializer.fromJson<String?>(json['babyId']),
      quantity: serializer.fromJson<double?>(json['quantity']),
      unit: serializer.fromJson<String>(json['unit']),
      uuid: serializer.fromJson<String>(json['uuid']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'duration': serializer.toJson<double?>(duration),
      'subtype': serializer.toJson<String?>(subtype),
      'notes': serializer.toJson<String?>(notes),
      'wasteType': serializer.toJson<String?>(wasteType),
      'color': serializer.toJson<String?>(color),
      'texture': serializer.toJson<String?>(texture),
      'babyId': serializer.toJson<String?>(babyId),
      'quantity': serializer.toJson<double?>(quantity),
      'unit': serializer.toJson<String>(unit),
      'uuid': serializer.toJson<String>(uuid),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  TrackingEvent copyWith(
          {int? id,
          String? type,
          DateTime? timestamp,
          Value<double?> duration = const Value.absent(),
          Value<String?> subtype = const Value.absent(),
          Value<String?> notes = const Value.absent(),
          Value<String?> wasteType = const Value.absent(),
          Value<String?> color = const Value.absent(),
          Value<String?> texture = const Value.absent(),
          Value<String?> babyId = const Value.absent(),
          Value<double?> quantity = const Value.absent(),
          String? unit,
          String? uuid,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      TrackingEvent(
        id: id ?? this.id,
        type: type ?? this.type,
        timestamp: timestamp ?? this.timestamp,
        duration: duration.present ? duration.value : this.duration,
        subtype: subtype.present ? subtype.value : this.subtype,
        notes: notes.present ? notes.value : this.notes,
        wasteType: wasteType.present ? wasteType.value : this.wasteType,
        color: color.present ? color.value : this.color,
        texture: texture.present ? texture.value : this.texture,
        babyId: babyId.present ? babyId.value : this.babyId,
        quantity: quantity.present ? quantity.value : this.quantity,
        unit: unit ?? this.unit,
        uuid: uuid ?? this.uuid,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  TrackingEvent copyWithCompanion(TrackingEventsCompanion data) {
    return TrackingEvent(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      duration: data.duration.present ? data.duration.value : this.duration,
      subtype: data.subtype.present ? data.subtype.value : this.subtype,
      notes: data.notes.present ? data.notes.value : this.notes,
      wasteType: data.wasteType.present ? data.wasteType.value : this.wasteType,
      color: data.color.present ? data.color.value : this.color,
      texture: data.texture.present ? data.texture.value : this.texture,
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackingEvent(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('timestamp: $timestamp, ')
          ..write('duration: $duration, ')
          ..write('subtype: $subtype, ')
          ..write('notes: $notes, ')
          ..write('wasteType: $wasteType, ')
          ..write('color: $color, ')
          ..write('texture: $texture, ')
          ..write('babyId: $babyId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      type,
      timestamp,
      duration,
      subtype,
      notes,
      wasteType,
      color,
      texture,
      babyId,
      quantity,
      unit,
      uuid,
      updatedAt,
      deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackingEvent &&
          other.id == this.id &&
          other.type == this.type &&
          other.timestamp == this.timestamp &&
          other.duration == this.duration &&
          other.subtype == this.subtype &&
          other.notes == this.notes &&
          other.wasteType == this.wasteType &&
          other.color == this.color &&
          other.texture == this.texture &&
          other.babyId == this.babyId &&
          other.quantity == this.quantity &&
          other.unit == this.unit &&
          other.uuid == this.uuid &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class TrackingEventsCompanion extends UpdateCompanion<TrackingEvent> {
  final Value<int> id;
  final Value<String> type;
  final Value<DateTime> timestamp;
  final Value<double?> duration;
  final Value<String?> subtype;
  final Value<String?> notes;
  final Value<String?> wasteType;
  final Value<String?> color;
  final Value<String?> texture;
  final Value<String?> babyId;
  final Value<double?> quantity;
  final Value<String> unit;
  final Value<String> uuid;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  const TrackingEventsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.duration = const Value.absent(),
    this.subtype = const Value.absent(),
    this.notes = const Value.absent(),
    this.wasteType = const Value.absent(),
    this.color = const Value.absent(),
    this.texture = const Value.absent(),
    this.babyId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.uuid = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  TrackingEventsCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required DateTime timestamp,
    this.duration = const Value.absent(),
    this.subtype = const Value.absent(),
    this.notes = const Value.absent(),
    this.wasteType = const Value.absent(),
    this.color = const Value.absent(),
    this.texture = const Value.absent(),
    this.babyId = const Value.absent(),
    this.quantity = const Value.absent(),
    required String unit,
    required String uuid,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
  })  : type = Value(type),
        timestamp = Value(timestamp),
        unit = Value(unit),
        uuid = Value(uuid),
        updatedAt = Value(updatedAt);
  static Insertable<TrackingEvent> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<DateTime>? timestamp,
    Expression<double>? duration,
    Expression<String>? subtype,
    Expression<String>? notes,
    Expression<String>? wasteType,
    Expression<String>? color,
    Expression<String>? texture,
    Expression<String>? babyId,
    Expression<double>? quantity,
    Expression<String>? unit,
    Expression<String>? uuid,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (timestamp != null) 'timestamp': timestamp,
      if (duration != null) 'duration': duration,
      if (subtype != null) 'subtype': subtype,
      if (notes != null) 'notes': notes,
      if (wasteType != null) 'waste_type': wasteType,
      if (color != null) 'color': color,
      if (texture != null) 'texture': texture,
      if (babyId != null) 'baby_id': babyId,
      if (quantity != null) 'quantity': quantity,
      if (unit != null) 'unit': unit,
      if (uuid != null) 'uuid': uuid,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  TrackingEventsCompanion copyWith(
      {Value<int>? id,
      Value<String>? type,
      Value<DateTime>? timestamp,
      Value<double?>? duration,
      Value<String?>? subtype,
      Value<String?>? notes,
      Value<String?>? wasteType,
      Value<String?>? color,
      Value<String?>? texture,
      Value<String?>? babyId,
      Value<double?>? quantity,
      Value<String>? unit,
      Value<String>? uuid,
      Value<int>? updatedAt,
      Value<int?>? deletedAt}) {
    return TrackingEventsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      duration: duration ?? this.duration,
      subtype: subtype ?? this.subtype,
      notes: notes ?? this.notes,
      wasteType: wasteType ?? this.wasteType,
      color: color ?? this.color,
      texture: texture ?? this.texture,
      babyId: babyId ?? this.babyId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      uuid: uuid ?? this.uuid,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (duration.present) {
      map['duration'] = Variable<double>(duration.value);
    }
    if (subtype.present) {
      map['subtype'] = Variable<String>(subtype.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (wasteType.present) {
      map['waste_type'] = Variable<String>(wasteType.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (texture.present) {
      map['texture'] = Variable<String>(texture.value);
    }
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackingEventsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('timestamp: $timestamp, ')
          ..write('duration: $duration, ')
          ..write('subtype: $subtype, ')
          ..write('notes: $notes, ')
          ..write('wasteType: $wasteType, ')
          ..write('color: $color, ')
          ..write('texture: $texture, ')
          ..write('babyId: $babyId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $ReminderDismissalsTable extends ReminderDismissals
    with TableInfo<$ReminderDismissalsTable, ReminderDismissal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderDismissalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(db_const.sharedBabyId));
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dismissedAtMeta =
      const VerificationMeta('dismissedAt');
  @override
  late final GeneratedColumn<DateTime> dismissedAt = GeneratedColumn<DateTime>(
      'dismissed_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [babyId, itemId, dismissedAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_dismissals';
  @override
  VerificationContext validateIntegrity(Insertable<ReminderDismissal> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('dismissed_at')) {
      context.handle(
          _dismissedAtMeta,
          dismissedAt.isAcceptableOrUnknown(
              data['dismissed_at']!, _dismissedAtMeta));
    } else if (isInserting) {
      context.missing(_dismissedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {babyId, itemId};
  @override
  ReminderDismissal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderDismissal(
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      dismissedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}dismissed_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ReminderDismissalsTable createAlias(String alias) {
    return $ReminderDismissalsTable(attachedDatabase, alias);
  }
}

class ReminderDismissal extends DataClass
    implements Insertable<ReminderDismissal> {
  /// NOT NULL, `''` = installation without a profile (sentinel [db_const.sharedBabyId]).
  final String babyId;
  final String itemId;
  final DateTime dismissedAt;

  /// Epoch ms of the last write (schema v15). Identity is already the primary key,
  /// so this row needs no `uuid` (plan §3); it needs the stamp because the merge
  /// resolves two devices dismissing the same `(baby, item)` by comparing it (D3).
  final int updatedAt;
  const ReminderDismissal(
      {required this.babyId,
      required this.itemId,
      required this.dismissedAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['baby_id'] = Variable<String>(babyId);
    map['item_id'] = Variable<String>(itemId);
    map['dismissed_at'] = Variable<DateTime>(dismissedAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReminderDismissalsCompanion toCompanion(bool nullToAbsent) {
    return ReminderDismissalsCompanion(
      babyId: Value(babyId),
      itemId: Value(itemId),
      dismissedAt: Value(dismissedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReminderDismissal.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderDismissal(
      babyId: serializer.fromJson<String>(json['babyId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      dismissedAt: serializer.fromJson<DateTime>(json['dismissedAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'babyId': serializer.toJson<String>(babyId),
      'itemId': serializer.toJson<String>(itemId),
      'dismissedAt': serializer.toJson<DateTime>(dismissedAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReminderDismissal copyWith(
          {String? babyId,
          String? itemId,
          DateTime? dismissedAt,
          int? updatedAt}) =>
      ReminderDismissal(
        babyId: babyId ?? this.babyId,
        itemId: itemId ?? this.itemId,
        dismissedAt: dismissedAt ?? this.dismissedAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ReminderDismissal copyWithCompanion(ReminderDismissalsCompanion data) {
    return ReminderDismissal(
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      dismissedAt:
          data.dismissedAt.present ? data.dismissedAt.value : this.dismissedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderDismissal(')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(babyId, itemId, dismissedAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderDismissal &&
          other.babyId == this.babyId &&
          other.itemId == this.itemId &&
          other.dismissedAt == this.dismissedAt &&
          other.updatedAt == this.updatedAt);
}

class ReminderDismissalsCompanion extends UpdateCompanion<ReminderDismissal> {
  final Value<String> babyId;
  final Value<String> itemId;
  final Value<DateTime> dismissedAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReminderDismissalsCompanion({
    this.babyId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderDismissalsCompanion.insert({
    this.babyId = const Value.absent(),
    required String itemId,
    required DateTime dismissedAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : itemId = Value(itemId),
        dismissedAt = Value(dismissedAt),
        updatedAt = Value(updatedAt);
  static Insertable<ReminderDismissal> custom({
    Expression<String>? babyId,
    Expression<String>? itemId,
    Expression<DateTime>? dismissedAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (babyId != null) 'baby_id': babyId,
      if (itemId != null) 'item_id': itemId,
      if (dismissedAt != null) 'dismissed_at': dismissedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderDismissalsCompanion copyWith(
      {Value<String>? babyId,
      Value<String>? itemId,
      Value<DateTime>? dismissedAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return ReminderDismissalsCompanion(
      babyId: babyId ?? this.babyId,
      itemId: itemId ?? this.itemId,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (dismissedAt.present) {
      map['dismissed_at'] = Variable<DateTime>(dismissedAt.value);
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
    return (StringBuffer('ReminderDismissalsCompanion(')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReminderSettingsTable extends ReminderSettings
    with TableInfo<$ReminderSettingsTable, ReminderSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(db_const.sharedBabyId));
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _enabledMeta =
      const VerificationMeta('enabled');
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
      'enabled', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("enabled" IN (0, 1))'));
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
      'frequency', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _intervalDaysMeta =
      const VerificationMeta('intervalDays');
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
      'interval_days', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _frequencyDateMeta =
      const VerificationMeta('frequencyDate');
  @override
  late final GeneratedColumn<String> frequencyDate = GeneratedColumn<String>(
      'frequency_date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _endDateMeta =
      const VerificationMeta('endDate');
  @override
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
      'end_date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _endAgeMonthsMeta =
      const VerificationMeta('endAgeMonths');
  @override
  late final GeneratedColumn<int> endAgeMonths = GeneratedColumn<int>(
      'end_age_months', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _removedMeta =
      const VerificationMeta('removed');
  @override
  late final GeneratedColumn<bool> removed = GeneratedColumn<bool>(
      'removed', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("removed" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        babyId,
        itemId,
        enabled,
        time,
        label,
        frequency,
        intervalDays,
        frequencyDate,
        endDate,
        endAgeMonths,
        removed,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_settings';
  @override
  VerificationContext validateIntegrity(Insertable<ReminderSetting> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(_enabledMeta,
          enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta));
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    }
    if (data.containsKey('interval_days')) {
      context.handle(
          _intervalDaysMeta,
          intervalDays.isAcceptableOrUnknown(
              data['interval_days']!, _intervalDaysMeta));
    }
    if (data.containsKey('frequency_date')) {
      context.handle(
          _frequencyDateMeta,
          frequencyDate.isAcceptableOrUnknown(
              data['frequency_date']!, _frequencyDateMeta));
    }
    if (data.containsKey('end_date')) {
      context.handle(_endDateMeta,
          endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta));
    }
    if (data.containsKey('end_age_months')) {
      context.handle(
          _endAgeMonthsMeta,
          endAgeMonths.isAcceptableOrUnknown(
              data['end_age_months']!, _endAgeMonthsMeta));
    }
    if (data.containsKey('removed')) {
      context.handle(_removedMeta,
          removed.isAcceptableOrUnknown(data['removed']!, _removedMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {babyId, itemId};
  @override
  ReminderSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderSetting(
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      enabled: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}enabled'])!,
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time']),
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label']),
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency']),
      intervalDays: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interval_days']),
      frequencyDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency_date']),
      endDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_date']),
      endAgeMonths: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}end_age_months']),
      removed: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}removed'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ReminderSettingsTable createAlias(String alias) {
    return $ReminderSettingsTable(attachedDatabase, alias);
  }
}

class ReminderSetting extends DataClass implements Insertable<ReminderSetting> {
  /// NOT NULL, `''` = installation without a profile (sentinel [db_const.sharedBabyId]).
  final String babyId;
  final String itemId;
  final bool enabled;

  /// Per-reminder notification hour, `'HH:mm'` (B30). `null` = inherit the
  /// global `app_settings` `notification_time_of_day` value.
  final String? time;

  /// Preset label override written by the parent (B33). `null` = the preset's
  /// own localized label. Custom reminders keep their label in
  /// [CustomReminders.label] and never use this column.
  final String? label;

  /// Frequency override, a `db_const` frequency code (B33). `null` = the
  /// preset's own frequency.
  final String? frequency;

  /// The `every_n_days` value, paired with [frequency] (B33).
  final int? intervalDays;

  /// The one-shot's **occurrence** date, `'yyyy-MM-dd'` — only meaningful when
  /// [frequency] is `one_time` (B33/D-R5). Not an end: see [endDate].
  final String? frequencyDate;

  /// `'until a date'` — inclusive last day the series may fire, `'yyyy-MM-dd'`
  /// (D-R5). Mutually exclusive with [endAgeMonths] and with a `one_time`
  /// [frequency]; enforced at write and at import, not by the schema.
  final String? endDate;

  /// `'until an age'` — canonical whole months (0–180) resolved **at read time**
  /// against the baby's birthdate, so a corrected birthdate moves the end
  /// (D-R5). Mutually exclusive with [endDate] and with a `one_time` [frequency].
  final int? endAgeMonths;

  /// B33/D-R2: the third state. `true` = the parent **removed** this preset —
  /// hidden from the settings list and the home section, never due, no OS
  /// notification, restorable from the Removed section. Distinct from
  /// [enabled] = `false`, which means "off but visible and re-enableable".
  final bool removed;

  /// Epoch ms of the last write (schema v15). No `uuid`: the primary key
  /// `(baby_id, item_id)` is already stable across devices for **preset** items,
  /// which is most of this table's population.
  ///
  /// The exception is a `custom_<id>` row, whose `item_id` carries a **local**
  /// autoincrement id — so the merge re-keys those rows through the custom
  /// reminder's uuid instead of trusting the key (`PLAN-v1.5.0.md` D17). Without
  /// the re-key, one reminder's switch, label and end land on a *different*
  /// reminder on the other phone.
  final int updatedAt;
  const ReminderSetting(
      {required this.babyId,
      required this.itemId,
      required this.enabled,
      this.time,
      this.label,
      this.frequency,
      this.intervalDays,
      this.frequencyDate,
      this.endDate,
      this.endAgeMonths,
      required this.removed,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['baby_id'] = Variable<String>(babyId);
    map['item_id'] = Variable<String>(itemId);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    if (!nullToAbsent || frequency != null) {
      map['frequency'] = Variable<String>(frequency);
    }
    if (!nullToAbsent || intervalDays != null) {
      map['interval_days'] = Variable<int>(intervalDays);
    }
    if (!nullToAbsent || frequencyDate != null) {
      map['frequency_date'] = Variable<String>(frequencyDate);
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(endDate);
    }
    if (!nullToAbsent || endAgeMonths != null) {
      map['end_age_months'] = Variable<int>(endAgeMonths);
    }
    map['removed'] = Variable<bool>(removed);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ReminderSettingsCompanion toCompanion(bool nullToAbsent) {
    return ReminderSettingsCompanion(
      babyId: Value(babyId),
      itemId: Value(itemId),
      enabled: Value(enabled),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      label:
          label == null && nullToAbsent ? const Value.absent() : Value(label),
      frequency: frequency == null && nullToAbsent
          ? const Value.absent()
          : Value(frequency),
      intervalDays: intervalDays == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalDays),
      frequencyDate: frequencyDate == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      endAgeMonths: endAgeMonths == null && nullToAbsent
          ? const Value.absent()
          : Value(endAgeMonths),
      removed: Value(removed),
      updatedAt: Value(updatedAt),
    );
  }

  factory ReminderSetting.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderSetting(
      babyId: serializer.fromJson<String>(json['babyId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      time: serializer.fromJson<String?>(json['time']),
      label: serializer.fromJson<String?>(json['label']),
      frequency: serializer.fromJson<String?>(json['frequency']),
      intervalDays: serializer.fromJson<int?>(json['intervalDays']),
      frequencyDate: serializer.fromJson<String?>(json['frequencyDate']),
      endDate: serializer.fromJson<String?>(json['endDate']),
      endAgeMonths: serializer.fromJson<int?>(json['endAgeMonths']),
      removed: serializer.fromJson<bool>(json['removed']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'babyId': serializer.toJson<String>(babyId),
      'itemId': serializer.toJson<String>(itemId),
      'enabled': serializer.toJson<bool>(enabled),
      'time': serializer.toJson<String?>(time),
      'label': serializer.toJson<String?>(label),
      'frequency': serializer.toJson<String?>(frequency),
      'intervalDays': serializer.toJson<int?>(intervalDays),
      'frequencyDate': serializer.toJson<String?>(frequencyDate),
      'endDate': serializer.toJson<String?>(endDate),
      'endAgeMonths': serializer.toJson<int?>(endAgeMonths),
      'removed': serializer.toJson<bool>(removed),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ReminderSetting copyWith(
          {String? babyId,
          String? itemId,
          bool? enabled,
          Value<String?> time = const Value.absent(),
          Value<String?> label = const Value.absent(),
          Value<String?> frequency = const Value.absent(),
          Value<int?> intervalDays = const Value.absent(),
          Value<String?> frequencyDate = const Value.absent(),
          Value<String?> endDate = const Value.absent(),
          Value<int?> endAgeMonths = const Value.absent(),
          bool? removed,
          int? updatedAt}) =>
      ReminderSetting(
        babyId: babyId ?? this.babyId,
        itemId: itemId ?? this.itemId,
        enabled: enabled ?? this.enabled,
        time: time.present ? time.value : this.time,
        label: label.present ? label.value : this.label,
        frequency: frequency.present ? frequency.value : this.frequency,
        intervalDays:
            intervalDays.present ? intervalDays.value : this.intervalDays,
        frequencyDate:
            frequencyDate.present ? frequencyDate.value : this.frequencyDate,
        endDate: endDate.present ? endDate.value : this.endDate,
        endAgeMonths:
            endAgeMonths.present ? endAgeMonths.value : this.endAgeMonths,
        removed: removed ?? this.removed,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ReminderSetting copyWithCompanion(ReminderSettingsCompanion data) {
    return ReminderSetting(
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      time: data.time.present ? data.time.value : this.time,
      label: data.label.present ? data.label.value : this.label,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      frequencyDate: data.frequencyDate.present
          ? data.frequencyDate.value
          : this.frequencyDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      endAgeMonths: data.endAgeMonths.present
          ? data.endAgeMonths.value
          : this.endAgeMonths,
      removed: data.removed.present ? data.removed.value : this.removed,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderSetting(')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('enabled: $enabled, ')
          ..write('time: $time, ')
          ..write('label: $label, ')
          ..write('frequency: $frequency, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('frequencyDate: $frequencyDate, ')
          ..write('endDate: $endDate, ')
          ..write('endAgeMonths: $endAgeMonths, ')
          ..write('removed: $removed, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      babyId,
      itemId,
      enabled,
      time,
      label,
      frequency,
      intervalDays,
      frequencyDate,
      endDate,
      endAgeMonths,
      removed,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderSetting &&
          other.babyId == this.babyId &&
          other.itemId == this.itemId &&
          other.enabled == this.enabled &&
          other.time == this.time &&
          other.label == this.label &&
          other.frequency == this.frequency &&
          other.intervalDays == this.intervalDays &&
          other.frequencyDate == this.frequencyDate &&
          other.endDate == this.endDate &&
          other.endAgeMonths == this.endAgeMonths &&
          other.removed == this.removed &&
          other.updatedAt == this.updatedAt);
}

class ReminderSettingsCompanion extends UpdateCompanion<ReminderSetting> {
  final Value<String> babyId;
  final Value<String> itemId;
  final Value<bool> enabled;
  final Value<String?> time;
  final Value<String?> label;
  final Value<String?> frequency;
  final Value<int?> intervalDays;
  final Value<String?> frequencyDate;
  final Value<String?> endDate;
  final Value<int?> endAgeMonths;
  final Value<bool> removed;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ReminderSettingsCompanion({
    this.babyId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.time = const Value.absent(),
    this.label = const Value.absent(),
    this.frequency = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.frequencyDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endAgeMonths = const Value.absent(),
    this.removed = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReminderSettingsCompanion.insert({
    this.babyId = const Value.absent(),
    required String itemId,
    required bool enabled,
    this.time = const Value.absent(),
    this.label = const Value.absent(),
    this.frequency = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.frequencyDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.endAgeMonths = const Value.absent(),
    this.removed = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : itemId = Value(itemId),
        enabled = Value(enabled),
        updatedAt = Value(updatedAt);
  static Insertable<ReminderSetting> custom({
    Expression<String>? babyId,
    Expression<String>? itemId,
    Expression<bool>? enabled,
    Expression<String>? time,
    Expression<String>? label,
    Expression<String>? frequency,
    Expression<int>? intervalDays,
    Expression<String>? frequencyDate,
    Expression<String>? endDate,
    Expression<int>? endAgeMonths,
    Expression<bool>? removed,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (babyId != null) 'baby_id': babyId,
      if (itemId != null) 'item_id': itemId,
      if (enabled != null) 'enabled': enabled,
      if (time != null) 'time': time,
      if (label != null) 'label': label,
      if (frequency != null) 'frequency': frequency,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (frequencyDate != null) 'frequency_date': frequencyDate,
      if (endDate != null) 'end_date': endDate,
      if (endAgeMonths != null) 'end_age_months': endAgeMonths,
      if (removed != null) 'removed': removed,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReminderSettingsCompanion copyWith(
      {Value<String>? babyId,
      Value<String>? itemId,
      Value<bool>? enabled,
      Value<String?>? time,
      Value<String?>? label,
      Value<String?>? frequency,
      Value<int?>? intervalDays,
      Value<String?>? frequencyDate,
      Value<String?>? endDate,
      Value<int?>? endAgeMonths,
      Value<bool>? removed,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return ReminderSettingsCompanion(
      babyId: babyId ?? this.babyId,
      itemId: itemId ?? this.itemId,
      enabled: enabled ?? this.enabled,
      time: time ?? this.time,
      label: label ?? this.label,
      frequency: frequency ?? this.frequency,
      intervalDays: intervalDays ?? this.intervalDays,
      frequencyDate: frequencyDate ?? this.frequencyDate,
      endDate: endDate ?? this.endDate,
      endAgeMonths: endAgeMonths ?? this.endAgeMonths,
      removed: removed ?? this.removed,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (frequencyDate.present) {
      map['frequency_date'] = Variable<String>(frequencyDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (endAgeMonths.present) {
      map['end_age_months'] = Variable<int>(endAgeMonths.value);
    }
    if (removed.present) {
      map['removed'] = Variable<bool>(removed.value);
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
    return (StringBuffer('ReminderSettingsCompanion(')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('enabled: $enabled, ')
          ..write('time: $time, ')
          ..write('label: $label, ')
          ..write('frequency: $frequency, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('frequencyDate: $frequencyDate, ')
          ..write('endDate: $endDate, ')
          ..write('endAgeMonths: $endAgeMonths, ')
          ..write('removed: $removed, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomRemindersTable extends CustomReminders
    with TableInfo<$CustomRemindersTable, CustomReminder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomRemindersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(db_const.sharedBabyId));
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
      'label', aliasedName, false,
      additionalChecks:
          GeneratedColumn.checkTextLength(minTextLength: 1, maxTextLength: 60),
      type: DriftSqlType.string,
      requiredDuringInsert: true);
  static const VerificationMeta _subtypeValueMeta =
      const VerificationMeta('subtypeValue');
  @override
  late final GeneratedColumn<String> subtypeValue = GeneratedColumn<String>(
      'subtype_value', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
      'frequency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _intervalDaysMeta =
      const VerificationMeta('intervalDays');
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
      'interval_days', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _completionSourceMeta =
      const VerificationMeta('completionSource');
  @override
  late final GeneratedColumn<String> completionSource = GeneratedColumn<String>(
      'completion_source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(db_const.completionFromEvents));
  static const VerificationMeta _frequencyDateMeta =
      const VerificationMeta('frequencyDate');
  @override
  late final GeneratedColumn<String> frequencyDate = GeneratedColumn<String>(
      'frequency_date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
      'uuid', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        babyId,
        label,
        subtypeValue,
        frequency,
        intervalDays,
        completionSource,
        frequencyDate,
        uuid,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_reminders';
  @override
  VerificationContext validateIntegrity(Insertable<CustomReminder> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
          _labelMeta, label.isAcceptableOrUnknown(data['label']!, _labelMeta));
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('subtype_value')) {
      context.handle(
          _subtypeValueMeta,
          subtypeValue.isAcceptableOrUnknown(
              data['subtype_value']!, _subtypeValueMeta));
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
          _intervalDaysMeta,
          intervalDays.isAcceptableOrUnknown(
              data['interval_days']!, _intervalDaysMeta));
    }
    if (data.containsKey('completion_source')) {
      context.handle(
          _completionSourceMeta,
          completionSource.isAcceptableOrUnknown(
              data['completion_source']!, _completionSourceMeta));
    }
    if (data.containsKey('frequency_date')) {
      context.handle(
          _frequencyDateMeta,
          frequencyDate.isAcceptableOrUnknown(
              data['frequency_date']!, _frequencyDateMeta));
    }
    if (data.containsKey('uuid')) {
      context.handle(
          _uuidMeta, uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta));
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomReminder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomReminder(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id'])!,
      label: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}label'])!,
      subtypeValue: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}subtype_value']),
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency'])!,
      intervalDays: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}interval_days']),
      completionSource: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}completion_source'])!,
      frequencyDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}frequency_date']),
      uuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}uuid'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $CustomRemindersTable createAlias(String alias) {
    return $CustomRemindersTable(attachedDatabase, alias);
  }
}

class CustomReminder extends DataClass implements Insertable<CustomReminder> {
  final int id;

  /// NOT NULL, `''` = reminder created without a baby profile, visible only in
  /// the profileless scope. Rows inherited from v10 (before the table was
  /// scoped) keep this value and stay restorable: the import relies on the
  /// column, not on any transport mechanism.
  final String babyId;
  final String label;

  /// `null` = detached reminder: no related care, completed manually only.
  /// Otherwise a `HealthSubtype` value (`nasal_cleaning`, `umbilical_cleaning`,
  /// …): the absence of that care in `tracking_events` makes the reminder due.
  final String? subtypeValue;

  /// `daily` | `weekly` | `monthly` | `every_n_days` | `one_time` — see
  /// [CustomReminder] and the codes in `db_constants`.
  final String frequency;

  /// Only applicable for `every_n_days`:  The duration of the cycle in days.
  final int? intervalDays;

  /// `'from_events'` | `'manual'` — which determines whether the reminder is triggered automatically (D2).
  final String completionSource;

  /// Only applicable for `one_time` (B33 Part 1, D-R5 form 1): the occurrence day
  /// as `'yyyy-MM-dd'`.
  ///
  /// The frequency's parameter travels with the frequency — which is exactly how
  /// [intervalDays] already works for `every_n_days`. The alternative (a
  /// `custom_<id>` row in `reminder_settings`) would split one frequency across
  /// two tables and make this row non-self-contained for the backup, whose whole
  /// contract is that a section is read and replayed on its own.
  ///
  /// **Declared last, on purpose**: a column added by `ALTER TABLE` lands at the
  /// end of the physical row, and `schema_parity_test` compares fresh against
  /// migrated column-by-column in order. Declaring it in the "logical" place
  /// (beside `interval_days`) makes a fresh install and an upgraded one disagree
  /// on column order — a red test with no user-visible cause.
  final String? frequencyDate;

  /// ── Phase A identity / stamp / tombstone (schema v15) ──
  ///
  /// The same three columns and the same reasons as `TrackingEvents.uuid`,
  /// `.updatedAt` and `.deletedAt`. Appended **after** [frequencyDate] for the
  /// reason already recorded there: `ALTER TABLE` appends, and
  /// `schema_parity_test` compares column order between a fresh install and a
  /// migrated one.
  ///
  /// A tombstoned custom reminder is the one row whose invisibility has three
  /// places: it must stay out of the settings list, out of the home section **and
  /// out of the OS notification plan** — an armed notification for a reminder the
  /// parent deleted is as bad as rendering it (`SYNC-AUDIT-v150.md` §2 row 7).
  final String uuid;
  final int updatedAt;
  final int? deletedAt;
  const CustomReminder(
      {required this.id,
      required this.babyId,
      required this.label,
      this.subtypeValue,
      required this.frequency,
      this.intervalDays,
      required this.completionSource,
      this.frequencyDate,
      required this.uuid,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['baby_id'] = Variable<String>(babyId);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || subtypeValue != null) {
      map['subtype_value'] = Variable<String>(subtypeValue);
    }
    map['frequency'] = Variable<String>(frequency);
    if (!nullToAbsent || intervalDays != null) {
      map['interval_days'] = Variable<int>(intervalDays);
    }
    map['completion_source'] = Variable<String>(completionSource);
    if (!nullToAbsent || frequencyDate != null) {
      map['frequency_date'] = Variable<String>(frequencyDate);
    }
    map['uuid'] = Variable<String>(uuid);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  CustomRemindersCompanion toCompanion(bool nullToAbsent) {
    return CustomRemindersCompanion(
      id: Value(id),
      babyId: Value(babyId),
      label: Value(label),
      subtypeValue: subtypeValue == null && nullToAbsent
          ? const Value.absent()
          : Value(subtypeValue),
      frequency: Value(frequency),
      intervalDays: intervalDays == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalDays),
      completionSource: Value(completionSource),
      frequencyDate: frequencyDate == null && nullToAbsent
          ? const Value.absent()
          : Value(frequencyDate),
      uuid: Value(uuid),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory CustomReminder.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomReminder(
      id: serializer.fromJson<int>(json['id']),
      babyId: serializer.fromJson<String>(json['babyId']),
      label: serializer.fromJson<String>(json['label']),
      subtypeValue: serializer.fromJson<String?>(json['subtypeValue']),
      frequency: serializer.fromJson<String>(json['frequency']),
      intervalDays: serializer.fromJson<int?>(json['intervalDays']),
      completionSource: serializer.fromJson<String>(json['completionSource']),
      frequencyDate: serializer.fromJson<String?>(json['frequencyDate']),
      uuid: serializer.fromJson<String>(json['uuid']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'babyId': serializer.toJson<String>(babyId),
      'label': serializer.toJson<String>(label),
      'subtypeValue': serializer.toJson<String?>(subtypeValue),
      'frequency': serializer.toJson<String>(frequency),
      'intervalDays': serializer.toJson<int?>(intervalDays),
      'completionSource': serializer.toJson<String>(completionSource),
      'frequencyDate': serializer.toJson<String?>(frequencyDate),
      'uuid': serializer.toJson<String>(uuid),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  CustomReminder copyWith(
          {int? id,
          String? babyId,
          String? label,
          Value<String?> subtypeValue = const Value.absent(),
          String? frequency,
          Value<int?> intervalDays = const Value.absent(),
          String? completionSource,
          Value<String?> frequencyDate = const Value.absent(),
          String? uuid,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      CustomReminder(
        id: id ?? this.id,
        babyId: babyId ?? this.babyId,
        label: label ?? this.label,
        subtypeValue:
            subtypeValue.present ? subtypeValue.value : this.subtypeValue,
        frequency: frequency ?? this.frequency,
        intervalDays:
            intervalDays.present ? intervalDays.value : this.intervalDays,
        completionSource: completionSource ?? this.completionSource,
        frequencyDate:
            frequencyDate.present ? frequencyDate.value : this.frequencyDate,
        uuid: uuid ?? this.uuid,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  CustomReminder copyWithCompanion(CustomRemindersCompanion data) {
    return CustomReminder(
      id: data.id.present ? data.id.value : this.id,
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      label: data.label.present ? data.label.value : this.label,
      subtypeValue: data.subtypeValue.present
          ? data.subtypeValue.value
          : this.subtypeValue,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      completionSource: data.completionSource.present
          ? data.completionSource.value
          : this.completionSource,
      frequencyDate: data.frequencyDate.present
          ? data.frequencyDate.value
          : this.frequencyDate,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomReminder(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('label: $label, ')
          ..write('subtypeValue: $subtypeValue, ')
          ..write('frequency: $frequency, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('completionSource: $completionSource, ')
          ..write('frequencyDate: $frequencyDate, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      babyId,
      label,
      subtypeValue,
      frequency,
      intervalDays,
      completionSource,
      frequencyDate,
      uuid,
      updatedAt,
      deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomReminder &&
          other.id == this.id &&
          other.babyId == this.babyId &&
          other.label == this.label &&
          other.subtypeValue == this.subtypeValue &&
          other.frequency == this.frequency &&
          other.intervalDays == this.intervalDays &&
          other.completionSource == this.completionSource &&
          other.frequencyDate == this.frequencyDate &&
          other.uuid == this.uuid &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class CustomRemindersCompanion extends UpdateCompanion<CustomReminder> {
  final Value<int> id;
  final Value<String> babyId;
  final Value<String> label;
  final Value<String?> subtypeValue;
  final Value<String> frequency;
  final Value<int?> intervalDays;
  final Value<String> completionSource;
  final Value<String?> frequencyDate;
  final Value<String> uuid;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  const CustomRemindersCompanion({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    this.label = const Value.absent(),
    this.subtypeValue = const Value.absent(),
    this.frequency = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.completionSource = const Value.absent(),
    this.frequencyDate = const Value.absent(),
    this.uuid = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  CustomRemindersCompanion.insert({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    required String label,
    this.subtypeValue = const Value.absent(),
    required String frequency,
    this.intervalDays = const Value.absent(),
    this.completionSource = const Value.absent(),
    this.frequencyDate = const Value.absent(),
    required String uuid,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
  })  : label = Value(label),
        frequency = Value(frequency),
        uuid = Value(uuid),
        updatedAt = Value(updatedAt);
  static Insertable<CustomReminder> custom({
    Expression<int>? id,
    Expression<String>? babyId,
    Expression<String>? label,
    Expression<String>? subtypeValue,
    Expression<String>? frequency,
    Expression<int>? intervalDays,
    Expression<String>? completionSource,
    Expression<String>? frequencyDate,
    Expression<String>? uuid,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (babyId != null) 'baby_id': babyId,
      if (label != null) 'label': label,
      if (subtypeValue != null) 'subtype_value': subtypeValue,
      if (frequency != null) 'frequency': frequency,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (completionSource != null) 'completion_source': completionSource,
      if (frequencyDate != null) 'frequency_date': frequencyDate,
      if (uuid != null) 'uuid': uuid,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  CustomRemindersCompanion copyWith(
      {Value<int>? id,
      Value<String>? babyId,
      Value<String>? label,
      Value<String?>? subtypeValue,
      Value<String>? frequency,
      Value<int?>? intervalDays,
      Value<String>? completionSource,
      Value<String?>? frequencyDate,
      Value<String>? uuid,
      Value<int>? updatedAt,
      Value<int?>? deletedAt}) {
    return CustomRemindersCompanion(
      id: id ?? this.id,
      babyId: babyId ?? this.babyId,
      label: label ?? this.label,
      subtypeValue: subtypeValue ?? this.subtypeValue,
      frequency: frequency ?? this.frequency,
      intervalDays: intervalDays ?? this.intervalDays,
      completionSource: completionSource ?? this.completionSource,
      frequencyDate: frequencyDate ?? this.frequencyDate,
      uuid: uuid ?? this.uuid,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (subtypeValue.present) {
      map['subtype_value'] = Variable<String>(subtypeValue.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (completionSource.present) {
      map['completion_source'] = Variable<String>(completionSource.value);
    }
    if (frequencyDate.present) {
      map['frequency_date'] = Variable<String>(frequencyDate.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomRemindersCompanion(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('label: $label, ')
          ..write('subtypeValue: $subtypeValue, ')
          ..write('frequency: $frequency, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('completionSource: $completionSource, ')
          ..write('frequencyDate: $frequencyDate, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $MeasurementsTable extends Measurements
    with TableInfo<$MeasurementsTable, Measurement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeasurementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
      'unit', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _recordedAtMeta =
      const VerificationMeta('recordedAt');
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
      'recorded_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
      'uuid', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _deletedAtMeta =
      const VerificationMeta('deletedAt');
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
      'deleted_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        babyId,
        kind,
        value,
        unit,
        recordedAt,
        notes,
        uuid,
        updatedAt,
        deletedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'measurements';
  @override
  VerificationContext validateIntegrity(Insertable<Measurement> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
          _unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
          _recordedAtMeta,
          recordedAt.isAcceptableOrUnknown(
              data['recorded_at']!, _recordedAtMeta));
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('uuid')) {
      context.handle(
          _uuidMeta, uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta));
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(_deletedAtMeta,
          deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Measurement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Measurement(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id']),
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      unit: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      recordedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}recorded_at'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      uuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}uuid'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
      deletedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}deleted_at']),
    );
  }

  @override
  $MeasurementsTable createAlias(String alias) {
    return $MeasurementsTable(attachedDatabase, alias);
  }
}

class Measurement extends DataClass implements Insertable<Measurement> {
  final int id;

  /// Nullable, like `tracking_events.baby_id`: tracking without a profile remains readable.
  final String? babyId;
  final String kind;
  final String value;
  final String unit;
  final DateTime recordedAt;
  final String? notes;

  /// ── Phase A identity / stamp / tombstone (schema v15) ──
  ///
  /// Reasons as in `TrackingEvents`. One local difference worth stating: the
  /// growth screen reads the **latest** value per kind by sorting a list and
  /// taking its first row, so an unfiltered read here does not merely show one
  /// extra row — a deleted measurement becomes the number on the card and the
  /// prefill of the entry sheet (`SYNC-AUDIT-v150.md` §2.1 item 3).
  final String uuid;
  final int updatedAt;
  final int? deletedAt;
  const Measurement(
      {required this.id,
      this.babyId,
      required this.kind,
      required this.value,
      required this.unit,
      required this.recordedAt,
      this.notes,
      required this.uuid,
      required this.updatedAt,
      this.deletedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || babyId != null) {
      map['baby_id'] = Variable<String>(babyId);
    }
    map['kind'] = Variable<String>(kind);
    map['value'] = Variable<String>(value);
    map['unit'] = Variable<String>(unit);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['uuid'] = Variable<String>(uuid);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    return map;
  }

  MeasurementsCompanion toCompanion(bool nullToAbsent) {
    return MeasurementsCompanion(
      id: Value(id),
      babyId:
          babyId == null && nullToAbsent ? const Value.absent() : Value(babyId),
      kind: Value(kind),
      value: Value(value),
      unit: Value(unit),
      recordedAt: Value(recordedAt),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      uuid: Value(uuid),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Measurement.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Measurement(
      id: serializer.fromJson<int>(json['id']),
      babyId: serializer.fromJson<String?>(json['babyId']),
      kind: serializer.fromJson<String>(json['kind']),
      value: serializer.fromJson<String>(json['value']),
      unit: serializer.fromJson<String>(json['unit']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      notes: serializer.fromJson<String?>(json['notes']),
      uuid: serializer.fromJson<String>(json['uuid']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'babyId': serializer.toJson<String?>(babyId),
      'kind': serializer.toJson<String>(kind),
      'value': serializer.toJson<String>(value),
      'unit': serializer.toJson<String>(unit),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'notes': serializer.toJson<String?>(notes),
      'uuid': serializer.toJson<String>(uuid),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
    };
  }

  Measurement copyWith(
          {int? id,
          Value<String?> babyId = const Value.absent(),
          String? kind,
          String? value,
          String? unit,
          DateTime? recordedAt,
          Value<String?> notes = const Value.absent(),
          String? uuid,
          int? updatedAt,
          Value<int?> deletedAt = const Value.absent()}) =>
      Measurement(
        id: id ?? this.id,
        babyId: babyId.present ? babyId.value : this.babyId,
        kind: kind ?? this.kind,
        value: value ?? this.value,
        unit: unit ?? this.unit,
        recordedAt: recordedAt ?? this.recordedAt,
        notes: notes.present ? notes.value : this.notes,
        uuid: uuid ?? this.uuid,
        updatedAt: updatedAt ?? this.updatedAt,
        deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
      );
  Measurement copyWithCompanion(MeasurementsCompanion data) {
    return Measurement(
      id: data.id.present ? data.id.value : this.id,
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      kind: data.kind.present ? data.kind.value : this.kind,
      value: data.value.present ? data.value.value : this.value,
      unit: data.unit.present ? data.unit.value : this.unit,
      recordedAt:
          data.recordedAt.present ? data.recordedAt.value : this.recordedAt,
      notes: data.notes.present ? data.notes.value : this.notes,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Measurement(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('notes: $notes, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, babyId, kind, value, unit, recordedAt,
      notes, uuid, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Measurement &&
          other.id == this.id &&
          other.babyId == this.babyId &&
          other.kind == this.kind &&
          other.value == this.value &&
          other.unit == this.unit &&
          other.recordedAt == this.recordedAt &&
          other.notes == this.notes &&
          other.uuid == this.uuid &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MeasurementsCompanion extends UpdateCompanion<Measurement> {
  final Value<int> id;
  final Value<String?> babyId;
  final Value<String> kind;
  final Value<String> value;
  final Value<String> unit;
  final Value<DateTime> recordedAt;
  final Value<String?> notes;
  final Value<String> uuid;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  const MeasurementsCompanion({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    this.kind = const Value.absent(),
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.notes = const Value.absent(),
    this.uuid = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  MeasurementsCompanion.insert({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    required String kind,
    required String value,
    required String unit,
    required DateTime recordedAt,
    this.notes = const Value.absent(),
    required String uuid,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
  })  : kind = Value(kind),
        value = Value(value),
        unit = Value(unit),
        recordedAt = Value(recordedAt),
        uuid = Value(uuid),
        updatedAt = Value(updatedAt);
  static Insertable<Measurement> custom({
    Expression<int>? id,
    Expression<String>? babyId,
    Expression<String>? kind,
    Expression<String>? value,
    Expression<String>? unit,
    Expression<DateTime>? recordedAt,
    Expression<String>? notes,
    Expression<String>? uuid,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (babyId != null) 'baby_id': babyId,
      if (kind != null) 'kind': kind,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (notes != null) 'notes': notes,
      if (uuid != null) 'uuid': uuid,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  MeasurementsCompanion copyWith(
      {Value<int>? id,
      Value<String?>? babyId,
      Value<String>? kind,
      Value<String>? value,
      Value<String>? unit,
      Value<DateTime>? recordedAt,
      Value<String?>? notes,
      Value<String>? uuid,
      Value<int>? updatedAt,
      Value<int?>? deletedAt}) {
    return MeasurementsCompanion(
      id: id ?? this.id,
      babyId: babyId ?? this.babyId,
      kind: kind ?? this.kind,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      recordedAt: recordedAt ?? this.recordedAt,
      notes: notes ?? this.notes,
      uuid: uuid ?? this.uuid,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeasurementsCompanion(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('kind: $kind, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('notes: $notes, ')
          ..write('uuid: $uuid, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

class $ReminderCompletionsTable extends ReminderCompletions
    with TableInfo<$ReminderCompletionsTable, ReminderCompletion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderCompletionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _babyIdMeta = const VerificationMeta('babyId');
  @override
  late final GeneratedColumn<String> babyId = GeneratedColumn<String>(
      'baby_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(db_const.sharedBabyId));
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
      'item_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
      'completed_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
      'uuid', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, babyId, itemId, completedAt, uuid];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_completions';
  @override
  VerificationContext validateIntegrity(Insertable<ReminderCompletion> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('baby_id')) {
      context.handle(_babyIdMeta,
          babyId.isAcceptableOrUnknown(data['baby_id']!, _babyIdMeta));
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
          _uuidMeta, uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta));
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderCompletion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderCompletion(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      babyId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}baby_id'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_id'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}completed_at'])!,
      uuid: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}uuid'])!,
    );
  }

  @override
  $ReminderCompletionsTable createAlias(String alias) {
    return $ReminderCompletionsTable(attachedDatabase, alias);
  }
}

class ReminderCompletion extends DataClass
    implements Insertable<ReminderCompletion> {
  final int id;
  final String babyId;
  final String itemId;
  final DateTime completedAt;

  /// Cross-device identity (schema v15) — the section that carried **no row
  /// identity at all** in the document (plan §0 fact 8), which is why this table
  /// needs a uuid while its neighbours do not: without it a merge re-inserts every
  /// completion on every pass, so the journal grows one lifetime per merge and
  /// "last done" drifts.
  ///
  /// No `updated_at` and no `deleted_at`: an append-only journal, with no edit or
  /// delete UI. If one is ever added, it takes D4 — it does not get to grow these
  /// columns silently.
  final String uuid;
  const ReminderCompletion(
      {required this.id,
      required this.babyId,
      required this.itemId,
      required this.completedAt,
      required this.uuid});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['baby_id'] = Variable<String>(babyId);
    map['item_id'] = Variable<String>(itemId);
    map['completed_at'] = Variable<DateTime>(completedAt);
    map['uuid'] = Variable<String>(uuid);
    return map;
  }

  ReminderCompletionsCompanion toCompanion(bool nullToAbsent) {
    return ReminderCompletionsCompanion(
      id: Value(id),
      babyId: Value(babyId),
      itemId: Value(itemId),
      completedAt: Value(completedAt),
      uuid: Value(uuid),
    );
  }

  factory ReminderCompletion.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderCompletion(
      id: serializer.fromJson<int>(json['id']),
      babyId: serializer.fromJson<String>(json['babyId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      completedAt: serializer.fromJson<DateTime>(json['completedAt']),
      uuid: serializer.fromJson<String>(json['uuid']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'babyId': serializer.toJson<String>(babyId),
      'itemId': serializer.toJson<String>(itemId),
      'completedAt': serializer.toJson<DateTime>(completedAt),
      'uuid': serializer.toJson<String>(uuid),
    };
  }

  ReminderCompletion copyWith(
          {int? id,
          String? babyId,
          String? itemId,
          DateTime? completedAt,
          String? uuid}) =>
      ReminderCompletion(
        id: id ?? this.id,
        babyId: babyId ?? this.babyId,
        itemId: itemId ?? this.itemId,
        completedAt: completedAt ?? this.completedAt,
        uuid: uuid ?? this.uuid,
      );
  ReminderCompletion copyWithCompanion(ReminderCompletionsCompanion data) {
    return ReminderCompletion(
      id: data.id.present ? data.id.value : this.id,
      babyId: data.babyId.present ? data.babyId.value : this.babyId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCompletion(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('completedAt: $completedAt, ')
          ..write('uuid: $uuid')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, babyId, itemId, completedAt, uuid);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderCompletion &&
          other.id == this.id &&
          other.babyId == this.babyId &&
          other.itemId == this.itemId &&
          other.completedAt == this.completedAt &&
          other.uuid == this.uuid);
}

class ReminderCompletionsCompanion extends UpdateCompanion<ReminderCompletion> {
  final Value<int> id;
  final Value<String> babyId;
  final Value<String> itemId;
  final Value<DateTime> completedAt;
  final Value<String> uuid;
  const ReminderCompletionsCompanion({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.uuid = const Value.absent(),
  });
  ReminderCompletionsCompanion.insert({
    this.id = const Value.absent(),
    this.babyId = const Value.absent(),
    required String itemId,
    required DateTime completedAt,
    required String uuid,
  })  : itemId = Value(itemId),
        completedAt = Value(completedAt),
        uuid = Value(uuid);
  static Insertable<ReminderCompletion> custom({
    Expression<int>? id,
    Expression<String>? babyId,
    Expression<String>? itemId,
    Expression<DateTime>? completedAt,
    Expression<String>? uuid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (babyId != null) 'baby_id': babyId,
      if (itemId != null) 'item_id': itemId,
      if (completedAt != null) 'completed_at': completedAt,
      if (uuid != null) 'uuid': uuid,
    });
  }

  ReminderCompletionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? babyId,
      Value<String>? itemId,
      Value<DateTime>? completedAt,
      Value<String>? uuid}) {
    return ReminderCompletionsCompanion(
      id: id ?? this.id,
      babyId: babyId ?? this.babyId,
      itemId: itemId ?? this.itemId,
      completedAt: completedAt ?? this.completedAt,
      uuid: uuid ?? this.uuid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (babyId.present) {
      map['baby_id'] = Variable<String>(babyId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderCompletionsCompanion(')
          ..write('id: $id, ')
          ..write('babyId: $babyId, ')
          ..write('itemId: $itemId, ')
          ..write('completedAt: $completedAt, ')
          ..write('uuid: $uuid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(Insertable<AppSetting> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  /// Setting key — the valid values are the `settingsKey*` constants in
  /// [db_const].
  final String key;

  /// Setting value, always a string: `'0'`/`'1'` for the opt-in flag,
  /// `'HH:mm'` for the time of day.
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory AppSetting.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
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

  AppSetting copyWith({String? key, String? value}) => AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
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
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<AppSetting> custom({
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

  AppSettingsCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return AppSettingsCompanion(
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
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfileAliasesTable extends ProfileAliases
    with TableInfo<$ProfileAliasesTable, ProfileAliase> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileAliasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sourceIdMeta =
      const VerificationMeta('sourceId');
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
      'source_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _localIdMeta =
      const VerificationMeta('localId');
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
      'local_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _mappedAtMeta =
      const VerificationMeta('mappedAt');
  @override
  late final GeneratedColumn<int> mappedAt = GeneratedColumn<int>(
      'mapped_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [sourceId, localId, mappedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_aliases';
  @override
  VerificationContext validateIntegrity(Insertable<ProfileAliase> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('source_id')) {
      context.handle(_sourceIdMeta,
          sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta));
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('local_id')) {
      context.handle(_localIdMeta,
          localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta));
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('mapped_at')) {
      context.handle(_mappedAtMeta,
          mappedAt.isAcceptableOrUnknown(data['mapped_at']!, _mappedAtMeta));
    } else if (isInserting) {
      context.missing(_mappedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sourceId};
  @override
  ProfileAliase map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileAliase(
      sourceId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source_id'])!,
      localId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}local_id'])!,
      mappedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}mapped_at'])!,
    );
  }

  @override
  $ProfileAliasesTable createAlias(String alias) {
    return $ProfileAliasesTable(attachedDatabase, alias);
  }
}

class ProfileAliase extends DataClass implements Insertable<ProfileAliase> {
  /// The profile id as it appears **in a file**.
  final String sourceId;

  /// The local `baby_profiles.id` the parent mapped it to.
  final String localId;

  /// Epoch ms of the mapping, for the audit trail and for a future "when did I
  /// say these two were the same baby?" affordance.
  final int mappedAt;
  const ProfileAliase(
      {required this.sourceId, required this.localId, required this.mappedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['source_id'] = Variable<String>(sourceId);
    map['local_id'] = Variable<String>(localId);
    map['mapped_at'] = Variable<int>(mappedAt);
    return map;
  }

  ProfileAliasesCompanion toCompanion(bool nullToAbsent) {
    return ProfileAliasesCompanion(
      sourceId: Value(sourceId),
      localId: Value(localId),
      mappedAt: Value(mappedAt),
    );
  }

  factory ProfileAliase.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileAliase(
      sourceId: serializer.fromJson<String>(json['sourceId']),
      localId: serializer.fromJson<String>(json['localId']),
      mappedAt: serializer.fromJson<int>(json['mappedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sourceId': serializer.toJson<String>(sourceId),
      'localId': serializer.toJson<String>(localId),
      'mappedAt': serializer.toJson<int>(mappedAt),
    };
  }

  ProfileAliase copyWith({String? sourceId, String? localId, int? mappedAt}) =>
      ProfileAliase(
        sourceId: sourceId ?? this.sourceId,
        localId: localId ?? this.localId,
        mappedAt: mappedAt ?? this.mappedAt,
      );
  ProfileAliase copyWithCompanion(ProfileAliasesCompanion data) {
    return ProfileAliase(
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      localId: data.localId.present ? data.localId.value : this.localId,
      mappedAt: data.mappedAt.present ? data.mappedAt.value : this.mappedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileAliase(')
          ..write('sourceId: $sourceId, ')
          ..write('localId: $localId, ')
          ..write('mappedAt: $mappedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sourceId, localId, mappedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileAliase &&
          other.sourceId == this.sourceId &&
          other.localId == this.localId &&
          other.mappedAt == this.mappedAt);
}

class ProfileAliasesCompanion extends UpdateCompanion<ProfileAliase> {
  final Value<String> sourceId;
  final Value<String> localId;
  final Value<int> mappedAt;
  final Value<int> rowid;
  const ProfileAliasesCompanion({
    this.sourceId = const Value.absent(),
    this.localId = const Value.absent(),
    this.mappedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfileAliasesCompanion.insert({
    required String sourceId,
    required String localId,
    required int mappedAt,
    this.rowid = const Value.absent(),
  })  : sourceId = Value(sourceId),
        localId = Value(localId),
        mappedAt = Value(mappedAt);
  static Insertable<ProfileAliase> custom({
    Expression<String>? sourceId,
    Expression<String>? localId,
    Expression<int>? mappedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sourceId != null) 'source_id': sourceId,
      if (localId != null) 'local_id': localId,
      if (mappedAt != null) 'mapped_at': mappedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfileAliasesCompanion copyWith(
      {Value<String>? sourceId,
      Value<String>? localId,
      Value<int>? mappedAt,
      Value<int>? rowid}) {
    return ProfileAliasesCompanion(
      sourceId: sourceId ?? this.sourceId,
      localId: localId ?? this.localId,
      mappedAt: mappedAt ?? this.mappedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (mappedAt.present) {
      map['mapped_at'] = Variable<int>(mappedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileAliasesCompanion(')
          ..write('sourceId: $sourceId, ')
          ..write('localId: $localId, ')
          ..write('mappedAt: $mappedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BabyProfilesTable babyProfiles = $BabyProfilesTable(this);
  late final $TrackingEventsTable trackingEvents = $TrackingEventsTable(this);
  late final $ReminderDismissalsTable reminderDismissals =
      $ReminderDismissalsTable(this);
  late final $ReminderSettingsTable reminderSettings =
      $ReminderSettingsTable(this);
  late final $CustomRemindersTable customReminders =
      $CustomRemindersTable(this);
  late final $MeasurementsTable measurements = $MeasurementsTable(this);
  late final $ReminderCompletionsTable reminderCompletions =
      $ReminderCompletionsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $ProfileAliasesTable profileAliases = $ProfileAliasesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        babyProfiles,
        trackingEvents,
        reminderDismissals,
        reminderSettings,
        customReminders,
        measurements,
        reminderCompletions,
        appSettings,
        profileAliases
      ];
}

typedef $$BabyProfilesTableCreateCompanionBuilder = BabyProfilesCompanion
    Function({
  required String id,
  required String name,
  required int birthDate,
  Value<bool> isActive,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$BabyProfilesTableUpdateCompanionBuilder = BabyProfilesCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<int> birthDate,
  Value<bool> isActive,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$BabyProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $BabyProfilesTable> {
  $$BabyProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get birthDate => $composableBuilder(
      column: $table.birthDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$BabyProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $BabyProfilesTable> {
  $$BabyProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get birthDate => $composableBuilder(
      column: $table.birthDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$BabyProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $BabyProfilesTable> {
  $$BabyProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get birthDate =>
      $composableBuilder(column: $table.birthDate, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BabyProfilesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BabyProfilesTable,
    BabyProfile,
    $$BabyProfilesTableFilterComposer,
    $$BabyProfilesTableOrderingComposer,
    $$BabyProfilesTableAnnotationComposer,
    $$BabyProfilesTableCreateCompanionBuilder,
    $$BabyProfilesTableUpdateCompanionBuilder,
    (
      BabyProfile,
      BaseReferences<_$AppDatabase, $BabyProfilesTable, BabyProfile>
    ),
    BabyProfile,
    PrefetchHooks Function()> {
  $$BabyProfilesTableTableManager(_$AppDatabase db, $BabyProfilesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BabyProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BabyProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BabyProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> birthDate = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BabyProfilesCompanion(
            id: id,
            name: name,
            birthDate: birthDate,
            isActive: isActive,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int birthDate,
            Value<bool> isActive = const Value.absent(),
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              BabyProfilesCompanion.insert(
            id: id,
            name: name,
            birthDate: birthDate,
            isActive: isActive,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$BabyProfilesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BabyProfilesTable,
    BabyProfile,
    $$BabyProfilesTableFilterComposer,
    $$BabyProfilesTableOrderingComposer,
    $$BabyProfilesTableAnnotationComposer,
    $$BabyProfilesTableCreateCompanionBuilder,
    $$BabyProfilesTableUpdateCompanionBuilder,
    (
      BabyProfile,
      BaseReferences<_$AppDatabase, $BabyProfilesTable, BabyProfile>
    ),
    BabyProfile,
    PrefetchHooks Function()>;
typedef $$TrackingEventsTableCreateCompanionBuilder = TrackingEventsCompanion
    Function({
  Value<int> id,
  required String type,
  required DateTime timestamp,
  Value<double?> duration,
  Value<String?> subtype,
  Value<String?> notes,
  Value<String?> wasteType,
  Value<String?> color,
  Value<String?> texture,
  Value<String?> babyId,
  Value<double?> quantity,
  required String unit,
  required String uuid,
  required int updatedAt,
  Value<int?> deletedAt,
});
typedef $$TrackingEventsTableUpdateCompanionBuilder = TrackingEventsCompanion
    Function({
  Value<int> id,
  Value<String> type,
  Value<DateTime> timestamp,
  Value<double?> duration,
  Value<String?> subtype,
  Value<String?> notes,
  Value<String?> wasteType,
  Value<String?> color,
  Value<String?> texture,
  Value<String?> babyId,
  Value<double?> quantity,
  Value<String> unit,
  Value<String> uuid,
  Value<int> updatedAt,
  Value<int?> deletedAt,
});

class $$TrackingEventsTableFilterComposer
    extends Composer<_$AppDatabase, $TrackingEventsTable> {
  $$TrackingEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get duration => $composableBuilder(
      column: $table.duration, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtype => $composableBuilder(
      column: $table.subtype, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wasteType => $composableBuilder(
      column: $table.wasteType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get color => $composableBuilder(
      column: $table.color, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get texture => $composableBuilder(
      column: $table.texture, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$TrackingEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackingEventsTable> {
  $$TrackingEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get duration => $composableBuilder(
      column: $table.duration, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtype => $composableBuilder(
      column: $table.subtype, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wasteType => $composableBuilder(
      column: $table.wasteType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get color => $composableBuilder(
      column: $table.color, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get texture => $composableBuilder(
      column: $table.texture, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$TrackingEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackingEventsTable> {
  $$TrackingEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<double> get duration =>
      $composableBuilder(column: $table.duration, builder: (column) => column);

  GeneratedColumn<String> get subtype =>
      $composableBuilder(column: $table.subtype, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get wasteType =>
      $composableBuilder(column: $table.wasteType, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get texture =>
      $composableBuilder(column: $table.texture, builder: (column) => column);

  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$TrackingEventsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $TrackingEventsTable,
    TrackingEvent,
    $$TrackingEventsTableFilterComposer,
    $$TrackingEventsTableOrderingComposer,
    $$TrackingEventsTableAnnotationComposer,
    $$TrackingEventsTableCreateCompanionBuilder,
    $$TrackingEventsTableUpdateCompanionBuilder,
    (
      TrackingEvent,
      BaseReferences<_$AppDatabase, $TrackingEventsTable, TrackingEvent>
    ),
    TrackingEvent,
    PrefetchHooks Function()> {
  $$TrackingEventsTableTableManager(
      _$AppDatabase db, $TrackingEventsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackingEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackingEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackingEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<DateTime> timestamp = const Value.absent(),
            Value<double?> duration = const Value.absent(),
            Value<String?> subtype = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> wasteType = const Value.absent(),
            Value<String?> color = const Value.absent(),
            Value<String?> texture = const Value.absent(),
            Value<String?> babyId = const Value.absent(),
            Value<double?> quantity = const Value.absent(),
            Value<String> unit = const Value.absent(),
            Value<String> uuid = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              TrackingEventsCompanion(
            id: id,
            type: type,
            timestamp: timestamp,
            duration: duration,
            subtype: subtype,
            notes: notes,
            wasteType: wasteType,
            color: color,
            texture: texture,
            babyId: babyId,
            quantity: quantity,
            unit: unit,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String type,
            required DateTime timestamp,
            Value<double?> duration = const Value.absent(),
            Value<String?> subtype = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> wasteType = const Value.absent(),
            Value<String?> color = const Value.absent(),
            Value<String?> texture = const Value.absent(),
            Value<String?> babyId = const Value.absent(),
            Value<double?> quantity = const Value.absent(),
            required String unit,
            required String uuid,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              TrackingEventsCompanion.insert(
            id: id,
            type: type,
            timestamp: timestamp,
            duration: duration,
            subtype: subtype,
            notes: notes,
            wasteType: wasteType,
            color: color,
            texture: texture,
            babyId: babyId,
            quantity: quantity,
            unit: unit,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TrackingEventsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $TrackingEventsTable,
    TrackingEvent,
    $$TrackingEventsTableFilterComposer,
    $$TrackingEventsTableOrderingComposer,
    $$TrackingEventsTableAnnotationComposer,
    $$TrackingEventsTableCreateCompanionBuilder,
    $$TrackingEventsTableUpdateCompanionBuilder,
    (
      TrackingEvent,
      BaseReferences<_$AppDatabase, $TrackingEventsTable, TrackingEvent>
    ),
    TrackingEvent,
    PrefetchHooks Function()>;
typedef $$ReminderDismissalsTableCreateCompanionBuilder
    = ReminderDismissalsCompanion Function({
  Value<String> babyId,
  required String itemId,
  required DateTime dismissedAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ReminderDismissalsTableUpdateCompanionBuilder
    = ReminderDismissalsCompanion Function({
  Value<String> babyId,
  Value<String> itemId,
  Value<DateTime> dismissedAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$ReminderDismissalsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderDismissalsTable> {
  $$ReminderDismissalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get dismissedAt => $composableBuilder(
      column: $table.dismissedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ReminderDismissalsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderDismissalsTable> {
  $$ReminderDismissalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get dismissedAt => $composableBuilder(
      column: $table.dismissedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ReminderDismissalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderDismissalsTable> {
  $$ReminderDismissalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<DateTime> get dismissedAt => $composableBuilder(
      column: $table.dismissedAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReminderDismissalsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ReminderDismissalsTable,
    ReminderDismissal,
    $$ReminderDismissalsTableFilterComposer,
    $$ReminderDismissalsTableOrderingComposer,
    $$ReminderDismissalsTableAnnotationComposer,
    $$ReminderDismissalsTableCreateCompanionBuilder,
    $$ReminderDismissalsTableUpdateCompanionBuilder,
    (
      ReminderDismissal,
      BaseReferences<_$AppDatabase, $ReminderDismissalsTable, ReminderDismissal>
    ),
    ReminderDismissal,
    PrefetchHooks Function()> {
  $$ReminderDismissalsTableTableManager(
      _$AppDatabase db, $ReminderDismissalsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderDismissalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderDismissalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderDismissalsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> babyId = const Value.absent(),
            Value<String> itemId = const Value.absent(),
            Value<DateTime> dismissedAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ReminderDismissalsCompanion(
            babyId: babyId,
            itemId: itemId,
            dismissedAt: dismissedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<String> babyId = const Value.absent(),
            required String itemId,
            required DateTime dismissedAt,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ReminderDismissalsCompanion.insert(
            babyId: babyId,
            itemId: itemId,
            dismissedAt: dismissedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ReminderDismissalsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ReminderDismissalsTable,
    ReminderDismissal,
    $$ReminderDismissalsTableFilterComposer,
    $$ReminderDismissalsTableOrderingComposer,
    $$ReminderDismissalsTableAnnotationComposer,
    $$ReminderDismissalsTableCreateCompanionBuilder,
    $$ReminderDismissalsTableUpdateCompanionBuilder,
    (
      ReminderDismissal,
      BaseReferences<_$AppDatabase, $ReminderDismissalsTable, ReminderDismissal>
    ),
    ReminderDismissal,
    PrefetchHooks Function()>;
typedef $$ReminderSettingsTableCreateCompanionBuilder
    = ReminderSettingsCompanion Function({
  Value<String> babyId,
  required String itemId,
  required bool enabled,
  Value<String?> time,
  Value<String?> label,
  Value<String?> frequency,
  Value<int?> intervalDays,
  Value<String?> frequencyDate,
  Value<String?> endDate,
  Value<int?> endAgeMonths,
  Value<bool> removed,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ReminderSettingsTableUpdateCompanionBuilder
    = ReminderSettingsCompanion Function({
  Value<String> babyId,
  Value<String> itemId,
  Value<bool> enabled,
  Value<String?> time,
  Value<String?> label,
  Value<String?> frequency,
  Value<int?> intervalDays,
  Value<String?> frequencyDate,
  Value<String?> endDate,
  Value<int?> endAgeMonths,
  Value<bool> removed,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$ReminderSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderSettingsTable> {
  $$ReminderSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get enabled => $composableBuilder(
      column: $table.enabled, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endAgeMonths => $composableBuilder(
      column: $table.endAgeMonths, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get removed => $composableBuilder(
      column: $table.removed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ReminderSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderSettingsTable> {
  $$ReminderSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get enabled => $composableBuilder(
      column: $table.enabled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endDate => $composableBuilder(
      column: $table.endDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endAgeMonths => $composableBuilder(
      column: $table.endAgeMonths,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get removed => $composableBuilder(
      column: $table.removed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ReminderSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderSettingsTable> {
  $$ReminderSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays, builder: (column) => column);

  GeneratedColumn<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate, builder: (column) => column);

  GeneratedColumn<String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<int> get endAgeMonths => $composableBuilder(
      column: $table.endAgeMonths, builder: (column) => column);

  GeneratedColumn<bool> get removed =>
      $composableBuilder(column: $table.removed, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ReminderSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ReminderSettingsTable,
    ReminderSetting,
    $$ReminderSettingsTableFilterComposer,
    $$ReminderSettingsTableOrderingComposer,
    $$ReminderSettingsTableAnnotationComposer,
    $$ReminderSettingsTableCreateCompanionBuilder,
    $$ReminderSettingsTableUpdateCompanionBuilder,
    (
      ReminderSetting,
      BaseReferences<_$AppDatabase, $ReminderSettingsTable, ReminderSetting>
    ),
    ReminderSetting,
    PrefetchHooks Function()> {
  $$ReminderSettingsTableTableManager(
      _$AppDatabase db, $ReminderSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> babyId = const Value.absent(),
            Value<String> itemId = const Value.absent(),
            Value<bool> enabled = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<String?> label = const Value.absent(),
            Value<String?> frequency = const Value.absent(),
            Value<int?> intervalDays = const Value.absent(),
            Value<String?> frequencyDate = const Value.absent(),
            Value<String?> endDate = const Value.absent(),
            Value<int?> endAgeMonths = const Value.absent(),
            Value<bool> removed = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ReminderSettingsCompanion(
            babyId: babyId,
            itemId: itemId,
            enabled: enabled,
            time: time,
            label: label,
            frequency: frequency,
            intervalDays: intervalDays,
            frequencyDate: frequencyDate,
            endDate: endDate,
            endAgeMonths: endAgeMonths,
            removed: removed,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            Value<String> babyId = const Value.absent(),
            required String itemId,
            required bool enabled,
            Value<String?> time = const Value.absent(),
            Value<String?> label = const Value.absent(),
            Value<String?> frequency = const Value.absent(),
            Value<int?> intervalDays = const Value.absent(),
            Value<String?> frequencyDate = const Value.absent(),
            Value<String?> endDate = const Value.absent(),
            Value<int?> endAgeMonths = const Value.absent(),
            Value<bool> removed = const Value.absent(),
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ReminderSettingsCompanion.insert(
            babyId: babyId,
            itemId: itemId,
            enabled: enabled,
            time: time,
            label: label,
            frequency: frequency,
            intervalDays: intervalDays,
            frequencyDate: frequencyDate,
            endDate: endDate,
            endAgeMonths: endAgeMonths,
            removed: removed,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ReminderSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ReminderSettingsTable,
    ReminderSetting,
    $$ReminderSettingsTableFilterComposer,
    $$ReminderSettingsTableOrderingComposer,
    $$ReminderSettingsTableAnnotationComposer,
    $$ReminderSettingsTableCreateCompanionBuilder,
    $$ReminderSettingsTableUpdateCompanionBuilder,
    (
      ReminderSetting,
      BaseReferences<_$AppDatabase, $ReminderSettingsTable, ReminderSetting>
    ),
    ReminderSetting,
    PrefetchHooks Function()>;
typedef $$CustomRemindersTableCreateCompanionBuilder = CustomRemindersCompanion
    Function({
  Value<int> id,
  Value<String> babyId,
  required String label,
  Value<String?> subtypeValue,
  required String frequency,
  Value<int?> intervalDays,
  Value<String> completionSource,
  Value<String?> frequencyDate,
  required String uuid,
  required int updatedAt,
  Value<int?> deletedAt,
});
typedef $$CustomRemindersTableUpdateCompanionBuilder = CustomRemindersCompanion
    Function({
  Value<int> id,
  Value<String> babyId,
  Value<String> label,
  Value<String?> subtypeValue,
  Value<String> frequency,
  Value<int?> intervalDays,
  Value<String> completionSource,
  Value<String?> frequencyDate,
  Value<String> uuid,
  Value<int> updatedAt,
  Value<int?> deletedAt,
});

class $$CustomRemindersTableFilterComposer
    extends Composer<_$AppDatabase, $CustomRemindersTable> {
  $$CustomRemindersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subtypeValue => $composableBuilder(
      column: $table.subtypeValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get completionSource => $composableBuilder(
      column: $table.completionSource,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$CustomRemindersTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomRemindersTable> {
  $$CustomRemindersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get label => $composableBuilder(
      column: $table.label, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subtypeValue => $composableBuilder(
      column: $table.subtypeValue,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get completionSource => $composableBuilder(
      column: $table.completionSource,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$CustomRemindersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomRemindersTable> {
  $$CustomRemindersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get subtypeValue => $composableBuilder(
      column: $table.subtypeValue, builder: (column) => column);

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
      column: $table.intervalDays, builder: (column) => column);

  GeneratedColumn<String> get completionSource => $composableBuilder(
      column: $table.completionSource, builder: (column) => column);

  GeneratedColumn<String> get frequencyDate => $composableBuilder(
      column: $table.frequencyDate, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$CustomRemindersTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CustomRemindersTable,
    CustomReminder,
    $$CustomRemindersTableFilterComposer,
    $$CustomRemindersTableOrderingComposer,
    $$CustomRemindersTableAnnotationComposer,
    $$CustomRemindersTableCreateCompanionBuilder,
    $$CustomRemindersTableUpdateCompanionBuilder,
    (
      CustomReminder,
      BaseReferences<_$AppDatabase, $CustomRemindersTable, CustomReminder>
    ),
    CustomReminder,
    PrefetchHooks Function()> {
  $$CustomRemindersTableTableManager(
      _$AppDatabase db, $CustomRemindersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomRemindersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomRemindersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomRemindersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> babyId = const Value.absent(),
            Value<String> label = const Value.absent(),
            Value<String?> subtypeValue = const Value.absent(),
            Value<String> frequency = const Value.absent(),
            Value<int?> intervalDays = const Value.absent(),
            Value<String> completionSource = const Value.absent(),
            Value<String?> frequencyDate = const Value.absent(),
            Value<String> uuid = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              CustomRemindersCompanion(
            id: id,
            babyId: babyId,
            label: label,
            subtypeValue: subtypeValue,
            frequency: frequency,
            intervalDays: intervalDays,
            completionSource: completionSource,
            frequencyDate: frequencyDate,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> babyId = const Value.absent(),
            required String label,
            Value<String?> subtypeValue = const Value.absent(),
            required String frequency,
            Value<int?> intervalDays = const Value.absent(),
            Value<String> completionSource = const Value.absent(),
            Value<String?> frequencyDate = const Value.absent(),
            required String uuid,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              CustomRemindersCompanion.insert(
            id: id,
            babyId: babyId,
            label: label,
            subtypeValue: subtypeValue,
            frequency: frequency,
            intervalDays: intervalDays,
            completionSource: completionSource,
            frequencyDate: frequencyDate,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CustomRemindersTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CustomRemindersTable,
    CustomReminder,
    $$CustomRemindersTableFilterComposer,
    $$CustomRemindersTableOrderingComposer,
    $$CustomRemindersTableAnnotationComposer,
    $$CustomRemindersTableCreateCompanionBuilder,
    $$CustomRemindersTableUpdateCompanionBuilder,
    (
      CustomReminder,
      BaseReferences<_$AppDatabase, $CustomRemindersTable, CustomReminder>
    ),
    CustomReminder,
    PrefetchHooks Function()>;
typedef $$MeasurementsTableCreateCompanionBuilder = MeasurementsCompanion
    Function({
  Value<int> id,
  Value<String?> babyId,
  required String kind,
  required String value,
  required String unit,
  required DateTime recordedAt,
  Value<String?> notes,
  required String uuid,
  required int updatedAt,
  Value<int?> deletedAt,
});
typedef $$MeasurementsTableUpdateCompanionBuilder = MeasurementsCompanion
    Function({
  Value<int> id,
  Value<String?> babyId,
  Value<String> kind,
  Value<String> value,
  Value<String> unit,
  Value<DateTime> recordedAt,
  Value<String?> notes,
  Value<String> uuid,
  Value<int> updatedAt,
  Value<int?> deletedAt,
});

class $$MeasurementsTableFilterComposer
    extends Composer<_$AppDatabase, $MeasurementsTable> {
  $$MeasurementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnFilters(column));
}

class $$MeasurementsTableOrderingComposer
    extends Composer<_$AppDatabase, $MeasurementsTable> {
  $$MeasurementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit => $composableBuilder(
      column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deletedAt => $composableBuilder(
      column: $table.deletedAt, builder: (column) => ColumnOrderings(column));
}

class $$MeasurementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MeasurementsTable> {
  $$MeasurementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
      column: $table.recordedAt, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MeasurementsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MeasurementsTable,
    Measurement,
    $$MeasurementsTableFilterComposer,
    $$MeasurementsTableOrderingComposer,
    $$MeasurementsTableAnnotationComposer,
    $$MeasurementsTableCreateCompanionBuilder,
    $$MeasurementsTableUpdateCompanionBuilder,
    (
      Measurement,
      BaseReferences<_$AppDatabase, $MeasurementsTable, Measurement>
    ),
    Measurement,
    PrefetchHooks Function()> {
  $$MeasurementsTableTableManager(_$AppDatabase db, $MeasurementsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeasurementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeasurementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeasurementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> babyId = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<String> unit = const Value.absent(),
            Value<DateTime> recordedAt = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String> uuid = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              MeasurementsCompanion(
            id: id,
            babyId: babyId,
            kind: kind,
            value: value,
            unit: unit,
            recordedAt: recordedAt,
            notes: notes,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String?> babyId = const Value.absent(),
            required String kind,
            required String value,
            required String unit,
            required DateTime recordedAt,
            Value<String?> notes = const Value.absent(),
            required String uuid,
            required int updatedAt,
            Value<int?> deletedAt = const Value.absent(),
          }) =>
              MeasurementsCompanion.insert(
            id: id,
            babyId: babyId,
            kind: kind,
            value: value,
            unit: unit,
            recordedAt: recordedAt,
            notes: notes,
            uuid: uuid,
            updatedAt: updatedAt,
            deletedAt: deletedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MeasurementsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MeasurementsTable,
    Measurement,
    $$MeasurementsTableFilterComposer,
    $$MeasurementsTableOrderingComposer,
    $$MeasurementsTableAnnotationComposer,
    $$MeasurementsTableCreateCompanionBuilder,
    $$MeasurementsTableUpdateCompanionBuilder,
    (
      Measurement,
      BaseReferences<_$AppDatabase, $MeasurementsTable, Measurement>
    ),
    Measurement,
    PrefetchHooks Function()>;
typedef $$ReminderCompletionsTableCreateCompanionBuilder
    = ReminderCompletionsCompanion Function({
  Value<int> id,
  Value<String> babyId,
  required String itemId,
  required DateTime completedAt,
  required String uuid,
});
typedef $$ReminderCompletionsTableUpdateCompanionBuilder
    = ReminderCompletionsCompanion Function({
  Value<int> id,
  Value<String> babyId,
  Value<String> itemId,
  Value<DateTime> completedAt,
  Value<String> uuid,
});

class $$ReminderCompletionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReminderCompletionsTable> {
  $$ReminderCompletionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnFilters(column));
}

class $$ReminderCompletionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReminderCompletionsTable> {
  $$ReminderCompletionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get babyId => $composableBuilder(
      column: $table.babyId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get uuid => $composableBuilder(
      column: $table.uuid, builder: (column) => ColumnOrderings(column));
}

class $$ReminderCompletionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReminderCompletionsTable> {
  $$ReminderCompletionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get babyId =>
      $composableBuilder(column: $table.babyId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);
}

class $$ReminderCompletionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ReminderCompletionsTable,
    ReminderCompletion,
    $$ReminderCompletionsTableFilterComposer,
    $$ReminderCompletionsTableOrderingComposer,
    $$ReminderCompletionsTableAnnotationComposer,
    $$ReminderCompletionsTableCreateCompanionBuilder,
    $$ReminderCompletionsTableUpdateCompanionBuilder,
    (
      ReminderCompletion,
      BaseReferences<_$AppDatabase, $ReminderCompletionsTable,
          ReminderCompletion>
    ),
    ReminderCompletion,
    PrefetchHooks Function()> {
  $$ReminderCompletionsTableTableManager(
      _$AppDatabase db, $ReminderCompletionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReminderCompletionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReminderCompletionsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReminderCompletionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> babyId = const Value.absent(),
            Value<String> itemId = const Value.absent(),
            Value<DateTime> completedAt = const Value.absent(),
            Value<String> uuid = const Value.absent(),
          }) =>
              ReminderCompletionsCompanion(
            id: id,
            babyId: babyId,
            itemId: itemId,
            completedAt: completedAt,
            uuid: uuid,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> babyId = const Value.absent(),
            required String itemId,
            required DateTime completedAt,
            required String uuid,
          }) =>
              ReminderCompletionsCompanion.insert(
            id: id,
            babyId: babyId,
            itemId: itemId,
            completedAt: completedAt,
            uuid: uuid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ReminderCompletionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ReminderCompletionsTable,
    ReminderCompletion,
    $$ReminderCompletionsTableFilterComposer,
    $$ReminderCompletionsTableOrderingComposer,
    $$ReminderCompletionsTableAnnotationComposer,
    $$ReminderCompletionsTableCreateCompanionBuilder,
    $$ReminderCompletionsTableUpdateCompanionBuilder,
    (
      ReminderCompletion,
      BaseReferences<_$AppDatabase, $ReminderCompletionsTable,
          ReminderCompletion>
    ),
    ReminderCompletion,
    PrefetchHooks Function()>;
typedef $$AppSettingsTableCreateCompanionBuilder = AppSettingsCompanion
    Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$AppSettingsTableUpdateCompanionBuilder = AppSettingsCompanion
    Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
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

class $$AppSettingsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSetting,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
    AppSetting,
    PrefetchHooks Function()> {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              AppSettingsCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppSettingsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppSettingsTable,
    AppSetting,
    $$AppSettingsTableFilterComposer,
    $$AppSettingsTableOrderingComposer,
    $$AppSettingsTableAnnotationComposer,
    $$AppSettingsTableCreateCompanionBuilder,
    $$AppSettingsTableUpdateCompanionBuilder,
    (AppSetting, BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>),
    AppSetting,
    PrefetchHooks Function()>;
typedef $$ProfileAliasesTableCreateCompanionBuilder = ProfileAliasesCompanion
    Function({
  required String sourceId,
  required String localId,
  required int mappedAt,
  Value<int> rowid,
});
typedef $$ProfileAliasesTableUpdateCompanionBuilder = ProfileAliasesCompanion
    Function({
  Value<String> sourceId,
  Value<String> localId,
  Value<int> mappedAt,
  Value<int> rowid,
});

class $$ProfileAliasesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfileAliasesTable> {
  $$ProfileAliasesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sourceId => $composableBuilder(
      column: $table.sourceId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get localId => $composableBuilder(
      column: $table.localId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get mappedAt => $composableBuilder(
      column: $table.mappedAt, builder: (column) => ColumnFilters(column));
}

class $$ProfileAliasesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfileAliasesTable> {
  $$ProfileAliasesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sourceId => $composableBuilder(
      column: $table.sourceId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get localId => $composableBuilder(
      column: $table.localId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get mappedAt => $composableBuilder(
      column: $table.mappedAt, builder: (column) => ColumnOrderings(column));
}

class $$ProfileAliasesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfileAliasesTable> {
  $$ProfileAliasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<int> get mappedAt =>
      $composableBuilder(column: $table.mappedAt, builder: (column) => column);
}

class $$ProfileAliasesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ProfileAliasesTable,
    ProfileAliase,
    $$ProfileAliasesTableFilterComposer,
    $$ProfileAliasesTableOrderingComposer,
    $$ProfileAliasesTableAnnotationComposer,
    $$ProfileAliasesTableCreateCompanionBuilder,
    $$ProfileAliasesTableUpdateCompanionBuilder,
    (
      ProfileAliase,
      BaseReferences<_$AppDatabase, $ProfileAliasesTable, ProfileAliase>
    ),
    ProfileAliase,
    PrefetchHooks Function()> {
  $$ProfileAliasesTableTableManager(
      _$AppDatabase db, $ProfileAliasesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileAliasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileAliasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileAliasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> sourceId = const Value.absent(),
            Value<String> localId = const Value.absent(),
            Value<int> mappedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfileAliasesCompanion(
            sourceId: sourceId,
            localId: localId,
            mappedAt: mappedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String sourceId,
            required String localId,
            required int mappedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfileAliasesCompanion.insert(
            sourceId: sourceId,
            localId: localId,
            mappedAt: mappedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProfileAliasesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ProfileAliasesTable,
    ProfileAliase,
    $$ProfileAliasesTableFilterComposer,
    $$ProfileAliasesTableOrderingComposer,
    $$ProfileAliasesTableAnnotationComposer,
    $$ProfileAliasesTableCreateCompanionBuilder,
    $$ProfileAliasesTableUpdateCompanionBuilder,
    (
      ProfileAliase,
      BaseReferences<_$AppDatabase, $ProfileAliasesTable, ProfileAliase>
    ),
    ProfileAliase,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BabyProfilesTableTableManager get babyProfiles =>
      $$BabyProfilesTableTableManager(_db, _db.babyProfiles);
  $$TrackingEventsTableTableManager get trackingEvents =>
      $$TrackingEventsTableTableManager(_db, _db.trackingEvents);
  $$ReminderDismissalsTableTableManager get reminderDismissals =>
      $$ReminderDismissalsTableTableManager(_db, _db.reminderDismissals);
  $$ReminderSettingsTableTableManager get reminderSettings =>
      $$ReminderSettingsTableTableManager(_db, _db.reminderSettings);
  $$CustomRemindersTableTableManager get customReminders =>
      $$CustomRemindersTableTableManager(_db, _db.customReminders);
  $$MeasurementsTableTableManager get measurements =>
      $$MeasurementsTableTableManager(_db, _db.measurements);
  $$ReminderCompletionsTableTableManager get reminderCompletions =>
      $$ReminderCompletionsTableTableManager(_db, _db.reminderCompletions);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$ProfileAliasesTableTableManager get profileAliases =>
      $$ProfileAliasesTableTableManager(_db, _db.profileAliases);
}
