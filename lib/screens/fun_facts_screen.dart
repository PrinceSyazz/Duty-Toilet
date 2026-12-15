import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/duty_card.dart';
import '../widgets/screen_heading.dart';

class FunFactsScreen extends StatefulWidget {
  const FunFactsScreen({super.key});

  @override
  State<FunFactsScreen> createState() => _FunFactsScreenState();
}

class _FunFactsScreenState extends State<FunFactsScreen> {
  final _factController = PageController();
  int _currentFact = 0;

  static const _facts = [
    (
      emoji: '🧻',
      category: 'BATHROOM WISDOM',
      text:
          'Fun fact by Danish Mateen: Garu kaki kiri lagi baik dari garu bontot.',
      color: Color(0xFFFFE7B8),
    ),
    (
      emoji: '🙌',
      category: 'VERY SCIENTIFIC-ISH',
      text:
          'Humans can scratch up to 50 times per minute! (A highly '
          'questionable bathroom estimate, not a scientific maximum.)',
      color: Color(0xFFE8EFD9),
    ),
  ];

  @override
  void dispose() {
    _factController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeading(
                eyebrow: 'Knowledge you did not ask for',
                title: 'Fun Facts',
                description: 'Swipe through a little loo-side trivia.',
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 330,
                child: PageView.builder(
                  key: const Key('fun-fact-page-view'),
                  controller: _factController,
                  itemCount: _facts.length,
                  onPageChanged: (index) {
                    setState(() => _currentFact = index);
                  },
                  itemBuilder: (context, index) {
                    final fact = _facts[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: DutyCard(
                        color: fact.color,
                        padding: const EdgeInsets.all(26),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fact.category,
                              style: const TextStyle(
                                color: DutyColors.brown,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const Spacer(),
                            Center(
                              child: Text(
                                fact.emoji,
                                style: const TextStyle(fontSize: 74),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              fact.text,
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(height: 1.35),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_facts.length, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentFact == index ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _currentFact == index
                          ? DutyColors.orange
                          : DutyColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Swipe to reveal the next one',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
