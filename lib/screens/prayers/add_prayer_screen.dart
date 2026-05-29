import 'package:flutter/material.dart' hide Visibility;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../models/group_model.dart';
import '../../models/prayer_model.dart';
import '../../providers/providers.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';

class AddPrayerSheet extends ConsumerStatefulWidget {
  final Prayer? existingPrayer;
  const AddPrayerSheet({super.key, this.existingPrayer});

  static Future<Prayer?> show(BuildContext context, {Prayer? prayer}) {
    return showModalBottomSheet<Prayer>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddPrayerSheet(existingPrayer: prayer),
    );
  }

  @override
  ConsumerState<AddPrayerSheet> createState() => _AddPrayerSheetState();
}

class _AddPrayerSheetState extends ConsumerState<AddPrayerSheet> {
  int _step = 0; // 0, 1, 2
  final _titleCtrl = TextEditingController();
  final _personCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _customDaysCtrl = TextEditingController(text: '7');
  final _customCategoryCtrl = TextEditingController();
  final _groupNameCtrl = TextEditingController();
  final _chainTitleCtrl = TextEditingController();
  bool _creatingGroup = false;
  late final bool _isEditing;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.existingPrayer != null;
    if (_isEditing) {
      final p = widget.existingPrayer!;
      _titleCtrl.text = p.title;
      _personCtrl.text = p.personName;
      _noteCtrl.text = p.note;
      _locationCtrl.text = p.location;
      _customCategoryCtrl.text = p.customCategory ?? '';
      _chainTitleCtrl.text = p.chainTitle ?? '';
      if (p.customDays != null) _customDaysCtrl.text = p.customDays.toString();
      ref.read(addPrayerProvider.notifier).updateState((s) => s.copyWith(
        title: p.title,
        personName: p.personName,
        note: p.note,
        location: p.location,
        tag: p.tag,
        category: p.category,
        customCategory: p.customCategory ?? '',
        groupId: p.groupId,
        chainId: p.chainId,
        chainTitle: p.chainTitle ?? '',
        duration: p.duration,
        customDays: p.customDays ?? s.customDays,
        visibility: p.visibility,
      ));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose(); _personCtrl.dispose();
    _noteCtrl.dispose(); _locationCtrl.dispose(); _customDaysCtrl.dispose();
    _customCategoryCtrl.dispose(); _groupNameCtrl.dispose(); _chainTitleCtrl.dispose();
    super.dispose();
  }

  void _next() { if (_step < 2) setState(() => _step++); }
  void _back() { if (_step > 0) setState(() => _step--); }

  Future<void> _createGroup() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final name = _groupNameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _creatingGroup = true);
    try {
      final group = await ref.read(groupServiceProvider).createGroup(
        ownerId: user.uid,
        name: name,
      );
      ref.read(addPrayerProvider.notifier).updateState((s) => s.copyWith(
        groupId: group.id,
        groupName: group.name,
      ));
      _groupNameCtrl.clear();
      _toast('Group created: ${group.name}');
    } finally {
      if (mounted) setState(() => _creatingGroup = false);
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

  Future<void> _save() async {
    final notifier = ref.read(addPrayerProvider.notifier);
    notifier.updateState((s) => s.copyWith(
      title: _titleCtrl.text,
      personName: _personCtrl.text,
      note: _noteCtrl.text,
      location: _locationCtrl.text,
      customCategory: _customCategoryCtrl.text.trim(),
      groupName: _groupNameCtrl.text.trim(),
      chainTitle: _chainTitleCtrl.text.trim(),
      customDays: int.tryParse(_customDaysCtrl.text) ?? 7,
    ));
    final prayer = _isEditing
        ? await notifier.updatePrayer(widget.existingPrayer!.id)
        : await notifier.save();
    if (mounted) Navigator.pop(context, prayer);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addPrayerProvider);
    final notifier = ref.read(addPrayerProvider.notifier);

    return Container(
      margin: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 36, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Row(
              children: [
                Text(_isEditing ? 'Edit Prayer' : 'New Prayer', style: AppText.cormorant(size: 22, weight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textDim),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // Progress
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Row(
              children: List.generate(3, (i) => Expanded(
                child: Container(
                  height: 3, margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i <= _step ? AppColors.gold : AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              )),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: switch (_step) {
                    0 => _Step1(titleCtrl: _titleCtrl, personCtrl: _personCtrl, noteCtrl: _noteCtrl, locationCtrl: _locationCtrl),
                    1 => _Step2(
                      state: state,
                      notifier: notifier,
                      customDaysCtrl: _customDaysCtrl,
                      customCategoryCtrl: _customCategoryCtrl,
                      groupNameCtrl: _groupNameCtrl,
                      chainTitleCtrl: _chainTitleCtrl,
                      groupsAsync: ref.watch(myGroupsProvider),
                      onCreateGroup: _createGroup,
                      creatingGroup: _creatingGroup,
                    ),
                    _ => _Step3(state: state, notifier: notifier, titleCtrl: _titleCtrl, personCtrl: _personCtrl),
                  },
                ),
              ),
            ),
          ),
          // Footer
          Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
            child: Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _back,
                      child: const Text('← Back'),
                    ),
                  ),
                if (_step > 0) const Gap(10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: state.isLoading ? null : (_step < 2 ? _next : _save),
                    child: state.isLoading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bg))
                        : Text(_step < 2 ? 'Continue →' : '🙏  Save Prayer'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Step 1: What & Who ───────────────────────────────────────────────────────
class _Step1 extends StatelessWidget {
  final TextEditingController titleCtrl, personCtrl, noteCtrl, locationCtrl;
  const _Step1({required this.titleCtrl, required this.personCtrl, required this.noteCtrl, required this.locationCtrl});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel('Step 1 — What are you praying about?'),
      AppInput(label: 'Prayer Title', hint: 'e.g. Healing for my brother', controller: titleCtrl),
      AppInput(label: 'Praying For', hint: 'Name or "Myself"', controller: personCtrl),
      AppInput(label: 'Prayer Note (optional)', hint: 'Scripture, details, or heart cry...', controller: noteCtrl, maxLines: 3),
      AppInput(label: 'Location (optional)', hint: 'City, Country', controller: locationCtrl),
    ],
  );
}

