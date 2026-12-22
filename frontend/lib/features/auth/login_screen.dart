import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/auth_state.dart';
import '../../core/api/dio_client.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/widgets/decorations.dart';
import 'widgets/auth_split.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  bool _keepLoggedIn = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(_email.text, _password.text);
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      setState(() => _error = parseDioError(e).message);
    } catch (_) {
      setState(() => _error = 'Couldn\'t log in. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) return _mobile();
    final height = math.max(760.0, MediaQuery.sizeOf(context).height);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: _LoginArtPanel()),
          Expanded(child: _LoginFormPanel(form: _form())),
        ],
      ),
    );
  }

  Widget _mobile() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 270,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B3B2C), Color(0xFF08120E)],
              ),
            ),
            child: Stack(
              children: [
                const Positioned(
                  left: 20,
                  top: 18,
                  child: _LoginBrand(),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  top: 66,
                  height: 110,
                  child: SoundWave(
                    width: MediaQuery.sizeOf(context).width - 40,
                    height: 110,
                    bars: 48,
                    color: MusikaColors.accent.withValues(alpha: 0.85),
                  ),
                ),
                const Positioned(
                  left: 20,
                  right: 20,
                  bottom: 18,
                  child: Text(
                    'Log in to find your mix.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                      height: 1.06,
                      color: MusikaColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _form(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Log in',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.1,
              color: MusikaColors.text,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Musicians, venues, recruiters and admins all sign in here.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.55,
              color: MusikaColors.muted,
            ),
          ),
          const SizedBox(height: 28),
          AuthField(
            label: 'Email',
            child: TextFormField(
              key: const Key('loginEmail'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: MusikaColors.text,
              ),
              decoration: _inputDecoration('you@example.com'),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Enter your email';
                if (!value.contains('@') || value.contains(' ')) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 18),
          AuthField(
            label: 'Password',
            child: TextFormField(
              key: const Key('loginPassword'),
              controller: _password,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: MusikaColors.text,
              ),
              decoration: _inputDecoration('Your password').copyWith(
                suffixIcon: TextButton(
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  style: TextButton.styleFrom(
                    foregroundColor: MusikaColors.text,
                    textStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: Text(_showPassword ? 'Hide' : 'Show'),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Enter your password' : null,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _keepLoggedIn,
                  onChanged: (value) =>
                      setState(() => _keepLoggedIn = value ?? false),
                  activeColor: MusikaColors.accent,
                  checkColor: MusikaColors.accentInk,
                  side: const BorderSide(color: MusikaColors.muted2),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 7),
              const Text(
                'Keep me logged in',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: MusikaColors.muted,
                ),
              ),
              const Spacer(),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => context.go('/forgot-password'),
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: MusikaColors.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            AuthError(message: _error!),
          ],
          const SizedBox(height: 18),
          AuthSubmit(
            buttonKey: const Key('loginSubmit'),
            label: 'Log in',
            busy: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 14),
          const Text(
            'Your login is encrypted. We never see your password.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: MusikaColors.muted2,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        color: MusikaColors.muted2,
      ),
      filled: true,
      fillColor: const Color(0xFF0E1311),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: border(MusikaColors.border),
      enabledBorder: border(MusikaColors.border),
      focusedBorder: border(MusikaColors.accent.withValues(alpha: 0.55)),
      errorBorder: border(MusikaColors.red),
      focusedErrorBorder: border(MusikaColors.red),
    );
  }
}

class _LoginArtPanel extends StatelessWidget {
  const _LoginArtPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(40, 30, 40, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B3B2C), Color(0xFF08130F), Color(0xFF090D0B)],
          stops: [0, 0.62, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _LoginBrand(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => Center(
                child: SoundWave(
                  width: c.maxWidth,
                  height: math.min(c.maxHeight, 380),
                  bars: 62,
                  color: MusikaColors.accent.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
          const Text(
            'Log in to find your\nmix.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 52,
              fontWeight: FontWeight.w700,
              letterSpacing: -2.2,
              height: 1.02,
              color: MusikaColors.text,
            ),
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: const Text(
              'Real opportunities. Clear budgets. No playing for "exposure".',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                height: 1.55,
                color: Color(0xFFA8B5AF),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const _GigProofCard(),
        ],
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MusikaColors.accent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'M',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: MusikaColors.accentInk,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'musika',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 21,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: MusikaColors.text,
          ),
        ),
      ],
    );
  }
}

class _GigProofCard extends StatelessWidget {
  const _GigProofCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 390,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xCC0D1A15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1C2B24)),
      ),
      child: Row(
        children: [
          const Text(
            '₱3,500',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: MusikaColors.accent,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Acoustic duo, Friday 8 PM',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Sunset Bar, Cebu',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF9BA8A0),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: MusikaColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              const Text(
                'Open',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: MusikaColors.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoginFormPanel extends StatelessWidget {
  final Widget form;

  const _LoginFormPanel({required this.form});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF080A09),
      child: Stack(
        children: [
          Positioned(
            top: 28,
            right: 36,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'New to Musika?',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: MusikaColors.muted,
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => context.go('/signup'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MusikaColors.text,
                    side: const BorderSide(color: Color(0xFF2A3530)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Join Musika'),
                ),
              ],
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: form,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
