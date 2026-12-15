import 'package:flutter/material.dart';

import '../models/fun_fact.dart';
import '../state/fun_fact_deck.dart';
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
  final _deck = FunFactDeck();
  int _currentFact = 0;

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
                height: MediaQuery.sizeOf(context).width < 360 ? 400 : 330,
                child: PageView.builder(
                  key: const Key('fun-fact-page-view'),
                  controller: _factController,
                  onPageChanged: (index) {
                    setState(() => _currentFact = index);
                  },
                  itemBuilder: (context, index) {
                    final fact = _deck.factAt(index);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _FunFactCard(fact: fact),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_deck.factCount, (index) {
                  final selected = _currentFact % _deck.factCount == index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: selected ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: selected ? DutyColors.orange : DutyColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Fact ${_currentFact + 1} · swipe for another',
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

class _FunFactCard extends StatelessWidget {
  const _FunFactCard({required this.fact});

  final FunFact fact;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 360;
    return DutyCard(
      color: fact.color,
      padding: EdgeInsets.all(isCompact ? 18 : 26),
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
              style: TextStyle(fontSize: isCompact ? 62 : 74),
            ),
          ),
          if (isCompact) ...[
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  fact.text,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(height: 1.25),
                ),
              ),
            ),
          ] else ...[
            const Spacer(),
            Text(
              fact.text,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}
