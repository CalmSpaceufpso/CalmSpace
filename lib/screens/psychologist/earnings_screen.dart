// "Mis ingresos" del psicólogo.
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/money.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/calm_ui.dart';
import '../profile/edit_profile_screen.dart';
import 'earnings.dart';
import 'psych_data.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  late Stream<List<Visit>> _visits = psychologistVisits(widget.uid);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _user =
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots();

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _move(int months) => setState(
      () => _month = DateTime(_month.year, _month.month + months));

  Future<void> _copy(MonthEarnings month) async {
    await Clipboard.setData(ClipboardData(text: month.summary()));
    if (mounted) showCalmToast(context, 'Resumen copiado');
  }

  @override
  Widget build(BuildContext context) {
    final side = calmSide(context);

    return Scaffold(
      backgroundColor: CalmColors.background,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<Visit>>(
          stream: _visits,
          builder: (context, snapshot) => ListView(
            padding: EdgeInsets.fromLTRB(
                side, CalmSpace.md, side, CalmSpace.xl),
            children: [
              const CalmHeader(eyebrow: 'Resumen', title: 'Mis ingresos'),
              const SizedBox(height: CalmSpace.lg),
              ..._content(snapshot),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AsyncSnapshot<List<Visit>> snapshot) {
    if (snapshot.hasError) {
      debugPrint('No se pudieron calcular los ingresos: ${snapshot.error}');
      return [
        CalmStateCard(
          icon: 'grafica',
          text: 'No se pudieron cargar tus ingresos.',
          action: 'Reintentar',
          onAction: () => setState(
              () => _visits = psychologistVisits(widget.uid)),
        ),
      ];
    }
    final visits = snapshot.data;
    if (visits == null) return const [CalmSkeletonList(rows: 4)];

    final now = DateTime.now();
    final month = MonthEarnings.of(visits, _month, now);
    final isCurrent = _month.year == now.year && _month.month == now.month;
    // De la más antigua a la elegida.
    final history = [
      for (var back = 5; back >= 0; back--)
        MonthEarnings.of(
            visits, DateTime(_month.year, _month.month - back), now),
    ];

    return [
      _priceNotice(),
      _total(month, history[history.length - 2], isCurrent),
      const SizedBox(height: CalmSpace.md),
      Row(
        children: [
          _figure('Sesiones', '${month.sessions.length}'),
          const SizedBox(width: 10),
          _figure('Promedio',
              month.priced == 0 ? '–' : formatCop(month.average)),
          const SizedBox(width: 10),
          _figure('Por realizar',
              month.upcoming.isEmpty ? '–' : formatCop(month.expected)),
        ],
      ),
      if (month.unpriced > 0) ...[
        const SizedBox(height: CalmSpace.md),
        Text(
          month.unpriced == 1
              ? '1 sesión no tiene precio guardado y no se suma.'
              : '${month.unpriced} sesiones no tienen precio guardado y no se '
                  'suman.',
          textAlign: TextAlign.center,
          style: CalmType.caption,
        ),
      ],
      const SizedBox(height: CalmSpace.md),
      _chart(history),
      const SizedBox(height: CalmSpace.md),
      if (month.sessions.isEmpty)
        const CalmStateCard(
          icon: 'agenda',
          text: 'No hay sesiones realizadas en este mes.',
        )
      else ...[
        _patients(month),
        const SizedBox(height: CalmSpace.md),
        _sessions(month),
        const SizedBox(height: CalmSpace.md),
        FilledButton(
          onPressed: () => _copy(month),
          style: FilledButton.styleFrom(
            backgroundColor: CalmColors.tint,
            foregroundColor: CalmColors.primary,
            minimumSize: const Size.fromHeight(50),
          ),
          child: const Text('Copiar resumen del mes'),
        ),
      ],
      const SizedBox(height: CalmSpace.md),
      Text(
        'Ingreso estimado: sesiones realizadas por el precio guardado al '
        'agendarlas. CalmSpace no registra pagos.',
        textAlign: TextAlign.center,
        style: CalmType.caption,
      ),
    ];
  }

  /// Aviso mientras no haya un valor por sesión.
  Widget _priceNotice() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _user,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        if (data == null || data['pricePerSession'] != null) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: CalmSpace.md),
          child: CalmStateCard(
            icon: 'editar',
            title: 'Define tu valor por sesión',
            text: 'Las citas que se agenden desde ese momento guardarán el '
                'precio y sumarán aquí.',
            action: 'Poner mi precio',
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            ),
          ),
        );
      },
    );
  }

  Widget _total(
    MonthEarnings month,
    MonthEarnings previous,
    bool isCurrent,
  ) {
    final difference = month.total - previous.total;
    final soft = CalmColors.onHeroSoft;

    return CalmHero(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mes anterior',
                color: Colors.white,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => _move(-1),
              ),
              Expanded(
                child: Text(month.title,
                    textAlign: TextAlign.center,
                    style: CalmType.heading.copyWith(color: Colors.white)),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                color: Colors.white,
                disabledColor: Colors.white24,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: isCurrent ? null : () => _move(1),
              ),
            ],
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(end: month.total.toDouble()),
            duration: CalmMotion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: CalmMotion.ease,
            builder: (context, value, _) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatCop(value),
                style: CalmType.display
                    .copyWith(fontSize: 40, color: Colors.white),
              ),
            ),
          ),
          Text(
            previous.total == 0
                ? 'Ingreso estimado'
                : '${difference >= 0 ? '+' : ''}${formatCop(difference)} '
                    'frente al mes anterior',
            textAlign: TextAlign.center,
            style: CalmType.body.copyWith(color: soft),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _figure(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: calmCardDecoration,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: CalmType.heading),
              ),
              Text(label,
                  textAlign: TextAlign.center, style: CalmType.caption),
            ],
          ),
        ),
      );

  Widget _chart(List<MonthEarnings> history) {
    final top = math.max<num>(
        1, history.fold<num>(0, (most, m) => math.max(most, m.total)));

    return Container(
      height: 180,
      padding: const EdgeInsets.all(14),
      decoration: calmCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CalmIcon('grafica', size: 20),
              const SizedBox(width: 8),
              Text('Últimos 6 meses',
                  style: CalmType.label.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final m in history)
                  Expanded(
                    child: Semantics(
                      label: '${m.title}: ${formatCop(m.total)}',
                      child: Column(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedFractionallySizedBox(
                                duration: CalmMotion.slide,
                                curve: CalmMotion.ease,
                                heightFactor:
                                    math.max(0.03, m.total / top),
                                child: Container(
                                  width: 26,
                                  decoration: BoxDecoration(
                                    color: m == history.last
                                        ? CalmColors.primary
                                        : const Color(0xFFC9D8F8),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(shortMonths[m.month.month - 1],
                              style: CalmType.caption),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(String title, List<Widget> rows) => Container(
        padding: const EdgeInsets.all(16),
        decoration: calmCardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: CalmType.label.copyWith(fontSize: 15)),
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const Divider(height: 1),
              row,
            ],
          ],
        ),
      );

  Widget _line(String title, String detail, String amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CalmType.label.copyWith(fontSize: 14)),
                  Text(detail, style: CalmType.caption),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(amount, style: CalmType.label.copyWith(fontSize: 14)),
          ],
        ),
      );

  Widget _patients(MonthEarnings month) => _card('Por paciente', [
        for (final (name, count, amount) in month.byPatient)
          _line(name, count == 1 ? '1 sesión' : '$count sesiones',
              formatCop(amount)),
      ]);

  Widget _sessions(MonthEarnings month) => _card('Sesiones realizadas', [
        for (final v in month.sessions)
          _line(
            v.patientName,
            '${shortWeekdays[v.start.weekday - 1]} ${v.start.day} · '
            '${time12(v.start)}',
            v.price == null ? 'Sin precio' : formatCop(v.price!),
          ),
      ]);
}
