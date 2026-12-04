-- Mamadera Database Schema
-- Version: 15
-- Generated reference from lib/data/local/app_db.dart — do not edit directly.
-- Source of truth is app_db.dart (Drift table definitions).
--
-- This file must stay **replayable**: `test/data/local/schema_sql_replay_test.dart`
-- executes it into an empty database and fails on any syntax error (B26 — the v13
-- file carried a trailing comma in `measurements` and could not be replayed at all).
--
-- Changelog:
--   v5: Added `subtype` column for typed event subtype persistence
--   v6: Added `quantity` column (volume in ml for feedings, minutes for sleep)
--   v7: Migrated feeding subtype values 'sein'|'bib' → 'natural'|'artificial'
--   v8: Created `reminder_settings` for databases that predate v7 (declared in
--       app_db.dart since v7 but never created by onUpgrade)
--   v9: Added `texture` column (stool texture for diaper events, nullable)
--   v10: Created `custom_reminders` (reminders invented by the parent, linked
--        to a health care subtype)
--   v11: Re-keyed `reminder_settings` and `reminder_dismissals` per baby
--        (composite PK (baby_id, item_id); '' = shared by all babies, never
--        NULL); rebuilt `custom_reminders` (baby_id, nullable subtype_value,
--        completion_source); created `measurements` and `reminder_completions`
--        with two indexes
--   v12: Added `tracking_events.unit` (NOT NULL, backfilled ml/min/g from
--        type+subtype); reassigned the '' sentinel rows to the single baby
--        where ownership is unambiguous
--   v13: Added `app_settings` (app-level key/value settings for the
--        notification preferences — item 12)
--   v14: Extended `reminder_settings` with the per-(baby, item) override columns
--        — `time` (per-reminder hour, B30), `label` / `frequency` /
--        `interval_days` / `frequency_date` (preset overrides and the one-shot,
--        B33), `end_date` / `end_age_months` ("program an end", D-R5) and
--        `removed` (the third state: hidden and restorable, D-R2) — and seeded an
--        explicit `enabled = 1` vitamin D row for every pre-existing scope that
--        had none, so B6's off-by-default applies only to new babies
--   v15: Phase A row identity / write stamp / tombstone (PLAN-sync-phase-a.md
--        §3, PLAN-v1.5.0.md D12/D13): `uuid` + `updated_at` + `deleted_at` on
--        `tracking_events`, `measurements`, `custom_reminders` (uuid UNIQUE-
--        indexed); `uuid` on `reminder_completions` (append-only journal — no
--        stamp, no tombstone, uuid UNIQUE-indexed); `updated_at` alone on
--        `reminder_settings`, `reminder_dismissals`, `baby_profiles` (identity is
--        already the primary key). New `profile_aliases` table (file baby id →
--        local baby id, D2). Fresh-install spelling: **no DEFAULT** on any of
--        these — the sentinel `DEFAULT ''` / `DEFAULT 0` exist only in the v15
--        ALTER TABLEs, where SQLite needs them to touch a populated table (D12)

-- ── Baby Profiles ────────────────────────────────────────────────

CREATE TABLE baby_profiles (
    id          TEXT PRIMARY KEY NOT NULL,         -- UUID for the baby profile
    name        TEXT               NOT NULL,       -- Display name of the baby
    birth_date  INTEGER            NOT NULL,       -- Unix timestamp (milliseconds) for drift compatibility
    is_active   BOOLEAN DEFAULT 1 NOT NULL,        -- Whether this is the currently active baby
    updated_at  INTEGER            NOT NULL        -- v15: epoch ms of the last edit of the baby (rename, corrected birth date) — is_active flips deliberately do NOT stamp (D10)
);

-- ── Profile Aliases (v15) ───────────────────────────────────────

CREATE TABLE profile_aliases (
    source_id   TEXT    PRIMARY KEY NOT NULL,     -- v15: the baby id as it appears in a file
    local_id    TEXT    NOT NULL,                 -- v15: the local baby_profiles.id the parent mapped it to
    mapped_at   INTEGER NOT NULL                  -- v15: epoch ms of the mapping (audit trail)
);

-- ── Tracking Events ────────────────────────────────────────────────

