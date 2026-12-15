import 'package:flutter/material.dart';

import '../data/session_repository.dart';
import '../models/profile.dart';
import '../state/floating_timer_controller.dart';
import '../state/profile_store.dart';
import '../state/timer_store.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';
import 'fun_facts_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class DutyShell extends StatefulWidget {
  const DutyShell({
    required this.profileStore,
    required this.timerStore,
    required this.floatingTimerController,
    required this.sessionRepository,
    required this.profile,
    super.key,
  });

  final ProfileStore profileStore;
  final TimerStore timerStore;
  final FloatingTimerController floatingTimerController;
  final SessionRepository sessionRepository;
  final Profile profile;

  @override
  State<DutyShell> createState() => _DutyShellState();
}

class _DutyShellState extends State<DutyShell> {
  static const _destinations = [
    NavigationDestination(
      key: Key('nav-home'),
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Home',
    ),
    NavigationDestination(
      key: Key('nav-history'),
      icon: Icon(Icons.calendar_month_outlined),
      selectedIcon: Icon(Icons.calendar_month_rounded),
      label: 'History',
    ),
    NavigationDestination(
      key: Key('nav-facts'),
      icon: Icon(Icons.auto_awesome_outlined),
      selectedIcon: Icon(Icons.auto_awesome_rounded),
      label: 'Fun Facts',
    ),
    NavigationDestination(
      key: Key('nav-settings'),
      icon: Icon(Icons.tune_rounded),
      selectedIcon: Icon(Icons.tune_rounded),
      label: 'Profile',
    ),
  ];

  final _pageController = PageController();
  int _selectedIndex = 0;
  bool _isNavigatingFromBottomBar = false;

  @override
  void initState() {
    super.initState();
    widget.timerStore.loadForProfile(widget.profile.id);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _isNavigatingFromBottomBar = true;
    setState(() => _selectedIndex = index);
    _pageController
        .animateToPage(
          index,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() => _isNavigatingFromBottomBar = false);
  }

  void _handlePageChanged(int index) {
    final previousIndex = _selectedIndex;
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }

    if (!_isNavigatingFromBottomBar && previousIndex == 0 && index == 1) {
      _goToPage(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: DutyColors.sunshine,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wc_rounded,
                      color: DutyColors.brown,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'DUTY',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.7,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    widget.profile.name,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(width: 8),
                  ProfileAvatar(avatar: widget.profile.avatar, size: 40),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                key: const Key('main-page-view'),
                controller: _pageController,
                onPageChanged: _handlePageChanged,
                children: [
                  HomeScreen(
                    onNavigate: _goToPage,
                    timerStore: widget.timerStore,
                    sessionRepository: widget.sessionRepository,
                    profileId: widget.profile.id,
                  ),
                  HistoryScreen(
                    profileId: widget.profile.id,
                    repository: widget.sessionRepository,
                  ),
                  const FunFactsScreen(),
                  SettingsScreen(
                    profileStore: widget.profileStore,
                    floatingTimerController: widget.floatingTimerController,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _goToPage,
        destinations: _destinations,
      ),
    );
  }
}
