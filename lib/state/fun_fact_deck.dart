import 'dart:math';

import '../data/fun_facts.dart';
import '../models/fun_fact.dart';

class FunFactDeck {
  FunFactDeck({List<FunFact> facts = dutyFunFacts, Random? random})
    : _facts = List.unmodifiable(facts),
      _random = random ?? Random() {
    if (_facts.length < 2) {
      throw ArgumentError.value(
        facts,
        'facts',
        'At least two facts are needed to prevent immediate repeats.',
      );
    }
    _appendBatch();
  }

  final List<FunFact> _facts;
  final Random _random;
  final List<FunFact> _sequence = [];

  int get factCount => _facts.length;

  FunFact factAt(int index) {
    if (index < 0) {
      throw RangeError.index(index, _sequence);
    }
    while (_sequence.length <= index) {
      _appendBatch();
    }
    return _sequence[index];
  }

  void _appendBatch() {
    final batch = _facts.toList()..shuffle(_random);
    if (batch.length > 1 &&
        _sequence.isNotEmpty &&
        batch.first.id == _sequence.last.id) {
      final alternateIndex = batch.indexWhere(
        (fact) => fact.id != _sequence.last.id,
      );
      final first = batch.first;
      batch[0] = batch[alternateIndex];
      batch[alternateIndex] = first;
    }
    _sequence.addAll(batch);
  }
}
