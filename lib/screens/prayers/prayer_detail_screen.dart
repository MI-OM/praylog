import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../services/calendar_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'add_prayer_screen.dart';

class PrayerDetailScreen extends ConsumerStatefulWidget {
  final Prayer prayer;
  const PrayerDetailScreen({super.key, required this.prayer});

  @override
  ConsumerState<PrayerDetailScreen> createState() => _PrayerDetailScreenState();
}

class _PrayerDetailScreenState extends ConsumerState<PrayerDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late Prayer _prayer;
  bool _showLogForm = false;
  bool _showTestimonyForm = false;
  final _commentCtrl = TextEditingController();
  final _actionCtrl = TextEditingController();
  final _testimonyCtrl = TextEditingController();
  Visibility _testimonyVisibility = Visibility.private;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _prayer = widget.prayer;
  }

  @override
  void dispose() {
    _tabs.dispose();
    _commentCtrl.dispose(); _actionCtrl.dispose(); _testimonyCtrl.dispose();
    super.dispose();
  }

  Prayer get p => _prayer;

  Future<void> _logPrayed() async {
    setState(() => _saving = true);
    final entry = PrayerLogEntry(
      date: DateTime.now(),
      comment: _commentCtrl.text.trim(),
      action: _actionCtrl.text.trim(),
    );
    await ref.read(prayerServiceProvider).logPrayed(p.id, entry);
    _commentCtrl.clear(); _actionCtrl.clear();
    if (mounted) {
      setState(() { _saving = false; _showLogForm = false; });
      _toast('✓ Prayer logged');
    }
  }

  Future<void> _markAnswered() async {
    if (_testimonyCtrl.text.trim().isEmpty) {
      _toast('Please write a short testimony first');
      return;
    }
    setState(() => _saving = true);
    final user = ref.read(currentUserProvider);
    await ref.read(prayerServiceProvider).markAnswered(
      prayerId: p.id,
      userId: user!.uid,
      testimonyText: _testimonyCtrl.text.trim(),
      testimonyVisibility: _testimonyVisibility,
    );
    if (mounted) {
      setState(() { _saving = false; _showTestimonyForm = false; });
      _toast('🎉 Praise God! Testimony saved');
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _addToCalendar() async {
    final time = await _pickTime();
    if (time == null) return;
    final success = await CalendarService.addPrayerReminder(p, time);
    _toast(success ? '📅 Reminder added to calendar' : 'Could not open calendar');
  }

  Future<DateTime?> _pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 7, minute: 0),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: AppColors.gold, surface: AppColors.surface),
        ),
        child: child!,
      ),
    );
    if (picked == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
  }

  void _share() {
    final text = p.testimony != null
        ? '🙏 Testimony: ${p.title}\n\n${p.testimony!.text}\n\nShared from Praylog'
        : '🙏 Please pray: ${p.title}\n\nFor: ${p.personName}\n\n${p.note}\n\nShared from Praylog';
    Share.share(text);
  }

  Future<void> _editPrayer() async {
    final updated = await AddPrayerSheet.show(context, prayer: p);
    if (updated != null && mounted) {
      setState(() => _prayer = updated);
      _toast('✏️ Prayer updated');
    }
  }

  Future<void> _deletePrayer() async {
    await ref.read(prayerServiceProvider).deletePrayer(p.id);
    if (mounted) {
      _toast('🗑️ Prayer deleted');
      Navigator.pop(context, true);
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete prayer?'),
        content: const Text('This prayer will be removed permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await _deletePrayer();
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: AppText.dm(size: 14)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildAppBar() => SliverAppBar(
    expandedHeight: 120,
    pinned: true,
    backgroundColor: AppColors.bg,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: AppColors.cream),
      onPressed: () => Navigator.pop(context),
    ),
    actions: [
      IconButton(
        icon: const Icon(Icons.edit_outlined, color: AppColors.textDim),
        onPressed: _editPrayer,
      ),
      IconButton(
        icon: const Icon(Icons.delete_outline, color: AppColors.textDim),
        onPressed: _confirmDelete,
      ),
      IconButton(
        icon: const Icon(Icons.share_outlined, color: AppColors.textDim),
        onPressed: _share,
      ),
      IconButton(
        icon: const Icon(Icons.calendar_today_outlined, color: AppColors.textDim),
        onPressed: _addToCalendar,
      ),
    ],
    flexibleSpace: FlexibleSpaceBar(
      background: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [AppColors.gold.withOpacity(0.08), Colors.transparent],
          ),
        ),
      ),
      title: Text(p.title, style: AppText.cormorant(size: 17, weight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
      titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
    ),
  );

  Widget _buildBody() {
    final chainPrayers = p.chainId != null
        ? ref.watch(chainPrayersProvider(p.chainId!))
        : const AsyncValue.data(<Prayer>[]);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const Gap(20),
          _buildStats(),
          if (p.chainId != null) ...[
            const Gap(20),
            _buildChainSection(chainPrayers),
          ],
          const Gap(20),
          if (p.note.isNotEmpty) _buildNoteCard(),
          if (p.testimony != null) _buildTestimonyCard(),
          if (p.status != PrayerStatus.answered) _buildActions(),
          const Gap(20),
          _buildTimeline(),
          const Gap(20),
          _buildPrayerLog(),
          const Gap(40),
        ],
      ),
    );
  }

  Widget _buildHeader() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      UserAvatar(name: p.personName, size: 52),
      const Gap(14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.personName, style: AppText.dm(size: 15, weight: FontWeight.w600)),
            const Gap(2),
            Text(DateFormat('MMM d, yyyy').format(p.createdAt), style: AppText.caption),
            const Gap(8),
                Wrap(
              spacing: 6, runSpacing: 6,
              children: [
                StatusPill(p.status),
                _Chip(
                  p.category == PrayerCategory.custom
                    ? '• ${p.customCategory?.isNotEmpty == true ? p.customCategory! : 'Custom'}'
                    : '${p.category.name.categoryEmoji} ${p.category.name}',
                  AppColors.goldGlow,
                  AppColors.goldLight,
                ),
                _Chip('#${p.tag.name}', Colors.transparent, p.tag.name.tagColor),
                _Chip(p.durationLabel, Colors.transparent, AppColors.creamDim),
                if (p.location.isNotEmpty)
                  _Chip('📍 ${p.location}', Colors.transparent, AppColors.textDim),
              ],
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildStats() => Row(
    children: [
      _StatBox(value: '${p.daysActive}', label: 'Days Active'),
      const Gap(10),
      _StatBox(value: '${p.timesConfirmedPrayed}', label: 'Times Prayed'),
      const Gap(10),
      _StatBox(
        value: p.isPush ? '🔥' : (p.customDays != null ? '${p.customDays}d' : '1×'),
        label: 'Duration',
      ),
    ],
  );

  Widget _buildChainSection(AsyncValue<List<Prayer>> chainPrayers) => chainPrayers.when(
    data: (prayers) {
      final otherPrayers = prayers.where((item) => item.id != p.id).toList();
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prayer Chain', style: AppText.overline),
            const Gap(10),
            Text(p.chainTitle ?? 'Chain', style: AppText.cormorant(size: 18, weight: FontWeight.w600)),
            const Gap(6),
            Text('${prayers.length} related prayer${prayers.length == 1 ? '' : 's'} in this chain',
                style: AppText.caption.copyWith(color: AppColors.textDim)),
            if (otherPrayers.isNotEmpty) ...[
              const Gap(12),
              Column(
                children: otherPrayers.map((chainPrayer) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (_) => PrayerDetailScreen(prayer: chainPrayer),
                      ));
                    },
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(chainPrayer.title, style: AppText.dm(size: 14, weight: FontWeight.w600)),
                                const Gap(4),
                                Text('${chainPrayer.personName} · ${chainPrayer.status.name.toUpperCase()}',
                                    style: AppText.caption.copyWith(color: AppColors.textDim)),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      );
    },
    loading: () => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(child: CircularProgressIndicator()),
    ),
    error: (_, __) => const SizedBox.shrink(),
  );

  Widget _buildNoteCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: const Border(left: BorderSide(color: AppColors.gold, width: 3)),
      ),
      child: Text('"${p.note}"',
          style: AppText.cormorant(size: 16, italic: true, height: 1.7)),
    ),
  );

  Widget _buildTestimonyCard() => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.answered.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.answered.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('🎉  Testimony', style: AppText.dm(size: 12, weight: FontWeight.w700, color: AppColors.greenLight, letterSpacing: 0.06)),
              const Spacer(),
              Text(
                p.testimony!.visibility == Visibility.public ? '🌐 Public' : '🔒 Private',
                style: AppText.caption,
              ),
            ],
          ),
          const Gap(8),
          Text(p.testimony!.text, style: AppText.cormorant(size: 16, italic: true, height: 1.7)),
          const Gap(12),
          GestureDetector(
            onTap: _share,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.answered.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.answered.withOpacity(0.3)),
              ),
              child: Text('📤  Share testimony',
                  style: AppText.dm(size: 12, weight: FontWeight.w500, color: AppColors.greenLight)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildActions() => Column(
    children: [
      if (!_showLogForm && !_showTestimonyForm) ...[
        _ActionRow(
          icon: Icons.check_circle_outline,
          label: 'I Prayed This',
          color: AppColors.blueLight,
          bgColor: AppColors.openBg,
          onTap: () => setState(() => _showLogForm = true),
        ),
        const Gap(10),
        _ActionRow(
          icon: Icons.celebration_outlined,
          label: 'Mark as Answered 🎉',
          color: AppColors.greenLight,
          bgColor: AppColors.answeredBg,
          onTap: () => setState(() => _showTestimonyForm = true),
        ),
      ],

      // Log prayer form
      if (_showLogForm)
        _FormCard(
          title: 'Log this prayer',
          borderColor: AppColors.openBg,
          children: [
            AppInput(label: 'Comment (optional)', hint: 'What happened during prayer?', controller: _commentCtrl, maxLines: 2),
            AppInput(label: 'Action impressed (optional)', hint: 'e.g. Call them, send scripture...', controller: _actionCtrl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _showLogForm = false),
                    child: const Text('Cancel'),
                  ),
                ),
                const Gap(10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _logPrayed,
                    child: _saving
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bg))
                        : const Text('✓  Confirm Prayed'),
                  ),
                ),
              ],
            ),
          ],
        ),

      // Testimony form
      if (_showTestimonyForm)
        _FormCard(
          title: 'Write your testimony',
          borderColor: AppColors.answeredBg,
          children: [
            AppInput(
              label: 'What happened?',
              hint: 'God came through because...',
              controller: _testimonyCtrl,
              maxLines: 4,
            ),
            ChipSelector<Visibility>(
              label: 'Testimony Visibility',
              options: Visibility.values,
              selected: _testimonyVisibility,
              onSelect: (v) => setState(() => _testimonyVisibility = v),
              labelFor: (v) => v == Visibility.private ? '🔒  Private' : '🌐  Public',
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _showTestimonyForm = false),
                    child: const Text('Cancel'),
                  ),
                ),
                const Gap(10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.answered),
                    onPressed: _saving ? null : _markAnswered,
                    child: _saving
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('🎉  Mark Answered'),
                  ),
                ),
              ],
            ),
          ],
        ),
      const Gap(16),
    ],
  );

  Widget _buildTimeline() {
    if (p.statusHistory.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel('Status Timeline'),
        ...p.statusHistory.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final next = i + 1 < p.statusHistory.length ? p.statusHistory[i + 1] : null;
          final duration = next != null
              ? next.timestamp.difference(item.timestamp)
              : DateTime.now().difference(item.timestamp);
          final days = duration.inDays;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      color: item.status.name.statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (i < p.statusHistory.length - 1)
                    Container(width: 1, height: 32, color: AppColors.border),
                ],
              ),
              const Gap(12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      Text(
                        item.status.name[0].toUpperCase() + item.status.name.substring(1),
                        style: AppText.dm(size: 13, weight: FontWeight.w600,
                            color: item.status.name.statusColor),
                      ),
                      const Spacer(),
                      Text(
                        days == 0 ? 'Today' : '$days day${days > 1 ? 's' : ''}',
                        style: AppText.caption,
                      ),
                      const Gap(6),
                      Text(DateFormat('MMM d').format(item.timestamp), style: AppText.caption),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildPrayerLog() {
    if (p.prayerLog.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel('Prayer Log (${p.prayerLog.length})'),
        ...p.prayerLog.reversed.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 2, height: 48,
                margin: const EdgeInsets.only(left: 4, right: 14),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormat('EEE, MMM d · h:mm a').format(entry.date),
                        style: AppText.caption),
                    if (entry.comment.isNotEmpty) ...[
                      const Gap(3),
                      Text(entry.comment, style: AppText.bodySmall),
                    ],
                    if (entry.action.isNotEmpty) ...[
                      const Gap(3),
                      Text('→ ${entry.action}',
                          style: AppText.dm(size: 12, color: AppColors.goldLight)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }
}

// ─── Local widgets ────────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String value, label;
  const _StatBox({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(value, style: AppText.cormorant(size: 24, weight: FontWeight.w700, color: AppColors.goldLight)),
          const Gap(2),
          Text(label, style: AppText.caption, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color bg, fg;
  const _Chip(this.label, this.bg, this.fg);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(label, style: AppText.dm(size: 11, color: fg, weight: FontWeight.w500)),
  );
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color, bgColor;
  final VoidCallback onTap;
  const _ActionRow({required this.icon, required this.label, required this.color, required this.bgColor, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const Gap(8),
          Text(label, style: AppText.dm(size: 14, weight: FontWeight.w600, color: color)),
        ],
      ),
    ),
  );
}

class _FormCard extends StatelessWidget {
  final String title;
  final Color borderColor;
  final List<Widget> children;
  const _FormCard({required this.title, required this.borderColor, required this.children});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(title),
        ...children,
      ],
    ),
  );
}