// ─── Step 2: Category & Duration ─────────────────────────────────────────────
class _Step2 extends StatelessWidget {
  final AddPrayerState state;
  final AddPrayerNotifier notifier;
  final TextEditingController customDaysCtrl;
  final TextEditingController customCategoryCtrl;
  final TextEditingController groupNameCtrl;
  final TextEditingController chainTitleCtrl;
  final AsyncValue<List<Group>> groupsAsync;
  final Future<void> Function() onCreateGroup;
  final bool creatingGroup;
  const _Step2({
    required this.state,
    required this.notifier,
    required this.customDaysCtrl,
    required this.customCategoryCtrl,
    required this.groupNameCtrl,
    required this.chainTitleCtrl,
    required this.groupsAsync,
    required this.onCreateGroup,
    required this.creatingGroup,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel('Step 2 — Categorise & Duration'),
      ChipSelector<PrayerTag>(
        label: 'Tag',
        options: PrayerTag.values,
        selected: state.tag,
        onSelect: (v) => notifier.updateState((s) => s.copyWith(tag: v)),
        labelFor: (t) => t.name,
      ),
      ChipSelector<PrayerCategory>(
        label: 'Category',
        options: PrayerCategory.values,
        selected: state.category,
        onSelect: (v) => notifier.updateState((s) => s.copyWith(category: v)),
        labelFor: (c) => c.name,
        prefixFor: (c) => '${c.name.categoryEmoji} ',
      ),
      if (state.category == PrayerCategory.custom)
        AppInput(
          label: 'Custom Category',
          hint: 'e.g. Family, Mental Health',
          controller: customCategoryCtrl,
          onChanged: (value) => notifier.updateState((s) => s.copyWith(customCategory: value)),
        ),
      SectionLabel('Group (optional)'),
      groupsAsync.when(
        data: (groups) {
          if (groups.isEmpty) {
            return Text('Create a group below if you want this prayer shared with a circle.', style: AppText.caption);
          }
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: groups.map((group) {
              final selected = group.id == state.groupId;
              return GestureDetector(
                onTap: () => notifier.updateState((s) => s.copyWith(groupId: group.id, groupName: group.name)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.goldGlow : AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: selected ? AppColors.gold : AppColors.border),
                  ),
                  child: Text(group.name, style: AppText.dm(size: 13, color: selected ? AppColors.goldLight : AppColors.textDim)),
                ),
              );
            }).toList(),
          );
        },
        loading: () => const SizedBox(height: 24, child: Center(child: CircularProgressIndicator())),
        error: (_, __) => const SizedBox.shrink(),
      ),
      if (state.groupId != null)
        GestureDetector(
          onTap: () => notifier.updateState((s) => s.copyWith(groupId: null, groupName: '')),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.error.withOpacity(0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.close, size: 16, color: AppColors.error),
                const SizedBox(width: 8),
                Text('Remove group', style: AppText.dm(size: 13, color: AppColors.error)),
              ],
            ),
          ),
        ),
      AppInput(
        label: state.groupId == null ? 'New Group Name' : 'New Group Name (create another)',
        hint: 'e.g. Prayer Circle',
        controller: groupNameCtrl,
        onChanged: (value) => notifier.updateState((s) => s.copyWith(groupName: value)),
      ),
      AppInput(
        label: 'Chain Title (optional)',
        hint: 'e.g. Healing Journey',
        controller: chainTitleCtrl,
        onChanged: (value) => notifier.updateState((s) => s.copyWith(chainTitle: value)),
      ),
      Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: groupNameCtrl.text.trim().isEmpty ? null : () => onCreateGroup(),
              child: creatingGroup
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bg))
                  : const Text('Create Group'),
            ),
          ),
        ],
      ),
      ChipSelector<PrayerDuration>(
        label: 'Duration',
        options: PrayerDuration.values,
        selected: state.duration,
        onSelect: (v) => notifier.updateState((s) => s.copyWith(duration: v)),
        labelFor: (d) => switch (d) {
          PrayerDuration.oneTime => 'One-time',
          PrayerDuration.custom  => 'Custom days',
          PrayerDuration.push    => 'PUSH 🔥',
        },
      ),
      if (state.duration == PrayerDuration.custom)
        AppInput(
          label: 'Number of Days',
          hint: '7',
          controller: customDaysCtrl,
          keyboardType: TextInputType.number,
        ),
      if (state.duration == PrayerDuration.push)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.ongoing.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.ongoing.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🔥 PUSH — Pray Until Something Happens', style: AppText.dm(size: 13, color: AppColors.orangeLight, weight: FontWeight.w600)),
              const Gap(4),
              Text('This prayer stays active until you mark it answered.', style: AppText.dm(size: 12, color: AppColors.textDim)),
            ],
          ),
        ),
    ],
  );
}

