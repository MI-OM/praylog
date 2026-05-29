import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'prayer_detail_screen.dart';

class PrayersScreen extends ConsumerStatefulWidget {
  const PrayersScreen({super.key});

  @override
  ConsumerState<PrayersScreen> createState() => _PrayersScreenState();
}

class _PrayersScreenState extends ConsumerState<PrayersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = ref.watch(filteredPrayersProvider);
    final stats = ref.watch(prayerStatsProvider);
    final filter = ref.watch(prayerFilterProvider);
    final searchQuery = ref.watch(prayerSearchQueryProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [ 
          // ── Header ──────────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('My Prayers', style: AppText.displayMedium),
                  const Gap(2),
                  Text(
                    '${stats.total} prayer${stats.total != 1 ? 's' : ''} · ${stats.answered} answered',
                    style: AppText.caption,
                  ),
                  const Gap(16),
                  _buildStatsRow(stats),
                  const Gap(16),
                  AppInput(
                    label: 'Search prayers',
                    hint: 'Title, person, or note',
                    controller: _searchController,
                    onChanged: (value) => ref.read(prayerSearchQueryProvider.notifier).state = value,
                    suffix: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(prayerSearchQueryProvider.notifier).state = '';
                            },
                          )
                        : null,
                  ),
                  const Gap(16),
                ],
              ),
            ),
          ),

          // ── Filter Chips ─────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: PrayerFilter.values.map((f) {
                  final isSelected = filter == f;
                  final count = switch (f) {
                    PrayerFilter.all      => stats.total,
                    PrayerFilter.open     => stats.open,
                    PrayerFilter.ongoing  => stats.ongoing,
                    PrayerFilter.answered => stats.answered,
                  };
                  return GestureDetector(
                    onTap: () => ref.read(prayerFilterProvider.notifier).state = f,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8, bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.gold : AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? AppColors.gold : AppColors.border),
                      ),
                      child: Text(
                        '${f.name[0].toUpperCase()}${f.name.substring(1)} ($count)',
                        style: AppText.dm(
                          size: 13,
                          weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? AppColors.bg : AppColors.textDim,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── Prayer List ────────────────────────────────────────────────────
          ref.watch(myPrayersProvider).when(
            loading: () => SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, __) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: PrayerCardShimmer(),
                ),
                childCount: 4,
              ),
            ),
            error: (e, _) => SliverToBoxAdapter(
              child: Center(child: Text('Error: $e', style: AppText.bodySmall)),
            ),
            data: (_) => filtered.isEmpty
                ? SliverToBoxAdapter(
                    child: EmptyState(
                      emoji: '🕊️',
                      title: searchQuery.isNotEmpty
                          ? 'No results for "${searchQuery}"'
                          : filter == PrayerFilter.all
                              ? 'No prayers yet'
                              : 'No ${filter.name} prayers',
                      subtitle: searchQuery.isNotEmpty
                          ? 'Try a different keyword or clear your search.'
                          : filter == PrayerFilter.all
                              ? 'Tap + to begin your prayer journey'
                              : 'Your ${filter.name} prayers will appear here',
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => PrayerCard(
                          prayer: filtered[i],
                          onTap: () => _openDetail(context, filtered[i]),
                        ),
                        childCount: filtered.length,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(PrayerStats stats) {
    final pct = (stats.answeredRate * 100).toStringAsFixed(0);
    return Row(
      children: [
        _MiniStat(value: '${stats.open}', label: 'Open', color: AppColors.open),
        const Gap(10),
        _MiniStat(value: '${stats.ongoing}', label: 'Ongoing', color: AppColors.ongoing),
        const Gap(10),
        _MiniStat(value: '${stats.answered}', label: 'Answered', color: AppColors.answered),
        const Gap(10),
        _MiniStat(value: '$pct%', label: 'Faith rate', color: AppColors.gold),
      ],
    );
  }

  void _openDetail(BuildContext context, Prayer prayer) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PrayerDetailScreen(prayer: prayer)),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _MiniStat({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(value, style: AppText.cormorant(size: 20, weight: FontWeight.w700, color: color)),
          Text(label, style: AppText.dm(size: 10, color: AppColors.textDim)),
        ],
      ),
    ),
  );
}
