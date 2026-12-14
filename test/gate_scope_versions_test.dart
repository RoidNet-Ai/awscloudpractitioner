// tool/gate_scope.tsv is a set of claims about gates: "this gate does not apply
// to this repo, as of gate version N, for this reason". Its own header says a
// declaration that cannot go stale is a silent exemption, and that a gate which
// learns a new shape makes the old row false.
//
// Nothing in the repo read those versions; the fleet's runner does, but a stale
// row would otherwise be found only when somebody ran the whole fleet. This reads
// each gate's GATE_VERSION out of the gate itself and fails when a row disagrees,
// which is the cheapest place for that check to live.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The rows of tool/gate_scope.tsv, as (gate, version, reason).
List<(String, String, String)> _rows() {
  final file = File('tool/gate_scope.tsv');
  if (!file.existsSync()) return const [];
  final rows = <(String, String, String)>[];
  for (final line in file.readAsLinesSync()) {
    final t = line.trimRight();
    if (t.trim().isEmpty || t.trimLeft().startsWith('#')) continue;
    final parts = t.split('\t');
    expect(parts.length, greaterThanOrEqualTo(3),
        reason: 'a scope row is <gate>\\t<version>\\t<reason> and this one is not: '
            '"$t"');
    rows.add((parts[0].trim(), parts[1].trim(), parts.sublist(2).join(' ').trim()));
  }
  return rows;
}

/// The GATE_VERSION a gate prints, or null when the file has none.
String? _gateVersion(String gate) {
  final file = File('tool/${gate}_gate.py');
  if (!file.existsSync()) return null;
  final match = RegExp(r"""GATE_VERSION\s*=\s*['"](\d+)['"]""")
      .firstMatch(file.readAsStringSync());
  return match?.group(1);
}

void main() {
  test('every declared gate still has the version its row was written for', () {
    final rows = _rows();
    if (rows.isEmpty) {
      // No declarations is a valid state, and this test must not invent work.
      return;
    }
    final problems = <String>[];
    for (final (gate, version, reason) in rows) {
      final current = _gateVersion(gate);
      if (current == null) {
        problems.add('$gate: the row declares it, but tool/${gate}_gate.py is not '
            'there or prints no GATE_VERSION');
        continue;
      }
      if (current != version) {
        problems.add('$gate: declared for version $version, the gate is now at '
            '$current, so the exemption has to be re-checked');
      }
      if (reason.isEmpty) {
        problems.add('$gate: the row gives no reason, so it is an unexplained '
            'exemption');
      }
    }
    expect(problems, isEmpty,
        reason: 'a stale or unexplained scope row says a gate does not apply when '
            'it might:\n${problems.join('\n')}');
  });
}
