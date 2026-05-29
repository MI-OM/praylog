import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final stats = ref.watch(prayerStatsProvider);
    final answeredHistory = ref.watch(answeredHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(user?.displayName ?? 'Prayer Warrior', user?.email ?? ''),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const Gap(20),
                  _buildFaithStats(stats, answeredHistory),
                  const Gap(24),
                  SectionLabel('Settings'),
                  _buildSettingsGroup([
                    _SettingRow(icon: '🔔', label: 'Prayer reminders', trailing: _Switch()),
                    _SettingRow(icon: '🌐', label: 'Show me on public board', trailing: _Switch(value: true)),
                    _SettingRow(icon: '📅', label: 'Default calendar', value: 'Google Calendar'),
                  ]),
                  const Gap(16),
                  SectionLabel('Account'),
                  _buildSettingsGroup([
                    _SettingRow(icon: '✉️', label: 'Email', value: user?.email ?? '—'),
                    _SettingRow(icon: '🔒', label: 'Privacy & Data'),
                    _SettingRow(icon: '📤', label: 'Export my prayers', onTap: () => _exportPrayers(context, ref)),
                  ]),
                  const Gap(16),
                  SectionLabel('About'),
                  _buildSettingsGroup([
                    _SettingRow(icon: '⭐', label: 'Rate Praylog'),
                    _SettingRow(icon: '💬', label: 'Send feedback'),
                    _SettingRow(icon: 'ℹ️', label: 'Version', value: '1.0.0'),
                  ]),
                  const Gap(24),
                  _buildSignOutButton(context, ref),
                  const Gap(40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String name, String email) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 48, 20, 28),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.gold.withOpacity(0.1), Colors.transparent],
      ),
    ),
    child: Column(
      children: [
        UserAvatar(name: name, size: 72),
        const Gap(12),
        Text(name, style: AppText.cormorant(size: 24, weight: FontWeight.w600)),
        const Gap(4),
        Text(email, style: AppText.caption),
        const Gap(10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.goldGlow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold.withOpacity(0.3)),
          ),
          child: Text('🙏  Prayer Warrior', style: AppText.dm(size: 12, weight: FontWeight.w600, color: AppColors.goldLight)),
        ),
      ],
    ),
  );

  Widget _buildFaithStats(PrayerStats stats, List<AnsweredDay> answeredHistory) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('FAITH RECORD', style: AppText.overline),
        const Gap(14),
        Row(
          children: [
            _FaithStat('${stats.total}', 'Total Prayers', AppColors.blueLight),
            _FaithStat('${stats.answered}', 'Answered', AppColors.answered),
            _FaithStat('${stats.totalPrayedCount}', 'Times Prayed', AppColors.gold),
            _FaithStat(
              '${(stats.answeredRate * 100).toStringAsFixed(0)}%',
              'Faith Rate',
              AppColors.goldLight,
            ),
          ],
        ),
        const Gap(14),
        Row(
          children: [
            Expanded(
              child: _FaithStat('${stats.streak}', 'Prayer Streak', AppColors.greenLight),
            ),
          ],
        ),
        const Gap(14),
        // Progress bar
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Answered prayers', style: AppText.dm(size: 12, color: AppColors.textDim)),
                Text('${stats.answered} / ${stats.total}', style: AppText.dm(size: 12, color: AppColors.goldLight)),
              ],
            ),
            const Gap(6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: stats.answeredRate,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                minHeight: 6,
              ),
            ),
          ],
        ),
        const Gap(18),
        SectionLabel('Answered Rate (Last 7 days)'),
        _AnsweredHistoryChart(answeredHistory: answeredHistory),
      ],
    ),
  );

  Widget _buildSettingsGroup(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: children.asMap().entries.map((e) {
        final isLast = e.key == children.length - 1;
        return Column(
          children: [
            e.value,
            if (!isLast) Divider(height: 1, color: AppColors.border, indent: 48),
          ],
        );
      }).toList(),
    ),
  );

  void _exportPrayers(BuildContext context, WidgetRef ref) {
    final prayers = ref.read(myPrayersProvider).valueOrNull ?? [];
    if (prayers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No prayers to export', style: AppText.dm(size: 13))),
      );
      return;
    }

    String escape(String value) {
      final text = value.replaceAll('"', '""');
      if (text.contains(',') || text.contains('\n') || text.contains('"')) {
        return '"$text"';
      }
      return text;
    }

    final csv = StringBuffer();
    csv.writeln('Title,Person,Note,Category,Tag,Duration,Status,Created At,Answered At,Times Prayed,Visibility,Location');
    for (final prayer in prayers) {
      final categoryLabel = prayer.category == PrayerCategory.custom
        ? (prayer.customCategory?.isNotEmpty ?? false ? prayer.customCategory! : 'Custom')
        : prayer.category.name;
      csv.writeln([
        escape(prayer.title),
        escape(prayer.personName),
        escape(prayer.note),
        escape(categoryLabel),
        escape(prayer.tag.name),
        escape(prayer.duration.name),
        escape(prayer.status.name),
        escape(prayer.createdAt.toIso8601String()),
        escape(prayer.answeredAt?.toIso8601String() ?? ''),
        escape(prayer.prayerLog.length.toString()),
        escape(prayer.visibility.name),
        escape(prayer.location),
      ].join(','));
    }

    Share.share(
      csv.toString(),
      subject: 'Praylog export — ${DateTime.now().toIso8601String().split('T').first}',
    );
  }

  Widget _buildSignOutButton(BuildContext context, WidgetRef ref) => GestureDetector(
    onTap: () async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Sign out?', style: AppText.cormorant(size: 20, weight: FontWeight.w600)),
          content: Text('Your prayers are safely saved in the cloud.', style: AppText.bodySmall),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: AppText.dm(size: 14, color: AppColors.textDim)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Sign out', style: AppText.dm(size: 14, color: AppColors.error)),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await ref.read(authServiceProvider).signOut();
      }
    },
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.error.withOpacity(0.2)),
      ),
      alignment: Alignment.center,
      child: Text('Sign out', style: AppText.dm(size: 15, weight: FontWeight.w600, color: AppColors.error)),
    ),
  );
}

