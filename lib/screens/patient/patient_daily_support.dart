// Tarjeta "Apoyo diario" del inicio.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/mood_reminders.dart';
import '../auth/widgets/account_form.dart';
import 'daily_support_sheet.dart';
import 'patient_card.dart';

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
    try {
      if (settings.active &&
          MoodReminders.isSupported &&
          !await MoodReminders.requestPermission()) {
        if (mounted) {
          showAuthError(context,
              'Activa las notificaciones en los ajustes del teléfono.');
        }
        return;
      }
      await MoodReminders.apply(settings);
      _scheduled = settings;
      // Sin esperar al servidor: sin conexión se enviará al reconectar.
      _user.set({'dailySupport': settings.toMap()}, SetOptions(merge: true))
          .catchError((Object e) {
        debugPrint('No se pudo guardar el apoyo diario: $e');
        if (mounted) {
          showAuthError(context, 'No se pudo guardar el apoyo diario.');
        }
      });
    } catch (e) {
      debugPrint('No se pudo cambiar el apoyo diario: $e');
      if (mounted) {
        showAuthError(context, 'No se pudo cambiar el apoyo diario.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _snapshots,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        // Mientras no elija tema, se propone su primer interés.
        final interests = data?['interests'];
        final settings = DailySupport.fromMap(
          data?['dailySupport'],
          fallbackTopic: interests is List && interests.isNotEmpty
              ? '${interests.first}'
              : null,
        );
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