CREATE TABLE tracking_events (
    id          INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    type        TEXT                              NOT NULL,   -- miam, caca, dodo, sante
    timestamp   TIMESTAMP                         NOT NULL,
    duration    REAL,                             -- en minutes (dodo, feeding)
    subtype     TEXT,                             -- typed event subtype: 'natural'|'artificial' for feeding, 'nettoyage_yeux'|'vitamine_d'|... for health
    notes       TEXT,                             -- encrypted user text only (no longer used for structured data)
    waste_type  TEXT,                             -- pipi, caca, les_deux (diaper events only)
    color       TEXT,                             -- couleur de la selle ou pipi (see tracking_enums.dart)
    texture     TEXT,                             -- stool texture: aqueuse|grumeleuse|pateuse|moulee|dure (see tracking_enums.dart)
    baby_id     TEXT,                             -- nullable FK to baby_profiles(id), backward compatible
    quantity    REAL,                            -- volume in ml (feeding) or minutes (sleep)
    unit        TEXT    NOT NULL,                 -- v12: 'ml' | 'min' | 'g' (the unit of quantity)
    uuid        TEXT    NOT NULL,                 -- v15: cross-device row identity (random v4, never derived from content) — the PK cannot serve, it is a local autoincrement
    updated_at  INTEGER NOT NULL,                 -- v15: epoch ms of the last write — the merge's latest-write-wins rule is a comparison of this number
    deleted_at  INTEGER                           -- v15: tombstone — NULL = alive, epoch ms = the parent's delete, which can then travel (D4)
);

CREATE INDEX idx_tracking_events_type ON tracking_events(type);

CREATE INDEX idx_tracking_events_timestamp_type ON tracking_events(timestamp DESC, type);

CREATE UNIQUE INDEX idx_tracking_events_uuid ON tracking_events(uuid);  -- v15

-- ── Reminder Dismissals ──────────────────────────────────────────

CREATE TABLE reminder_dismissals (
    baby_id      TEXT    NOT NULL DEFAULT '',      -- '' = shared by all babies (sentinel), never NULL
    item_id      TEXT    NOT NULL,                -- matches ReminderItem.id
    dismissed_at TIMESTAMP NOT NULL,              -- when the user last dismissed this reminder for this baby
    updated_at  INTEGER NOT NULL,                -- v15: epoch ms of the last write (identity is already the (baby_id, item_id) primary key)
    PRIMARY KEY (baby_id, item_id)
);

-- ── Reminder Settings ──────────────────────────────────────────

CREATE TABLE reminder_settings (
    baby_id      TEXT    NOT NULL DEFAULT '',      -- '' = shared by all babies (sentinel), never NULL
    item_id      TEXT    NOT NULL,                -- matches ReminderItem.id — a custom reminder uses 'custom_<id>'
    enabled      BOOLEAN NOT NULL,                -- whether this reminder is enabled for this baby
    time         TEXT,                            -- v14: per-reminder hour 'HH:mm' — NULL = inherit the global notification_time_of_day (B30)
    label        TEXT,                            -- v14: preset label override — NULL = the preset's own localized label (B33)
    frequency    TEXT,                            -- v14: frequency override code — NULL = the preset's own frequency; 'one_time' pairs with frequency_date
    interval_days INTEGER,                        -- v14: the every_n_days value, paired with frequency
    frequency_date TEXT,                          -- v14: 'yyyy-MM-dd' — the one-shot's OCCURRENCE date, not an end (only when frequency = 'one_time')
    end_date     TEXT,                            -- v14: 'yyyy-MM-dd' — 'until a date', inclusive last day the series may fire
    end_age_months INTEGER,                       -- v14: 'until an age', canonical whole months 0-180, resolved at read time against the birth date
    removed      INTEGER NOT NULL DEFAULT 0,      -- v14: 1 = the parent removed this preset: hidden, never due, restorable (distinct from enabled = 0)
    updated_at   INTEGER NOT NULL,               -- v15: epoch ms of the last write (identity is already the (baby_id, item_id) primary key)
    PRIMARY KEY (baby_id, item_id)
);

-- ── Custom Reminders ───────────────────────────────────────────

