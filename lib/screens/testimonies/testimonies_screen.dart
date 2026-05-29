import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../prayers/prayer_detail_screen.dart';

class TestimoniesScreen extends ConsumerWidget {
  const TestimoniesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final testimoniesAsync = ref.watch(testimoniesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Testimonies', style: AppText.displayMedium),
                  const Gap(2),
                  Text(
                    'Every answered prayer — a monument to God\'s faithfulness',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ),

          testimoniesAsync.when(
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
              child: EmptyState(emoji: '⚠️', title: 'Could not load', subtitle: e.toString()),
            ),
            data: (prayers) => prayers.isEmpty
                ? const SliverToBoxAdapter(
                    child: EmptyState(
                      emoji: '⏳',
                      title: 'Testimonies are on the way',
                      subtitle: 'Keep praying — the harvest is coming',
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => _TestimonyCard(prayer: prayers[i]),
                        childCount: prayers.length,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TestimonyCard extends StatelessWidget {
  final Prayer prayer;
  const _TestimonyCard({required this.prayer});

  int get _journeyDays {
    final end = prayer.answeredAt ?? DateTime.now();
    return end.difference(prayer.createdAt).inDays;
  }

  void _share() {
    final text = '🎉 Testimony: ${prayer.title}\n\n'
        '${prayer.testimony?.text ?? ''}\n\n'
        'Prayer journey: $_journeyDays days\n\n'
        'Shared from Praylog';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PrayerDetailScreen(prayer: prayer)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gradient top bar
            Container(
              height: 3,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                gradient: const LinearGradient(
                  colors: [AppColors.answered, AppColors.gold],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    children: [
                      UserAvatar(name: prayer.personName, size: 40),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(prayer.title, style: AppText.headingCard),
                            const Gap(2),
                            Text(
                              '${prayer.personName} · answered ${prayer.answeredAt != null ? DateFormat('MMM d, yyyy').format(prayer.answeredAt!) : ''}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      StatusPill(prayer.status),
                    ],
                  ),

                  // Testimony text
                  if (prayer.testimony?.text != null && prayer.testimony!.text.isNotEmpty) ...[
                    const Gap(14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.answered.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.answered.withOpacity(0.15)),
                      ),
                      child: Text(
                        '"${prayer.testimony!.text}"',
                        style: AppText.cormorant(size: 15, italic: true, height: 1.7),
                      ),
                    ),
                  ],

                  const Gap(12),

                  // Footer: stats + share
                  Row(
                    children: [
                      // Journey badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.answered.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '🙏  ${prayer.prayerLog.length} prayed · ${_journeyDays}d journey',
                          style: AppText.dm(size: 11, color: AppColors.greenLight),
                        ),
                      ),
                      // Visibility badge
                      const Gap(8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          prayer.testimony?.visibility == Visibility.public ? '🌐  Public' : '🔒  Private',
                          style: AppText.caption,
                        ),
                      ),
                      const Spacer(),
                      // Share button
                      GestureDetector(
                        onTap: _share,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text('📤  Share', style: AppText.dm(size: 12, color: AppColors.textDim)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
