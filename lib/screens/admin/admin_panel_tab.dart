import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/user_role.dart';
import '../../services/admin_service.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_ui.dart';
import 'admin_psychologist_screen.dart';
import 'admin_widgets.dart';

/// Totales, solicitudes por revisar y registros recientes.
class AdminPanelTab extends StatelessWidget {
  const AdminPanelTab({
    super.key,
    required this.name,
    required this.accounts,
    required this.onRetry,
    required this.onOpenRequests,
    required this.onOpenUsers,
  });

  final String name;
  final AsyncSnapshot<List<AdminAccount>> accounts;
  final VoidCallback onRetry;
  final VoidCallback onOpenRequests;
  final VoidCallback onOpenUsers;

  @override
  Widget build(BuildContext context) {
    final list = accounts.data ?? const <AdminAccount>[];
    int count(bool Function(AdminAccount) test) => list.where(test).length;

    final patients = count((a) => a.role == UserRole.patient);
    final active = count(
        (a) => a.isPsychologist && a.status == AccountStatus.active);
    // Las solicitudes más antiguas primero.
    final pending = [
      for (final a in list.reversed)
        if (a.isPsychologist && a.status == AccountStatus.pending) a,
    ];
    final loaded = accounts.hasData;

    return AdminPage(
      title: name.isEmpty ? 'Panel' : 'Hola, $name',
      subtitle: 'Resumen de CalmSpace',
      header: Row(
        children: [
          _Figure('Pacientes', loaded ? '$patients' : '–'),
          const SizedBox(width: 8),
          _Figure('Psicólogos activos', loaded ? '$active' : '–'),
          const SizedBox(width: 8),
          _Figure('Pendientes', loaded ? '${pending.length}' : '–',
              highlight: pending.isNotEmpty),
        ],
      ),
      children: adminPending(accounts, onRetry) ??
          Reveal.all([
            _title('Solicitudes por revisar',
                action: 'Ver todas', onAction: onOpenRequests),
            if (pending.isEmpty)
              const CalmStateCard(
                icon: 'usuario_check',
                text: 'No hay solicitudes pendientes.',
              )
            else
              AdminList(
                children: [
                  for (final account in pending.take(4))
                    AccountRow(
                      account: account,
                      detail: '${account.specialty.isEmpty ? 'Sin especialidad' : account.specialty}'
                          ' · ${waitingSince(account.createdAt)}',
                      onTap: () => openAdminPsychologist(context, account.id),
                    ),
                ],
              ),
            const SizedBox(height: CalmSpace.md),
            _title('Registros de las últimas 4 semanas'),
            _Registrations(list),
            const SizedBox(height: CalmSpace.md),
            _title('Registros recientes',
                action: 'Ver usuarios', onAction: onOpenUsers),
            if (list.isEmpty)
              const CalmStateCard(
                  icon: 'perfil', text: 'Aún no hay cuentas registradas.')
            else
              AdminList(
                children: [
                  for (final account in list.take(5))
                    AccountRow(
                      account: account,
                      detail: '${account.roleLabel} · '
                          '${adminDate(account.createdAt)}',
                      showStatus: false,
                      onTap: onOpenUsers,
                    ),
                ],
              ),
          ]),
    );
  }

  Widget _title(String text, {String? action, VoidCallback? onAction}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: CalmType.label.copyWith(fontSize: 15)),
            ),
            if (action != null)
              TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      );
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, {this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: highlight
              ? const Color(0xFFF8E6D2)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(CalmRadius.field),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CountUp(
              value,
              style: CalmType.display.copyWith(
                fontSize: 24,
                color: highlight ? const Color(0xFF7A4A17) : Colors.white,
              ),
            ),
            Text(
              label,
              maxLines: 2,
              style: CalmType.caption.copyWith(
                color: highlight
                    ? const Color(0xFF7A4A17)
                    : CalmColors.onHeroSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cuentas nuevas por semana.
class _Registrations extends StatelessWidget {
  const _Registrations(this.accounts);

  final List<AdminAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // De la semana más antigua a la actual.
    final weeks = [
      for (var back = 3; back >= 0; back--)
        accounts.where((a) {
          final date = a.createdAt;
          if (date == null) return false;
          final days = today
              .difference(DateTime(date.year, date.month, date.day))
              .inDays;
          return days >= back * 7 && days < (back + 1) * 7;
        }).length,
    ];
    final top = math.max(1, weeks.fold(0, math.max));
    const labels = ['Hace 3', 'Hace 2', 'Anterior', 'Esta'];

    return Container(
      height: 140,
      padding: const EdgeInsets.all(14),
      decoration: calmCardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < weeks.length; i++)
            Expanded(
              child: Semantics(
                label: '${labels[i]}: ${weeks[i]} registros',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text('${weeks[i]}',
                        style: CalmType.label.copyWith(fontSize: 13)),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: math.max(0.03, weeks[i] / top),
                          child: Container(
                            width: 26,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              color: i == weeks.length - 1
                                  ? CalmColors.primary
                                  : const Color(0xFFC9D8F8),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(labels[i], style: CalmType.caption),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
