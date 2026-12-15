import 'package:flutter/material.dart';

class FunFact {
  const FunFact({
    required this.id,
    required this.category,
    required this.text,
    required this.emoji,
    required this.color,
  });

  final String id;
  final String category;
  final String text;
  final String emoji;
  final Color color;
}
