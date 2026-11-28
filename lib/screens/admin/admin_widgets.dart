// Piezas comunes del panel de administrador: mismo sistema de diseño, con
// cabecera navy y filas más densas.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/admin_service.dart';
import '../../theme/calm_theme.dart';
import '../../utils/spanish_dates.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';

/// Azul navy que distingue las pantallas del administrador.
const LinearGradient adminGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0B1F3A), Color(0xFF0B2A5B)],
);

/// "12 nov 2026"; "Sin fecha" en cuentas antiguas.
String adminDate(DateTime? date) => date == null
    ? 'Sin fecha'
    : '${date.day} ${shortMonths[date.month - 1].toLowerCase()} ${date.year}';

/// "hoy", "hace 1 día" o "hace 5 días".
String waitingSince(DateTime? date) {
  if (date == null) return 'sin fecha';
  final now = DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inDays;
  if (days <= 0) return 'hoy';
  return days == 1 ? 'hace 1 día' : 'hace $days días';
}

CalmTone statusTone(AccountStatus status) => switch (status) {
      AccountStatus.active => CalmTone.success,
      AccountStatus.pending => CalmTone.pending,
      AccountStatus.rejected || AccountStatus.banned => CalmTone.danger,
    };

/// Pantalla con la cabecera navy y su contenido desplazable.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.showBack = false,
    this.header,
  });

  final String title;
  final String? subtitle;
  final bool showBack;

  /// Contenido extra dentro de la cabecera, por ejemplo cifras.
  final Widget? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final side = calmSide(context);

    return Scaffold(
      backgroundColor: CalmColors.background,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
                side, MediaQuery.paddingOf(context).top + 16, side, 20),
            decoration: const BoxDecoration(
              gradient: adminGradient,
              borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(CalmRadius.card)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (showBack) ...[
                      CalmBackButton(
                        color: Colors.white,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Administrador',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(title,
                    style: CalmType.display
                        .copyWith(fontSize: 24, color: Colors.white)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: CalmType.body
                          .copyWith(color: CalmColors.onHeroSoft)),
                if (header != null) ...[
                  const SizedBox(height: 16),
                  header!,
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(side, 16, side, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila compacta de una cuenta.
class AccountRow extends StatelessWidget {
  const AccountRow({
    super.key,
    required this.account,
    required this.detail,
    required this.onTap,
    this.showStatus = true,
  });

  final AdminAccount account;

  /// Segunda línea.
  final String detail;
  final VoidCallback onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            ProfileAvatar(
                name: account.name, photoUrl: account.photoUrl, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CalmType.label.copyWith(fontSize: 14)),
                  Text(detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CalmType.caption),
                ],
              ),
            ),
            if (showStatus) ...[
              const SizedBox(width: 8),
              CalmPill(account.status.label,
                  tone: statusTone(account.status)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tarjeta con filas separadas por líneas.
class AdminList extends StatelessWidget {
  const AdminList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: calmCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                const Divider(height: 1, indent: 12, endIndent: 12),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Carga y error comunes de las listas de cuentas.
List<Widget>? adminPending(
  AsyncSnapshot<List<AdminAccount>> snapshot,
  VoidCallback onRetry,
) {
  if (snapshot.hasError) {
    debugPrint('No se pudieron cargar las cuentas: ${snapshot.error}');
    return [
      CalmStateCard(
        icon: 'ayuda',
        title: 'No se pudieron cargar las cuentas',
        text: 'Revisa tu conexión y que las reglas permitan al administrador '
            'listar usuarios.',
        action: 'Reintentar',
        onAction: onRetry,
      ),
    ];
  }
  if (!snapshot.hasData) return const [CalmSkeletonList(rows: 5)];
  return null;
}
