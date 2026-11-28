// Tarjeta "Apoyo diario" del inicio.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/mood_reminders.dart';
import '../auth/widgets/account_form.dart';
import 'daily_support_sheet.dart';
import 'patient_card.dart';
import '../../widgets/calm_toast.dart';

/// Programa las notificaciones y guarda las preferencias en el usuario.
/// Devuelve falso, avisando, si no se pudieron programar.
Future<bool> saveDailySupport(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> user,
  DailySupport settings,
) async {
  void fail(String message) {
    if (context.mounted) showAuthError(context, message);
  }

  try {
    if (settings.active &&
        MoodReminders.isSupported &&
        !await MoodReminders.requestPermission()) {
      fail('Activa las notificaciones en los ajustes del teléfono.');
      return false;
    }
    await MoodReminders.apply(settings);
    // Sin esperar al servidor: sin conexión se enviará al reconectar.
    user.set({'dailySupport': settings.toMap()}, SetOptions(merge: true))
        .catchError((Object e) {
      debugPrint('No se pudo guardar el apoyo diario: $e');
      fail('No se pudo guardar el apoyo diario.');
    });
    if (context.mounted) {
      showCalmToast(
        context,
        settings.active
            ? '¡Apoyo diario activado!'
            : 'Apoyo diario desactivado',
        message: settings.active
            ? '${settings.topic} · ${settings.label}'
            : null,
        kind: settings.active ? CalmToastKind.success : CalmToastKind.info,
      );
    }
    return true;
  } catch (e) {
    debugPrint('No se pudo cambiar el apoyo diario: $e');
    fail('No se pudo cambiar el apoyo diario.');
    return false;
  }
}

/// Preferencias guardadas; sin tema elegido se propone el primer interés.
DailySupport dailySupportOf(Map<String, dynamic>? user) {
  final interests = user?['interests'];
  return DailySupport.fromMap(
    user?['dailySupport'],
    fallbackTopic: interests is List && interests.isNotEmpty
        ? '${interests.first}'
        : null,
  );
}

class DailySupportCard extends StatefulWidget {
  const DailySupportCard({super.key});

  @override
  State<DailySupportCard> createState() => _DailySupportCardState();
}

class _DailySupportCardState extends State<DailySupportCard> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  late final DocumentReference<Map<String, dynamic>> _user =
      FirebaseFirestore.instance.collection('users').doc(_uid);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _snapshots =
      _user.snapshots();

  /// Lo último programado en este teléfono.
  DailySupport? _scheduled;
  bool _busy = false;

  /// Programa lo guardado, por ejemplo en un teléfono nuevo.
  void _sync(DailySupport settings) {
    if (_scheduled == settings || _busy) return;
    _scheduled = settings;
    MoodReminders.apply(settings).catchError((Object e) {
      debugPrint('No se pudieron programar las notificaciones: $e');
    });
  }

  Future<void> _openSheet(DailySupport current) async {
    final chosen = await showDailySupportSheet(context, current);
    if (chosen != null && mounted) await _save(chosen);
  }

  /// Al encender se abre la hoja para elegir tema y momentos.
  Future<void> _toggle(DailySupport current, bool on) {
    if (!on) return _save(current.copyWith(enabled: false));
    final proposal = current.count > 0
        ? current.copyWith(enabled: true)
        : current.copyWith(enabled: true, morning: true, night: true);
    return _openSheet(proposal);
  }

  Future<void> _save(DailySupport settings) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (await saveDailySupport(context, _user, settings)) {
      _scheduled = settings;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _snapshots,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final settings = dailySupportOf(data);
        if (data != null) _sync(settings);
        final canChange = data != null && !_busy;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: canChange ? () => _openSheet(settings) : null,
          child: PatientCard(
            child: Row(
              children: [
                const PatientIconBox(icon: 'campana', duotone: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Apoyo diario', style: patientTitle()),
                      Text('${settings.topic} · ${settings.label}',
                          style: patientSubtitle()),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CalmSwitch(
                  label: 'Apoyo diario',
                  value: settings.active,
                  onChanged:
                      canChange ? (on) => _toggle(settings, on) : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
