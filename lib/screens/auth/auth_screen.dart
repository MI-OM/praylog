import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../providers/providers.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _showEmailForm = false;
  bool _emailSent = false;
  bool _loading = false;
  final _emailCtrl = TextEditingController();

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _signInGoogle() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
      final token = await NotificationService.getFcmToken();
      if (token != null) await ref.read(authServiceProvider).updateFcmToken(token);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInApple() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInWithApple();
      final token = await NotificationService.getFcmToken();
      if (token != null) await ref.read(authServiceProvider).updateFcmToken(token);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendMagicLink() async {
    if (_emailCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).sendMagicLink(_emailCtrl.text.trim());
      setState(() => _emailSent = true);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg, style: AppText.dm(size: 13))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.6),
            radius: 1.2,
            colors: [AppColors.gold.withOpacity(0.08), Colors.transparent],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLogo(),
                  const Gap(40),
                  if (_showEmailForm && _emailSent)
                    _buildEmailSent()
                  else if (_showEmailForm)
                    _buildEmailForm()
                  else
                    _buildSocialButtons(),
                  const Gap(32),
                  Text(
                    'By continuing you agree to our Terms & Privacy Policy',
                    style: AppText.dm(size: 11, color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() => Column(
    children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(
          color: AppColors.goldGlow,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.gold.withOpacity(0.5)),
        ),
        alignment: Alignment.center,
        child: const Text('🙏', style: TextStyle(fontSize: 38)),
      ),
      const Gap(16),
      RichText(
        text: TextSpan(children: [
          TextSpan(text: 'Pray', style: AppText.cormorant(size: 42, weight: FontWeight.w300)),
          TextSpan(text: 'log', style: AppText.cormorant(size: 42, weight: FontWeight.w700, color: AppColors.gold)),
        ]),
      ),
      const Gap(8),
      Text('Track prayers. Celebrate answers.',
          style: AppText.dm(size: 14, color: AppColors.textDim, letterSpacing: 0.06)),
    ],
  );

  Widget _buildSocialButtons() => Column(
    children: [
      _SocialButton(
        icon: const _GoogleIcon(),
        label: 'Continue with Google',
        onTap: _signInGoogle,
        bgColor: Colors.white,
        textColor: const Color(0xFF1a1a1a),
        loading: _loading,
      ),
      const Gap(12),
      _SocialButton(
        icon: const Icon(Icons.apple, color: Colors.white, size: 22),
        label: 'Continue with Apple',
        onTap: _signInApple,
        bgColor: const Color(0xFF1a1a1a),
        textColor: Colors.white,
        borderColor: const Color(0xFF333333),
        loading: _loading,
      ),
      const Gap(12),
      _SocialButton(
        icon: const Icon(Icons.email_outlined, color: AppColors.textDim, size: 20),
        label: 'Email magic link',
        onTap: () => setState(() => _showEmailForm = true),
        bgColor: Colors.transparent,
        textColor: AppColors.textDim,
        borderColor: AppColors.border,
        loading: false,
      ),
    ],
  );

  Widget _buildEmailForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('ENTER YOUR EMAIL', style: AppText.overline),
      const Gap(8),
      TextField(
        controller: _emailCtrl,
        keyboardType: TextInputType.emailAddress,
        autofocus: true,
        style: AppText.dm(size: 15),
        decoration: const InputDecoration(hintText: 'you@example.com'),
      ),
      const Gap(12),
      ElevatedButton(
        onPressed: _loading ? null : _sendMagicLink,
        child: _loading
            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.bg))
            : const Text('Send Magic Link ✨'),
      ),
      const Gap(10),
      TextButton(
        onPressed: () => setState(() => _showEmailForm = false),
        child: Text('← Back', style: AppText.dm(size: 13, color: AppColors.textDim)),
      ),
    ],
  );

  Widget _buildEmailSent() => Column(
    children: [
      const Text('📬', style: TextStyle(fontSize: 48)),
      const Gap(16),
      Text('Check your inbox', style: AppText.cormorant(size: 24, weight: FontWeight.w600)),
      const Gap(8),
      Text(
        'We sent a magic link to ${_emailCtrl.text}.\nTap it to sign in.',
        style: AppText.dm(size: 14, color: AppColors.textDim),
        textAlign: TextAlign.center,
      ),
      const Gap(24),
      OutlinedButton(
        onPressed: () => setState(() { _emailSent = false; _showEmailForm = false; }),
        child: const Text('Back to sign in'),
      ),
    ],
  );
}

class _SocialButton extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final Color bgColor, textColor;
  final Color? borderColor;
  final bool loading;
  const _SocialButton({required this.icon, required this.label, required this.onTap, required this.bgColor, required this.textColor, this.borderColor, required this.loading});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: loading ? null : onTap,
    child: AnimatedOpacity(
      opacity: loading ? 0.7 : 1,
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: borderColor != null ? Border.all(color: borderColor!) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 10),
            Text(label, style: AppText.dm(size: 15, weight: FontWeight.w600, color: textColor)),
          ],
        ),
      ),
    ),
  );
}

class _GoogleIcon extends StatelessWidget {
  const _GoogleIcon();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20, height: 20,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.transparent),
      child: Text('G', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF4285F4))),
    ),
  );
}
