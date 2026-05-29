import 'package:flutter/material.dart' hide Visibility;
import '../models/prayer_model.dart';
import '../theme/app_theme.dart';

// ─── Status Pill ──────────────────────────────────────────────────────────────
class StatusPill extends StatelessWidget {
  final PrayerStatus status;
  const StatusPill(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final label = status.name;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: label.statusBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppText.dm(
          size: 10, weight: FontWeight.w700,
          color: label.statusColor, letterSpacing: 0.07,
        ),
      ),
    );
  }
}

// ─── User Avatar ──────────────────────────────────────────────────────────────
class UserAvatar extends StatelessWidget {
  final String name;
  final double size;
  const UserAvatar({super.key, required this.name, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final colors = [
      AppColors.open, AppColors.gold, AppColors.answered,
      AppColors.error, const Color(0xFF7950F2),
    ];
    final color = name.isEmpty ? colors[0] : colors[name.codeUnitAt(0) % colors.length];
    final initials = name.trim().split(' ')
        .where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

    return Container(
      width: size, height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(initials, style: AppText.dm(size: size * 0.35, weight: FontWeight.w700, color: Colors.white)),
    );
  }
}

// ─── Prayer Card ──────────────────────────────────────────────────────────────
class PrayerCard extends StatelessWidget {
  final Prayer prayer;
  final VoidCallback onTap;
  final bool showPublicActions;
  final VoidCallback? onLike;
  final VoidCallback? onPray;

  const PrayerCard({
    super.key, required this.prayer, required this.onTap,
    this.showPublicActions = false, this.onLike, this.onPray,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gold top accent
            Container(
              height: 2,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                gradient: LinearGradient(
                  colors: [
                    AppColors.gold.withOpacity(prayer.status == PrayerStatus.answered ? 1.0 : 0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(name: prayer.personName, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(prayer.title, style: AppText.headingCard, maxLines: 2, overflow: TextOverflow.ellipsis),
                                ),
                                const SizedBox(width: 8),
                                StatusPill(prayer.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${prayer.personName} · ${prayer.category.name.categoryEmoji} ${prayer.category.name}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (prayer.note.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      '"${prayer.note}"',
                      style: AppText.bodySmall.copyWith(fontStyle: FontStyle.italic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8, runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('${prayer.daysActive}d · ${prayer.durationLabel}', style: AppText.caption.copyWith(color: AppColors.textMuted)),
                      _dot(),
                      Text('#${prayer.tag.name}', style: AppText.caption.copyWith(color: prayer.tag.name.tagColor)),
                      if (prayer.visibility == Visibility.public) ...[
                        _dot(),
                        Text('🌐 public', style: AppText.caption.copyWith(color: AppColors.textMuted)),
                      ],
                      if (prayer.prayerLog.isNotEmpty) ...[
                        _dot(),
                        Text('✓ ${prayer.prayerLog.length}× prayed',
                            style: AppText.caption.copyWith(color: AppColors.greenLight)),
                      ],
                    ],
                  ),
                  if (showPublicActions) _buildPublicActions(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot() => Container(
    width: 3, height: 3,
    decoration: const BoxDecoration(color: AppColors.textMuted, shape: BoxShape.circle),
  );

  Widget _buildPublicActions() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: '❤️', label: 'Lifting up (${prayer.likedBy.length})',
            color: AppColors.goldLight, bgColor: AppColors.goldGlow,
            onTap: onLike ?? () {},
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ActionButton(
            icon: '🙏', label: 'Praying (${prayer.prayedBy.length})',
            color: AppColors.greenLight, bgColor: AppColors.answeredBg,
            onTap: onPray ?? () {},
          ),
        ),
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  final String icon, label;
  final Color color, bgColor;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.color, required this.bgColor, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      alignment: Alignment.center,
      child: Text('$icon $label', style: AppText.dm(size: 12, weight: FontWeight.w500, color: color)),
    ),
  );
}

// ─── App Input ────────────────────────────────────────────────────────────────
class AppInput extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final TextInputType? keyboardType;
  final Widget? suffix;

  const AppInput({
    super.key, required this.label, this.hint, this.controller,
    this.onChanged, this.maxLines = 1, this.keyboardType, this.suffix,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: AppText.overline),
      const SizedBox(height: 6),
      TextField(
        controller: controller,
        onChanged: onChanged,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: AppText.dm(size: 14),
        decoration: InputDecoration(hintText: hint, suffixIcon: suffix),
      ),
      const SizedBox(height: 16),
    ],
  );
}

// ─── Chip Selector ─────────────────────────────────────────────────────────────
class ChipSelector<T> extends StatelessWidget {
  final String label;
  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelect;
  final String Function(T) labelFor;
  final String? Function(T)? prefixFor;

  const ChipSelector({
    super.key, required this.label, required this.options,
    required this.selected, required this.onSelect, required this.labelFor,
    this.prefixFor,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: AppText.overline),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8, runSpacing: 8,
        children: options.map((opt) {
          final isSelected = opt == selected;
          final prefix = prefixFor?.call(opt);
          return GestureDetector(
            onTap: () => onSelect(opt),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.goldGlow : AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? AppColors.gold : AppColors.border),
              ),
              child: Text(
                '${prefix ?? ''}${labelFor(opt)}',
                style: AppText.dm(
                  size: 13,
                  weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColors.goldLight : AppColors.textDim,
                ),
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 16),
    ],
  );
}

// ─── Section Label ─────────────────────────────────────────────────────────────
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text.toUpperCase(),
      style: AppText.dm(
        size: 11, weight: FontWeight.w600,
        color: AppColors.textMuted, letterSpacing: 0.1,
      ),
    ),
  );
}

// ─── Gold Accent Card ─────────────────────────────────────────────────────────
class GoldCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? borderColor;

  const GoldCard({super.key, required this.child, this.padding, this.borderColor});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: borderColor ?? AppColors.border),
    ),
    child: child,
  );
}

// ─── Empty State ──────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final String emoji, title, subtitle;
  const EmptyState({super.key, required this.emoji, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(title, style: AppText.cormorant(size: 22, color: AppColors.textDim)),
          const SizedBox(height: 6),
          Text(subtitle, style: AppText.dm(size: 13, color: AppColors.textMuted)),
        ],
      ),
    ),
  );
}

// ─── Loading Shimmer ──────────────────────────────────────────────────────────
class PrayerCardShimmer extends StatelessWidget {
  const PrayerCardShimmer({super.key});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    height: 120,
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
  );
}
