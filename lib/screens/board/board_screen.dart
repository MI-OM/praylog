import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../models/group_model.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../prayers/prayer_detail_screen.dart';

class BoardScreen extends ConsumerWidget {
  const BoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(myGroupsProvider);
    final selectedGroupId = ref.watch(selectedGroupIdProvider);
    final boardAsync = selectedGroupId == null
        ? ref.watch(publicBoardProvider)
        : ref.watch(groupBoardProvider(selectedGroupId));
    final user = ref.read(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Prayer Board', style: AppText.displayMedium),
                  const Gap(2),
                  Text(selectedGroupId == null
                      ? 'Join the community in lifting these up'
                      : 'Shared board: ${groupsAsync.asData?.value.firstWhere((group) => group.id == selectedGroupId, orElse: () => Group(id: '', name: 'Group', ownerId: '', members: const [], createdAt: DateTime.now())).name}',
                      style: AppText.caption),
                  const Gap(16),
                  groupsAsync.when(
                    data: (groups) => groups.isEmpty
                        ? const SizedBox.shrink()
                        : _buildGroupSelector(groups, selectedGroupId, ref),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  boardAsync.when(
                    data: (prayers) => _buildBoardStats(prayers),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),

          // ── Board list ───────────────────────────────────────────────────────
          boardAsync.when(
            loading: () => SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, __) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: PrayerCardShimmer(),
                ),
                childCount: 3,
              ),
            ),
            error: (e, _) => SliverToBoxAdapter(
              child: EmptyState(emoji: '⚠️', title: 'Could not load board', subtitle: e.toString()),
            ),
            data: (prayers) => prayers.isEmpty
                ? SliverToBoxAdapter(
                    child: Column(
                      children: [
                        const EmptyState(
                          emoji: '🌿',
                          title: 'Board is empty',
                          subtitle: 'Be the first to share a prayer need',
                        ),
                        _buildSharePrompt(context),
                      ],
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => PrayerCard(
                          prayer: prayers[i],
                          showPublicActions: true,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PrayerDetailScreen(prayer: prayers[i]),
                            ),
                          ),
                          onLike: () => ref.read(prayerServiceProvider)
                              .toggleLike(prayers[i].id, user!.uid),
                          onPray: () {
                            ref.read(prayerServiceProvider)
                                .addToPrayerList(prayers[i].id, user!.uid);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('🙏 Added to your prayer list', style: AppText.dm(size: 14)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                        childCount: prayers.length,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBoardStats(List<Prayer> prayers) {
    final totalLikes = prayers.fold(0, (s, p) => s + p.likedBy.length);
    final totalPraying = prayers.fold(0, (s, p) => s + p.prayedBy.length);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _BoardStat(emoji: '🙏', value: '${prayers.length}', label: 'Active'),
          _divider(),
          _BoardStat(emoji: '❤️', value: '$totalLikes', label: 'Lifted up'),
          _divider(),
          _BoardStat(emoji: '✅', value: '$totalPraying', label: 'Praying'),
        ],
      ),
    );
  }

  Widget _buildGroupSelector(List<Group> groups, String? selectedGroupId, WidgetRef ref) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        GestureDetector(
          onTap: () => ref.read(selectedGroupIdProvider.notifier).state = null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: selectedGroupId == null ? AppColors.goldGlow : AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selectedGroupId == null ? AppColors.gold : AppColors.border),
            ),
            child: Text('Public board', style: AppText.dm(size: 13, color: selectedGroupId == null ? AppColors.goldLight : AppColors.textDim)),
          ),
        ),
        ...groups.map((group) {
          final selected = group.id == selectedGroupId;
          return GestureDetector(
            onTap: () => ref.read(selectedGroupIdProvider.notifier).state = group.id,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.goldGlow : AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? AppColors.gold : AppColors.border),
              ),
              child: Text(group.name, style: AppText.dm(size: 13, color: selected ? AppColors.goldLight : AppColors.textDim)),
            ),
          );
        }).toList(),
      ],
    ),
  );

  Widget _divider() => Container(width: 1, height: 36, color: AppColors.border);

  Widget _buildSharePrompt(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text('Start the conversation', style: AppText.cormorant(size: 18, weight: FontWeight.w600)),
          const Gap(6),
          Text(
            'When you add a prayer as Public, it appears here for the community to lift up.',
            style: AppText.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _BoardStat extends StatelessWidget {
  final String emoji, value, label;
  const _BoardStat({required this.emoji, required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const Gap(2),
        Text(value, style: AppText.cormorant(size: 22, weight: FontWeight.w700, color: AppColors.goldLight)),
        Text(label, style: AppText.dm(size: 10, color: AppColors.textDim)),
      ],
    ),
  );
}
