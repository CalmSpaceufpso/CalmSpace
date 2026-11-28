import 'package:flutter/material.dart';

import '../../models/user_role.dart';
import '../../services/admin_service.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';
import 'admin_psychologist_screen.dart';
import 'admin_widgets.dart';

/// Todas las cuentas, con búsqueda, filtros y detalle de solo lectura.
class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({
    super.key,
    required this.accounts,
    required this.onRetry,
  });

  final AsyncSnapshot<List<AdminAccount>> accounts;
  final VoidCallback onRetry;

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  String _query = '';

  /// Nulos: sin filtrar.
  UserRole? _role;
  AccountStatus? _status;

  /// Sin distinguir mayúsculas ni tildes.
  static String _plain(String text) {
    var result = text.toLowerCase();
    const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    accents.forEach((from, to) => result = result.replaceAll(from, to));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.accounts.data ?? const <AdminAccount>[];
    final query = _plain(_query.trim());
    final shown = [
      for (final a in all)
        if ((_role == null || a.role == _role) &&
            (_status == null || a.status == _status) &&
            (query.isEmpty || _plain('${a.name} ${a.email}').contains(query)))
          a,
    ];
    // "Baneado" solo aparece si hay alguna cuenta así.
    final statuses = [
      for (final status in AccountStatus.values)
        if (status != AccountStatus.banned ||
            all.any((a) => a.status == status))
          status,
    ];

    return AdminPage(
      title: 'Usuarios',
      subtitle: widget.accounts.hasData
          ? '${shown.length} de ${all.length} cuentas'
          : null,
      children: adminPending(widget.accounts, widget.onRetry) ??
          [
            CalmSearchField(
              hint: 'Buscar por nombre o correo',
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 12),
            _chips([
              ('Todos los roles', _role == null, () => _role = null),
              (
                'Pacientes',
                _role == UserRole.patient,
                () => _role = UserRole.patient
              ),
              (
                'Psicólogos',
                _role == UserRole.psychologist,
                () => _role = UserRole.psychologist
              ),
              (
                'Administradores',
                _role == UserRole.admin,
                () => _role = UserRole.admin
              ),
            ]),
            const SizedBox(height: 8),
            _chips([
              ('Cualquier estado', _status == null, () => _status = null),
              for (final status in statuses)
                (status.label, _status == status, () => _status = status),
            ]),
            const SizedBox(height: CalmSpace.md),
            if (shown.isEmpty)
              const CalmStateCard(
                  icon: 'buscar', text: 'Ninguna cuenta coincide.')
            else
              AdminList(
                children: [
                  for (final account in shown)
                    AccountRow(
                      key: ValueKey(account.id),
                      account: account,
                      detail: account.email.isEmpty
                          ? account.roleLabel
                          : '${account.roleLabel} · ${account.email}',
                      onTap: () => _showDetail(account),
                    ),
                ],
              ),
          ],
    );
  }

  Widget _chips(List<(String, bool, VoidCallback)> chips) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (index, (label, selected, apply)) in chips.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            CalmFilterChip(
              label: label,
              selected: selected,
              onTap: () => setState(apply),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showDetail(AdminAccount account) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 560),
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
        ),
        builder: (sheet) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ProfileAvatar(
                    name: account.name,
                    photoUrl: account.photoUrl,
                    size: 80),
              ),
              const SizedBox(height: 12),
              Text(account.name,
                  textAlign: TextAlign.center, style: CalmType.title),
              const SizedBox(height: 14),
              _line('Correo',
                  account.email.isEmpty ? 'Sin registrar' : account.email),
              _line('Rol', account.roleLabel),
              _line('Estado', account.status.label),
              _line('Registro', adminDate(account.createdAt)),
              if (account.isPsychologist) ...[
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(sheet);
                    openAdminPsychologist(context, account.id);
                  },
                  child: const Text('Ver tarjeta profesional'),
                ),
              ],
            ],
          ),
        ),
      );

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 90, child: Text(label, style: CalmType.caption)),
            Expanded(
              child: SelectableText(value,
                  style: CalmType.label.copyWith(fontSize: 14)),
            ),
          ],
        ),
      );
}