// ─── Step 3: Privacy & Review ─────────────────────────────────────────────────
class _Step3 extends StatelessWidget {
  final AddPrayerState state;
  final AddPrayerNotifier notifier;
  final TextEditingController titleCtrl, personCtrl;
  const _Step3({required this.state, required this.notifier, required this.titleCtrl, required this.personCtrl});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel('Step 3 — Privacy & Review'),
      // Visibility toggle
      Row(
        children: Visibility.values.map((v) {
          final isSelected = state.visibility == v;
          return Expanded(
            child: GestureDetector(
              onTap: () => notifier.updateState((s) => s.copyWith(visibility: v)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: EdgeInsets.only(right: v == Visibility.private ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.goldGlow : AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isSelected ? AppColors.gold : AppColors.border),
                ),
                child: Column(
                  children: [
                    Text(v == Visibility.private ? '🔒' : '🌐', style: const TextStyle(fontSize: 22)),
                    const Gap(4),
                    Text(v.name[0].toUpperCase() + v.name.substring(1),
                        style: AppText.dm(size: 13, weight: FontWeight.w600, color: isSelected ? AppColors.goldLight : AppColors.textDim)),
                    Text(
                      v == Visibility.private ? 'Only you see this' : 'Prayer board visible',
                      style: AppText.dm(size: 10, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
      const Gap(20),
      // Summary card
      SectionLabel('Summary'),
      GoldCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titleCtrl.text.isEmpty ? 'Your prayer' : titleCtrl.text,
                style: AppText.cormorant(size: 18, weight: FontWeight.w600)),
            const Gap(4),
            Text(
              '${state.category == PrayerCategory.custom ? '• ${state.customCategory.isEmpty ? 'Custom' : state.customCategory}' : '${state.category.name.categoryEmoji} ${state.category.name}'} · #${state.tag.name}',
              style: AppText.caption,
            ),
            if (state.groupId != null && state.groupName.isNotEmpty) ...[
              const Gap(4),
              Text('Shared with ${state.groupName}', style: AppText.caption.copyWith(color: AppColors.textDim)),
            ],
            if (state.chainTitle.isNotEmpty) ...[
              const Gap(4),
              Text('Part of chain: ${state.chainTitle}', style: AppText.caption.copyWith(color: AppColors.textDim)),
            ],
            const Gap(4),
            Text(
              state.duration == PrayerDuration.push ? '🔥 PUSH'
                  : state.duration == PrayerDuration.custom ? '${state.customDays}d' : 'One-time',
              style: AppText.caption.copyWith(color: AppColors.goldLight),
            ),
          ],
        ),
      ),
    ],
  );
}
