import 'package:flutter/material.dart';

import '../../services/admin_service.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_segmented.dart';
import '../../widgets/calm_ui.dart';
import 'admin_psychologist_screen.dart';
import 'admin_widgets.dart';

/// Psicólogos por estado: pendientes, activos y rechazados.
class AdminPsychologistsTab extends StatefulWidget {
  const AdminPsychologistsTab({
    super.key,
    required this.accounts,
    required this.onRetry,
  });

  final AsyncSnapshot<List<AdminAccount>> accounts;
  final VoidCallback onRetry;

  @override
  State<AdminPsychologistsTab> createState() => _AdminPsychologistsTabState();
}

class _AdminPsychologistsTabState extends State<AdminPsychologistsTab> {
  static const _tabs = [
    AccountStatus.pending,
    AccountStatus.active,
    AccountStatus.rejected,
  ];

  int _tab = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final psychologists = [
      for (final a in widget.accounts.data ?? const <AdminAccount>[])
        if (a.isPsychologist) a,
    ];
    final status = _tabs[_tab];
    final query = _query.trim().toLowerCase();
    var shown = [
      for (final a in psychologists)
        if (a.status == status &&
            (query.isEmpty ||
                '${a.name} ${a.license} ${a.specialty}'
                    .toLowerCase()
                    .contains(query)))
          a,
    ];
    // Entre los pendientes, primero quien más lleva esperando.
    if (status == AccountStatus.pending) shown = shown.reversed.toList();

    int count(AccountStatus value) =>
        psychologists.where((a) => a.status == value).length;

    return AdminPage(
      title: 'Psicólogos',
      subtitle: 'Revisión de solicitudes',
      children: adminPending(widget.accounts, widget.onRetry) ??
          [
            CalmSegmented(
              options: [
                'Pendientes ${count(AccountStatus.pending)}',
                'Activos ${count(AccountStatus.active)}',
                'Rechazados ${count(AccountStatus.rejected)}',
              ],
              selected: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 12),
            CalmSearchField(
              hint: 'Buscar por nombre, cédula o especialidad',
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: CalmSpace.md),
            if (shown.isEmpty)
              CalmStateCard(
                icon: 'usuario_check',
                text: query.isNotEmpty
                    ? 'Ningún psicólogo coincide.'
                    : const [
                        'No hay solicitudes pendientes.',
                        'Aún no hay psicólogos activos.',
                        'No hay solicitudes rechazadas.',
                      ][_tab],
              )
            else
              AdminList(
                children: [
                  for (final account in shown)
                    AccountRow(
                      key: ValueKey(account.id),
                      account: account,
                      detail: [
                        account.specialty.isEmpty
                            ? 'Sin especialidad'
                            : account.specialty,
                        status == AccountStatus.pending
                            ? waitingSince(account.createdAt)
                            : adminDate(account.createdAt),
                      ].join(' · '),
                      showStatus: false,
                      onTap: () => openAdminPsychologist(context, account.id),
                    ),
                ],
              ),
          ],
    );
  }
}
