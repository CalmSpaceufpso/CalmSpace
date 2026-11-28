// Diálogo de confirmación de CalmSpace: pregunta, carga y resultado en la
// misma ventana.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../screens/auth/widgets/auth_widgets.dart';
import '../screens/patient/patient_card.dart';
import '../theme/calm_theme.dart';
import 'calm_icon.dart';

/// Textos de un estado del diálogo. [highlight] es la parte de [message] que se
/// resalta, por ejemplo un correo.
class CalmDialogText {
  const CalmDialogText(this.title, this.message, {this.highlight});

  final String title;
  final String message;
  final String? highlight;
}

/// Pide confirmar una acción. Devuelve `true` si se confirmó y terminó bien.
///
/// Con [onConfirm] el botón muestra la carga y no admite otro toque ni cerrar el
/// diálogo hasta terminar. Después se enseña [success] (si es nulo se cierra) o
/// [failure], que permite reintentar.
Future<bool> showCalmDialog(
  BuildContext context, {
  required Widget icon,
  required CalmDialogText ask,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  String loadingLabel = 'Un momento',
  Future<void> Function()? onConfirm,
  CalmDialogText? success,
  CalmDialogText Function(Object error)? failure,
}) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _CalmDialog(
      icon: icon,
      ask: ask,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      loadingLabel: loadingLabel,
      onConfirm: onConfirm,
      success: success,
      failure: failure,
    ),
  );
  return done ?? false;
}

enum _Step { ask, loading, success, failure }

class _CalmDialog extends StatefulWidget {
  const _CalmDialog({
    required this.icon,
    required this.ask,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.loadingLabel,
    required this.onConfirm,
    required this.success,
    required this.failure,
  });

  final Widget icon;
  final CalmDialogText ask;
  final String confirmLabel;
  final String cancelLabel;
  final String loadingLabel;
  final Future<void> Function()? onConfirm;
  final CalmDialogText? success;
  final CalmDialogText Function(Object error)? failure;

  @override
  State<_CalmDialog> createState() => _CalmDialogState();
}

class _CalmDialogState extends State<_CalmDialog> {
  _Step _step = _Step.ask;
  CalmDialogText? _error;

  Future<void> _confirm() async {
    if (_step == _Step.loading) return;
    final action = widget.onConfirm;
    if (action == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _step = _Step.loading);
    try {
      await action();
      if (!mounted) return;
      if (widget.success == null) {
        Navigator.pop(context, true);
      } else {
        setState(() => _step = _Step.success);
      }
    } catch (e) {
      debugPrint('No se pudo completar la acción: $e');
      if (!mounted) return;
      setState(() {
        _error = widget.failure?.call(e) ??
            const CalmDialogText(
                'No se pudo completar', 'Inténtalo de nuevo.');
        _step = _Step.failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Mientras carga no se cierra; tras el éxito, cerrar cuenta como hecho.
      canPop: _step == _Step.ask || _step == _Step.failure,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step == _Step.success) Navigator.pop(context, true);
      },
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        child: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _content(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    switch (_step) {
      case _Step.ask:
      case _Step.loading:
        final loading = _step == _Step.loading;
        return _Layout(
          key: const ValueKey('ask'),
          badge: _Badge(
            color: CalmColors.tint,
            child: widget.icon,
          ),
          text: widget.ask,
          primaryLabel: widget.confirmLabel,
          loadingLabel: widget.loadingLabel,
          loading: loading,
          onPrimary: _confirm,
          secondaryLabel: widget.cancelLabel,
          onSecondary:
              loading ? null : () => Navigator.pop(context, false),
        );
      case _Step.success:
        return _Layout(
          key: const ValueKey('success'),
          badge: const _Badge(
            color: Color(0xFFDDF3F3),
            pop: true,
            child: CalmIcon('check', size: 34, color: CalmColors.successText),
          ),
          text: widget.success!,
          primaryLabel: 'Entendido',
          onPrimary: () => Navigator.pop(context, true),
        );
      case _Step.failure:
        return _Layout(
          key: const ValueKey('failure'),
          badge: const _Badge(
            color: Color(0xFFFBE5E1),
            pop: true,
            // No hay un icono propio de cerrar.
            child: Icon(Icons.close_rounded,
                size: 34, color: CalmColors.coral),
          ),
          text: _error!,
          primaryLabel: 'Reintentar',
          onPrimary: _confirm,
          secondaryLabel: widget.cancelLabel,
          onSecondary: () => Navigator.pop(context, false),
        );
    }
  }
}

class _Layout extends StatelessWidget {
  const _Layout({
    super.key,
    required this.badge,
    required this.text,
    required this.primaryLabel,
    required this.onPrimary,
    this.loading = false,
    this.loadingLabel = '',
    this.secondaryLabel,
    this.onSecondary,
  });

  final Widget badge;
  final CalmDialogText text;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final bool loading;
  final String loadingLabel;

  /// Sin él no se muestra el botón de texto.
  final String? secondaryLabel;

  /// Nulo lo deja desactivado.
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryLabel;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: badge),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            text.title,
            textAlign: TextAlign.center,
            style: patientTitle(size: 19, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          _message(),
          textAlign: TextAlign.center,
          style: patientSubtitle(size: 14),
        ),
        const SizedBox(height: 22),
        AuthPrimaryButton(
          label: primaryLabel,
          loadingLabel: loadingLabel,
          showArrow: false,
          isLoading: loading,
          onPressed: loading ? null : onPrimary,
        ),
        if (secondary != null) ...[
          // Deja libre la sombra del botón principal.
          const SizedBox(height: 12),
          // Botón secundario de la guía, del mismo alto que el principal.
          FilledButton(
            onPressed: onSecondary,
            style: FilledButton.styleFrom(
              backgroundColor: CalmColors.tint,
              foregroundColor: CalmColors.primary,
              disabledBackgroundColor: CalmColors.fill2,
              disabledForegroundColor: CalmColors.disabledText,
              minimumSize: const Size.fromHeight(AuthPrimaryButton.height),
              // En escritorio y web los botones no se encogen.
              visualDensity: VisualDensity.standard,
              textStyle:
                  GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            child: Text(secondary),
          ),
        ],
      ],
    );
  }

  TextSpan _message() {
    final highlight = text.highlight;
    final at = highlight == null ? -1 : text.message.indexOf(highlight);
    if (highlight == null || at < 0) return TextSpan(text: text.message);
    return TextSpan(
      children: [
        TextSpan(text: text.message.substring(0, at)),
        TextSpan(
          text: highlight,
          style: const TextStyle(
            color: CalmColors.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        TextSpan(text: text.message.substring(at + highlight.length)),
      ],
    );
  }
}

/// Círculo de 64 con el icono; puede aparecer con rebote.
class _Badge extends StatelessWidget {
  const _Badge({required this.color, required this.child, this.pop = false});

  final Color color;
  final Widget child;
  final bool pop;

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );
    if (!pop) return circle;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: circle,
    );
  }
}