CREATE TABLE custom_reminders (
    id               INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    baby_id          TEXT    NOT NULL DEFAULT '',          -- '' = shared by all babies (sentinel)
    label            TEXT                              NOT NULL,  -- parent's own wording, 1..60 chars
    subtype_value    TEXT,                                 -- HealthSubtype value: the care whose absence makes the reminder due — NULL = detached reminder (manual completion only)
    frequency        TEXT    NOT NULL,                     -- daily | weekly | monthly | every_n_days | one_time
    interval_days    INTEGER,                              -- only for every_n_days: rolling length in days
    completion_source TEXT    NOT NULL DEFAULT 'from_events',  -- from_events | manual: what settles the reminder (migrated rows default to 'from_events', fresh installs to '')
    -- v14, and last on purpose: ALTER TABLE appends, so a migrated file has it
    -- in the same position (schema_parity_test compares column order).
    frequency_date   TEXT,                          -- only for one_time: the occurrence day, yyyy-MM-dd
    -- v15, appended after frequency_date for the same reason recorded there:
    -- ALTER TABLE appends, so a migrated file has them in this position
    -- (schema_parity_test compares column order).
    uuid             TEXT    NOT NULL,              -- v15: cross-device row identity (random v4, never derived from content)
    updated_at       INTEGER NOT NULL,              -- v15: epoch ms of the last write — the merge's latest-write-wins rule
    deleted_at       INTEGER                        -- v15: tombstone — NULL = alive, epoch ms = the parent's delete (D4)
);

-- ── Measurements ───────────────────────────────────────────────

CREATE TABLE measurements (
    id          INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    baby_id     TEXT,                               -- nullable, like tracking_events.baby_id
    kind        TEXT                              NOT NULL,  -- poids | taille | temperature
    value       TEXT                              NOT NULL,  -- AES-GCM ciphertext (iv:ciphertext base64), not a number
    unit        TEXT                              NOT NULL,  -- g | cm | degC
    recorded_at TIMESTAMP                         NOT NULL,
    notes       TEXT,                              -- encrypted, same pipeline as tracking events
    uuid        TEXT    NOT NULL,                  -- v15: cross-device row identity (random v4, never derived from content)
    updated_at  INTEGER NOT NULL,                  -- v15: epoch ms of the last write — the merge's latest-write-wins rule
    deleted_at  INTEGER                            -- v15: tombstone — NULL = alive, epoch ms = the parent's delete (D4)
);

CREATE INDEX idx_measurements_baby_kind_recorded ON measurements(baby_id, kind, recorded_at DESC);

CREATE UNIQUE INDEX idx_measurements_uuid ON measurements(uuid);  -- v15

-- ── Reminder Completions ───────────────────────────────────────

CREATE TABLE reminder_completions (
    id          INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
    baby_id     TEXT                              NOT NULL,  -- '' = shared by all babies (sentinel), never NULL
    item_id     TEXT                              NOT NULL,  -- matches ReminderItem.id
    completed_at TIMESTAMP                        NOT NULL,  -- append-only log: one row per "done" tap
    uuid        TEXT                              NOT NULL   -- v15: cross-device identity (no stamp, no tombstone: the journal is append-only)
);

CREATE INDEX idx_reminder_completions_baby_item ON reminder_completions(baby_id, item_id, completed_at DESC);

CREATE UNIQUE INDEX idx_reminder_completions_uuid ON reminder_completions(uuid);  -- v15

CREATE INDEX idx_reminder_dismissals_baby_item ON reminder_dismissals(baby_id, item_id);

CREATE INDEX idx_reminder_settings_baby_item ON reminder_settings(baby_id, item_id);

CREATE INDEX idx_custom_reminders_baby_id ON custom_reminders(baby_id);

CREATE INDEX idx_custom_reminders_label ON custom_reminders(label);

CREATE UNIQUE INDEX idx_custom_reminders_uuid ON custom_reminders(uuid);  -- v15

-- ── App Settings (v13) ─────────────────────────────────────────

CREATE TABLE app_settings (
    key         TEXT    PRIMARY KEY NOT NULL,     -- 'notifications_opt_in' | 'notification_time_of_day'
    value       TEXT    NOT NULL                  -- '0'/'1' for the opt-in flag, 'HH:mm' for the time of day
);
