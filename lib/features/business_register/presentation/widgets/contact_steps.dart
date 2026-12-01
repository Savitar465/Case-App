import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../bloc/business_register_cubit.dart';
import 'business_form_widgets.dart';
import 'register_widgets.dart';

// ── Contact: WhatsApp number ───────────────────────────────────────────────
/// Asks for the WhatsApp number and sends the 6-digit code ("Enviar código").
class WhatsappContactStep extends StatelessWidget {
  const WhatsappContactStep({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessRegisterCubit>();
    final palette = context.palette;
    return BlocBuilder<BusinessRegisterCubit, BusinessRegisterState>(
      builder: (context, state) {
        final isValid = cubit.isWhatsappValid;
        final isVerified = state.isWhatsappVerified;
        final isSending = state.otpStatus == WhatsappOtpStatus.sending;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  const StepTitle('¿Cómo te pueden contactar\nlos clientes?'),
                  const SizedBox(height: 12),
                  const StepSubtitle(
                    'Ingresa tu número de WhatsApp para que puedan '
                    'encontrarte.',
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.purpleSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: AppColors.whatsapp,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const FaIcon(
                                FontAwesomeIcons.whatsapp,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'WhatsApp',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Número de teléfono',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _PhoneInput(
                          controller: controller,
                          countryCode: state.draft.whatsappCountryCode,
                          isValid: isValid,
                          isVerified: isVerified,
                          enabled: !isSending,
                          onChanged: cubit.setWhatsapp,
                          onSubmitted: (_) => cubit.sendWhatsappCode(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _InfoBanner(
                    icon: isVerified
                        ? Icons.verified_rounded
                        : Icons.lock_rounded,
                    text: isVerified
                        ? 'Número verificado. Si lo cambias tendrás que '
                              'verificarlo otra vez.'
                        : 'Tu número será verificado con un código de '
                              '6 dígitos.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _GradientButton(
              label: isVerified ? 'Siguiente' : 'Enviar código',
              isLoading: isSending,
              onPressed: isValid ? cubit.sendWhatsappCode : null,
            ),
            const SizedBox(height: 4),
            _BackLink(onPressed: isSending ? null : cubit.back),
          ],
        );
      },
    );
  }
}

class _PhoneInput extends StatelessWidget {
  const _PhoneInput({
    required this.controller,
    required this.countryCode,
    required this.isValid,
    required this.isVerified,
    required this.enabled,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String countryCode;
  final bool isValid;
  final bool isVerified;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Text(
            countryCode,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.send,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                LengthLimitingTextInputFormatter(16),
              ],
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: '70000000',
                hintStyle: TextStyle(color: palette.textMuted),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: onChanged,
              onSubmitted: onSubmitted,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: isValid
                ? Icon(
                    isVerified
                        ? Icons.verified_rounded
                        : Icons.check_circle_rounded,
                    key: ValueKey(isVerified),
                    color: AppColors.whatsapp,
                    size: 26,
                  )
                : const SizedBox(width: 26),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.palette.purpleSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purple.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.purple.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.purple, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.purple,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Verify: 6-digit code ───────────────────────────────────────────────────
/// Enter the code sent over WhatsApp, with a 60-second resend countdown.
class WhatsappVerifyStep extends StatefulWidget {
  const WhatsappVerifyStep({super.key});

  @override
  State<WhatsappVerifyStep> createState() => _WhatsappVerifyStepState();
}

class _WhatsappVerifyStepState extends State<WhatsappVerifyStep> {
  final _code = TextEditingController();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Re-render every second so the resend countdown stays current.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (_code.text.length != 6) return;
    FocusScope.of(context).unfocus();
    context.read<BusinessRegisterCubit>().verifyWhatsappCode(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessRegisterCubit>();
    final palette = context.palette;
    return BlocConsumer<BusinessRegisterCubit, BusinessRegisterState>(
      listenWhen: (previous, current) =>
          current.otpError != null && previous.otpError != current.otpError,
      // A rejected code is cleared so the next attempt starts fresh.
      listener: (context, state) => _code.clear(),
      builder: (context, state) {
        final isVerifying = state.otpStatus == WhatsappOtpStatus.verifying;
        final isSending = state.otpStatus == WhatsappOtpStatus.sending;
        final cooldown = cubit.resendCooldown;
        final draft = state.draft;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                children: [
                  const Center(child: StepTitle('Verifica tu número')),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.35,
                        color: palette.textSecondary,
                      ),
                      children: [
                        const TextSpan(
                          text:
                              'Hemos enviado un código de verificación a tu '
                              'WhatsApp ',
                        ),
                        TextSpan(
                          text:
                              '${draft.whatsappCountryCode} '
                              '${draft.whatsapp.trim()}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  const _VerifyIllustration(),
                  const SizedBox(height: 24),
                  _OtpCodeField(
                    controller: _code,
                    enabled: !isVerifying,
                    hasError: state.otpError != null,
                    onChanged: (_) => setState(() {}),
                    onCompleted: _submit,
                  ),
                  if (state.otpError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      state.otpError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _ResendRow(
                    cooldown: cooldown,
                    isSending: isSending,
                    onResend: isVerifying ? null : cubit.resendWhatsappCode,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _GradientButton(
              label: 'Siguiente',
              isLoading: isVerifying,
              onPressed: _code.text.length == 6 ? _submit : null,
            ),
            const SizedBox(height: 4),
            _BackLink(onPressed: isVerifying ? null : cubit.back),
          ],
        );
      },
    );
  }
}

/// Phone with the WhatsApp logo and a "verified" shield.
class _VerifyIllustration extends StatelessWidget {
  const _VerifyIllustration();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: SizedBox(
        width: 220,
        height: 150,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 220,
              height: 120,
              decoration: BoxDecoration(
                color: palette.purpleSurface,
                borderRadius: BorderRadius.circular(60),
              ),
            ),
            Transform.rotate(
              angle: -0.12,
              child: Container(
                width: 82,
                height: 140,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.purple, width: 4),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.whatsapp,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const FaIcon(
                    FontAwesomeIcons.whatsapp,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 38,
              bottom: 6,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.purple,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.page, width: 4),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Six digit boxes backed by one invisible [TextField], so paste and SMS /
/// WhatsApp code autofill work out of the box.
class _OtpCodeField extends StatefulWidget {
  const _OtpCodeField({
    required this.controller,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onCompleted;

  static const length = 6;

  @override
  State<_OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<_OtpCodeField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = widget.controller.text;
    final errorColor = Theme.of(context).colorScheme.error;
    return GestureDetector(
      onTap: () => _focusNode.requestFocus(),
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < _OtpCodeField.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 0.82,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          width: 1.6,
                          color: widget.hasError
                              ? errorColor
                              : _focusNode.hasFocus &&
                                    (i == text.length ||
                                        (i == _OtpCodeField.length - 1 &&
                                            text.length ==
                                                _OtpCodeField.length))
                              ? AppColors.purple
                              : palette.border,
                        ),
                      ),
                      child: Text(
                        i < text.length ? text[i] : '–',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: i < text.length
                              ? palette.textPrimary
                              : palette.faint,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_OtpCodeField.length),
                ],
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                ),
                onChanged: (value) {
                  widget.onChanged(value);
                  if (value.length == _OtpCodeField.length) {
                    widget.onCompleted();
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResendRow extends StatelessWidget {
  const _ResendRow({
    required this.cooldown,
    required this.isSending,
    required this.onResend,
  });

  final Duration cooldown;
  final bool isSending;
  final VoidCallback? onResend;

  @override
  Widget build(BuildContext context) {
    final seconds =
        cooldown.inSeconds + (cooldown.inMilliseconds % 1000 > 0 ? 1 : 0);
    final canResend = seconds == 0 && !isSending;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        isSending
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.purple,
                ),
              )
            : const Icon(
                Icons.schedule_rounded,
                color: AppColors.purple,
                size: 24,
              ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: canResend ? onResend : null,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.purple,
            disabledForegroundColor: context.palette.textSecondary,
            padding: EdgeInsets.zero,
          ),
          child: Text(
            canResend
                ? 'Reenviar código'
                : isSending
                ? 'Enviando código…'
                : 'Reenviar código en $seconds segundos',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Social networks ────────────────────────────────────────────────────────
class SocialNetworksStep extends StatelessWidget {
  const SocialNetworksStep({
    super.key,
    required this.tiktok,
    required this.facebook,
    required this.instagram,
    required this.website,
  });

  final TextEditingController tiktok;
  final TextEditingController facebook;
  final TextEditingController instagram;
  final TextEditingController website;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BusinessRegisterCubit>();
    return ListView(
      children: [
        const StepTitle('Ahora, conecta tus redes\nsociales'),
        const SizedBox(height: 12),
        const StepSubtitle(
          'Así más personas podrán encontrarte y seguir tu negocio.',
        ),
        const SizedBox(height: 20),
        SocialField(
          label: 'TikTok',
          badge: const SocialBadge(
            color: Color(0xFF111111),
            icon: FontAwesomeIcons.tiktok,
          ),
          controller: tiktok,
          onChanged: cubit.setTiktok,
        ),
        SocialField(
          label: 'Facebook',
          badge: const SocialBadge(
            color: Color(0xFF1877F2),
            icon: FontAwesomeIcons.facebookF,
          ),
          controller: facebook,
          onChanged: cubit.setFacebook,
        ),
        SocialField(
          label: 'Instagram',
          badge: const SocialBadge(
            color: Color(0xFFE1306C),
            icon: FontAwesomeIcons.instagram,
          ),
          controller: instagram,
          onChanged: cubit.setInstagram,
        ),
        SocialField(
          label: 'Página web',
          badge: const SocialBadge(
            color: Color(0xFF1A73E8),
            icon: FontAwesomeIcons.globe,
          ),
          controller: website,
          keyboardType: TextInputType.url,
          onChanged: cubit.setWebsite,
        ),
      ],
    );
  }
}

// ── Shared bits ────────────────────────────────────────────────────────────
/// Full-width purple gradient pill with a trailing arrow (design CTA).
class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [Color(0xFF7B2FF7), AppColors.purple],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 56,
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: context.palette.textPrimary,
        ),
        child: const Text(
          'Atrás',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
          ),
        ),
      ),
    );
  }
}
