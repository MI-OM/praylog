import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../board/board_screen.dart';
import '../prayers/add_prayer_screen.dart';
import '../prayers/prayers_screen.dart';
import '../testimonies/testimonies_screen.dart';
import 'profile_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with SingleTickerProviderStateMixin {
  int _currentTab = 0;
  late AnimationController _fabAnim;

  final _screens = const [
    PrayersScreen(),
    BoardScreen(),
    TestimoniesScreen(),
    ProfileScreen(),
  ];

  final _navItems = const [
    _NavItem(icon: '🙏', label: 'Prayers'),
    _NavItem(icon: '🌐', label: 'Board'),
    _NavItem(icon: '✨', label: 'Praise'),
    _NavItem(icon: '👤', label: 'Me'),
  ];

  @override
  void initState() {
    super.initState();
    _fabAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
    _fabAnim.forward();
  }

  @override
  void dispose() { _fabAnim.dispose(); super.dispose(); }

  void _switchTab(int i) {
    HapticFeedback.selectionClick();
    setState(() => _currentTab = i);
  }

  Future<void> _openAddPrayer() async {
    HapticFeedback.mediumImpact();
    final prayer = await AddPrayerSheet.show(context);
    if (prayer != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🙏  Prayer added — heaven is listening', style: AppText.dm(size: 14)),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          // Subtle radial glow at top
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1),
                  radius: 1.0,
                  colors: [AppColors.gold.withOpacity(0.05), Colors.transparent],
                ),
              ),
            ),
          ),

          // Screen content
          SafeArea(
            child: Column(
              children: [
                // ── Top app bar ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 16, 0),
                  child: Row(
                    children: [
                      RichText(
                        text: TextSpan(children: [
                          TextSpan(text: 'Pray', style: AppText.cormorant(size: 28, weight: FontWeight.w300)),
                          TextSpan(text: 'log', style: AppText.cormorant(size: 28, weight: FontWeight.w700, color: AppColors.gold)),
                        ]),
                      ),
                      const Spacer(),
                      // Greeting
                      Text(
                        'Hi, ${user?.displayName?.split(' ').first ?? 'friend'} 👋',
                        style: AppText.dm(size: 13, color: AppColors.textDim),
                      ),
                      const Gap(10),
                      GestureDetector(
                        onTap: () => _switchTab(3),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _currentTab == 3 ? AppColors.gold : AppColors.border,
                              width: 1.5,
                            ),
                          ),
                          child: UserAvatar(name: user?.displayName ?? '', size: 32),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Main content ─────────────────────────────────────────────
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_currentTab),
                      child: _screens[_currentTab],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),

      // ── Bottom nav ───────────────────────────────────────────────────────────
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentTab,
        items: _navItems,
        onTap: _switchTab,
        onFabTap: _openAddPrayer,
      ),
    );
  }
}

// ─── Bottom Navigation ────────────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;
  final VoidCallback onFabTap;

  const _BottomNav({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.onFabTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              // Left two tabs
              ...[0, 1].map((i) => _NavButton(
                item: items[i],
                isSelected: currentIndex == i,
                onTap: () => onTap(i),
              )),

              // FAB in centre
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: onFabTap,
                    child: Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.goldLight, AppColors.gold],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withOpacity(0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add, color: AppColors.bg, size: 28),
                    ),
                  )
                    .animate(onPlay: (c) => c.forward())
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1, 1),
                      duration: 400.ms,
                      curve: Curves.elasticOut,
                    ),
                ),
              ),

              // Right two tabs
              ...[2, 3].map((i) => _NavButton(
                item: items[i],
                isSelected: currentIndex == i,
                onTap: () => onTap(i),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;
  const _NavButton({required this.item, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        opacity: isSelected ? 1.0 : 0.45,
        duration: const Duration(milliseconds: 200),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(fontSize: isSelected ? 24 : 22),
              child: Text(item.icon),
            ),
            const Gap(2),
            Text(
              item.label,
              style: AppText.dm(
                size: 10,
                weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? AppColors.goldLight : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem {
  final String icon, label;
  const _NavItem({required this.icon, required this.label});
}
