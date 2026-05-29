import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/router.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  bool _enableNotifications = true;
  bool _loading = false;

  int get _currentPage => _pageController.hasClients ? _pageController.page?.round() ?? 0 : 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'Choose daily reminder time',
    );
    if (result != null) {
      setState(() => _reminderTime = result);
    }
  }

  Future<void> _completeOnboarding() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).completeOnboarding(
        uid: user.uid,
        reminderHour: _reminderTime.hour,
        reminderMinute: _reminderTime.minute,
        notificationsEnabled: _enableNotifications,
      );
      if (_enableNotifications) {
        await NotificationService.scheduleDailyReminder(
          title: 'Praylog reminder',
          body: 'Take a moment to pray for your prayer list today.',
          hour: _reminderTime.hour,
          minute: _reminderTime.minute,
        );
      } else {
        await NotificationService.cancelDailyReminder();
      }
      if (!mounted) return;
      context.go(Routes.home);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to complete onboarding: $e', style: AppText.dm(size: 13))),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _nextPage() {
    final nextPage = (_currentPage + 1).clamp(0, 2);
    _pageController.animateToPage(
      nextPage,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _previousPage() {
    final previousPage = (_currentPage - 1).clamp(0, 2);
    _pageController.animateToPage(
      previousPage,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _currentPage;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              Row(
                children: [
                  Text('Welcome', style: AppText.cormorant(size: 32, weight: FontWeight.w600)),
                  const Spacer(),
                  Text('${page + 1}/3', style: AppText.dm(size: 13, color: AppColors.textDim)),
                ],
              ),
              const Gap(24),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildWelcomeStep(),
                    _buildReminderStep(),
                    _buildFinishStep(),
                  ],
                ),
              ),
              const Gap(16),
              Row(
                children: [
                  if (page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _previousPage,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textDim,
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                  if (page > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _loading ? null : (page == 2 ? _completeOnboarding : _nextPage),
                      child: _loading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: AppColors.bg, strokeWidth: 2))
                          : Text(page == 2 ? 'Start praying' : 'Next'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Welcome to Praylog', style: AppText.displayMedium),
      const Gap(16),
      Text(
        'Track your prayers, celebrate answered prayers, and stay consistent with daily reminders.',
        style: AppText.bodyLarge.copyWith(color: AppColors.textDim),
      ),
      const Gap(24),
      _featureTile('Prayer tracking', 'Add requests, log progress, and view your journey.'),
      const Gap(16),
      _featureTile('Answered testimonies', 'Capture answers and share them with your faith circle.'),
      const Gap(16),
      _featureTile('Daily reminder', 'Set a prayer reminder time to keep your practice alive.'),
    ],
  );

  Widget _buildReminderStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Daily reminder', style: AppText.displayMedium),
      const Gap(16),
      Text(
        'Pick a time when you want to receive a gentle reminder to pray for your list.',
        style: AppText.bodyLarge.copyWith(color: AppColors.textDim),
      ),
      const Gap(24),
      GestureDetector(
        onTap: _pickReminderTime,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reminder time', style: AppText.overline),
                  const Gap(8),
                  Text(_reminderTime.format(context), style: AppText.cormorant(size: 28, weight: FontWeight.w600)),
                ],
              ),
              const Icon(Icons.access_time, color: AppColors.gold),
            ],
          ),
        ),
      ),
      const Gap(24),
      Row(
        children: [
          Checkbox(
            value: _enableNotifications,
            onChanged: (value) => setState(() => _enableNotifications = value ?? true),
            activeColor: AppColors.gold,
          ),
          Expanded(
            child: Text(
              'Use push notifications for daily reminders and prayer updates.',
              style: AppText.bodyLarge.copyWith(color: AppColors.textDim),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _buildFinishStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('You’re all set', style: AppText.displayMedium),
      const Gap(16),
      Text(
        'Set your daily reminder and begin praying with purpose. You can change this later in settings.',
        style: AppText.bodyLarge.copyWith(color: AppColors.textDim),
      ),
      const Gap(24),
      _infoCard('Reminder time', _reminderTime.format(context)),
      const Gap(12),
      _infoCard('Notifications', _enableNotifications ? 'Enabled' : 'Disabled'),
    ],
  );

  Widget _featureTile(String title, String subtitle) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.cormorant(size: 18, weight: FontWeight.w600)),
        const Gap(6),
        Text(subtitle, style: AppText.bodyLarge.copyWith(color: AppColors.textDim)),
      ],
    ),
  );

  Widget _infoCard(String label, String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.overline),
        const Gap(8),
        Text(value, style: AppText.cormorant(size: 20, weight: FontWeight.w600)),
      ],
    ),
  );
}
