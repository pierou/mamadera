import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/uuid.dart';

/// Row identity for the two-phone merge (`PLAN-sync-phase-a.md` D7, M1).
///
/// What is pinned here, and why each one is load-bearing rather than cosmetic:
///
/// * **Shape** — the importer refuses a malformed `uuid` outright (plan §4), so
///   anything this function writes that its own check would reject is a backup
///   the app cannot restore.
/// * **Version and variant nibbles** — random bits in those positions make a
///   value that is *nearly* a UUID and fails every strict parser.
/// * **No sentinel collision** — `''` and `0` are the migration's poison values
///   (plan §3); an identity that could ever come back empty is the hole the
///   migration test then has to catch.
/// * **Uniqueness** — a collision is not a crash, it is two rows of a baby's
///   history merging into one on the other phone.
void main() {
  final RegExp canonical = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  group('newUuid', () {
    test('is the canonical 36-character dashed form', () {
      final String id = newUuid();

      expect(id.length, 36);
      expect(id.split('-').map((String g) => g.length), <int>[8, 4, 4, 4, 12]);
      expect(canonical.hasMatch(id), isTrue, reason: '$id is not a v4 UUID');
    });

    test('carries version 4 in the version nibble', () {
      for (int i = 0; i < 200; i++) {
        expect(newUuid()[14], '4');
      }
    });

    test('carries an RFC 4122 variant: one of 8, 9, a, b', () {
      const Set<String> variantNibbles = <String>{'8', '9', 'a', 'b'};

      for (int i = 0; i < 200; i++) {
        expect(variantNibbles.contains(newUuid()[19]), isTrue);
      }
    });

    test('is lowercase hexadecimal apart from the dashes', () {
      final String id = newUuid();

      expect(
        id.replaceAll('-', '').split('').every((String c) {
          return RegExp('[0-9a-f]').hasMatch(c);
        }),
        isTrue,
        reason: '$id contains a character outside the lowercase hex alphabet',
      );
    });

    test('never returns the migration sentinel', () {
      // `''` is the poison value the v15 backfill must leave behind (plan §3);
      // an empty identity is the one value a UNIQUE index would collide on.
      for (int i = 0; i < 100; i++) {
        expect(newUuid(), isNotEmpty);
      }
    });

    test('does not repeat itself across 10 000 values', () {
      final Set<String> ids = <String>{
        for (int i = 0; i < 10000; i++) newUuid()
      };

      expect(ids.length, 10000);
    });

    test('does not reuse a prefix or a suffix across values', () {
      // A generator whose first or last group is constant would pass the shape
      // test and still collide the moment two devices generate in volume.
      final List<String> ids = <String>[
        for (int i = 0; i < 500; i++) newUuid(),
      ];
      final List<String> firstGroups =
          ids.map((String id) => id.substring(0, 8)).toList();
      final List<String> lastGroups =
          ids.map((String id) => id.substring(24)).toList();

      expect(firstGroups.toSet().length, greaterThan(450));
      expect(lastGroups.toSet().length, greaterThan(450));
      expect(firstGroups.first == lastGroups.first, isFalse);
    });

    test('is accepted by its own importer gate', () {
      for (int i = 0; i < 50; i++) {
        expect(isUuid(newUuid()), isTrue);
      }
    });
  });

  group('isUuid', () {
    test('refuses the empty string, which is a database sentinel, not an id',
        () {
      expect(isUuid(''), isFalse);
    });

    test('refuses a UUID-shaped value with a wrong version nibble', () {
      expect(
        isUuid('3f2504e0-4f89-11d3-9a0c-0305e82c3301'),
        isFalse,
        reason: 'a v1 UUID is not what this app writes',
      );
      expect(isUuid('3f2504e0-4f89-71d3-9a0c-0305e82c3301'), isFalse);
    });

    test('refuses a wrong variant nibble', () {
      expect(isUuid('3f2504e0-4f89-41d3-1a0c-0305e82c3301'), isFalse);
      expect(isUuid('3f2504e0-4f89-41d3-fa0c-0305e82c3301'), isFalse);
    });

    test('refuses uppercase: this build only ever writes lowercase', () {
      expect(isUuid('3F2504E0-4F89-41D3-9A0C-0305E82C3301'), isFalse);
    });

    test('refuses the same value without its dashes or with a short group', () {
      expect(isUuid('3f2504e04f8941d39a0c0305e82c3301'), isFalse);
      expect(isUuid('3f2504e-4f89-41d3-9a0c-0305e82c3301'), isFalse);
      expect(isUuid('3f2504e0-4f89-41d3-9a0c-0305e82c330'), isFalse);
    });

    test('refuses non-hexadecimal digits inside an otherwise correct shape',
        () {
      expect(isUuid('3f2504e0-4f89-41d3-9a0z-0305e82c3301'), isFalse);
    });

    test('refuses surrounding whitespace a hand-edited file would carry', () {
      const String id = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';

      expect(isUuid(id), isTrue);
      expect(isUuid(' $id'), isFalse);
      expect(isUuid('$id\n'), isFalse);
    });
  });
}
