import 'dart:math';

import 'package:duty/data/fun_facts.dart';
import 'package:duty/state/fun_fact_deck.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local fact deck includes required cards and estimate caveat', () {
    expect(
      dutyFunFacts.any(
        (fact) => fact.text.startsWith(
          'Fun fact by Danish Mateen: Garu kaki kiri lagi baik dari garu bontot.',
        ),
      ),
      isTrue,
    );
    expect(
      dutyFunFacts.any(
        (fact) =>
            fact.text.contains('50 times per minute') &&
            fact.text.contains('not a scientific maximum'),
      ),
      isTrue,
    );
    expect(dutyFunFacts.length, greaterThan(2));
  });

  test('randomized facts do not repeat next to each other across shuffles', () {
    final deck = FunFactDeck(random: Random(24));
    final sequence = List.generate(
      deck.factCount * 5,
      (index) => deck.factAt(index),
    );

    for (var index = 1; index < sequence.length; index++) {
      expect(sequence[index].id, isNot(sequence[index - 1].id));
    }

    for (var start = 0; start < sequence.length; start += deck.factCount) {
      final batch = sequence.skip(start).take(deck.factCount);
      expect(batch.map((fact) => fact.id).toSet(), hasLength(deck.factCount));
    }
  });
}