// ─── Local Widgets ─────────────────────────────────────────────────────────────
class _FaithStat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _FaithStat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(value, style: AppText.cormorant(size: 22, weight: FontWeight.w700, color: color)),
        const Gap(2),
        Text(label, style: AppText.dm(size: 10, color: AppColors.textDim), textAlign: TextAlign.center),
      ],
    ),
  );
}

class _SettingRow extends StatelessWidget {
  final String icon, label;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _SettingRow({required this.icon, required this.label, this.value, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      color: onTap != null ? AppColors.surface : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const Gap(12),
            Expanded(
              child: Text(label, style: AppText.dm(size: 14)),
            ),
            if (value != null)
              Text(value!, style: AppText.dm(size: 13, color: AppColors.textDim)),
            if (trailing != null)
              trailing!
            else if (value == null)
              const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    ),
  );
}

class _Switch extends StatefulWidget {
  final bool value;
  const _Switch({this.value = false});
  @override
  State<_Switch> createState() => _SwitchState();
}

class _SwitchState extends State<_Switch> {
  late bool _value;
  @override
  void initState() { super.initState(); _value = widget.value; }
  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: 0.8,
    child: Switch(
      value: _value,
      onChanged: (v) => setState(() => _value = v),
      activeColor: AppColors.gold,
      inactiveTrackColor: AppColors.border,
    ),
  );
}

class _AnsweredHistoryChart extends StatelessWidget {
  final List<AnsweredDay> answeredHistory;
  const _AnsweredHistoryChart({required this.answeredHistory});

  String _shortLabel(DateTime date) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final maxCount = answeredHistory.fold<int>(0, (max, day) => day.answered > max ? day.answered : max);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Gap(10),
          Row(
            children: answeredHistory.map((day) {
              final height = maxCount == 0 ? 10.0 : 10.0 + (day.answered / maxCount) * 60.0;
              return Expanded(
                child: Column(
                  children: [
                    Text('${day.answered}', style: AppText.dm(size: 12, weight: FontWeight.w600)),
                    const Gap(6),
                    Container(
                      height: height,
                      width: 16,
                      decoration: BoxDecoration(
                        color: AppColors.gold,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const Gap(6),
                    Text(_shortLabel(day.date), style: AppText.caption),
                  ],
                ),
              );
            }).toList(),
          ),
          const Gap(10),
          Text('Answered prayers per day', style: AppText.dm(size: 12, color: AppColors.textDim)),
        ],
      ),
    );
  }
}
