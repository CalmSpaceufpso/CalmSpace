// Panel del administrador: Panel, Usuarios, Psicólogos y Perfil.
import 'package:flutter/material.dart';

import '../../services/admin_service.dart';
import '../../theme/calm_motion.dart';
import '../../theme/calm_theme.dart';
import '../../utils/password_reset.dart';
import '../../widgets/calm_nav_bar.dart';
import '../../widgets/profile_avatar.dart';
import '../profile/profile_parts.dart';
import 'admin_panel_tab.dart';
import 'admin_psychologists_tab.dart';
import 'admin_users_tab.dart';
import 'admin_widgets.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key, required this.name, required this.email});

  final String name;
  final String email;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  // Una sola escucha para las tres pestañas.
  Stream<List<AdminAccount>> _accounts = AdminService.accounts();
  int _tab = 0;
  int _attempt = 0;

  void _retry() => setState(() {
        _attempt++;
        _accounts = AdminService.accounts();
      });

  void _open(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(0);
      },
      child: StreamBuilder<List<AdminAccount>>(
        key: ValueKey(_attempt),
        stream: _accounts,
        builder: (context, snapshot) {
          final pending = snapshot.data
                  ?.where((a) =>
                      a.isPsychologist && a.status == AccountStatus.pending)
                  .length ??
              0;

          return Scaffold(
            backgroundColor: CalmColors.background,
            bottomNavigationBar: CalmNavBar(
              items: CalmNavBar.admin,
              current: _tab,
              badgeIcon: 'escudo',
              unread: pending,
              onTap: _open,
            ),
            body: CalmTabStack(
              index: _tab,
              children: [
                AdminPanelTab(
                  name: widget.name,
                  accounts: snapshot,
                  onRetry: _retry,
                  onOpenRequests: () => _open(2),
                  onOpenUsers: () => _open(1),
                ),
                AdminUsersTab(accounts: snapshot, onRetry: _retry),
                AdminPsychologistsTab(accounts: snapshot, onRetry: _retry),
                _profile(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _profile() {
    return AdminPage(
      title: 'Perfil',
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: calmCardDecoration,
          child: Column(
            children: [
              ProfileAvatar(name: widget.name, photoUrl: null, size: 80),
              const SizedBox(height: 12),
              Text(
                widget.name.isEmpty ? 'Administrador' : widget.name,
                textAlign: TextAlign.center,
                style: CalmType.title,
              ),
              if (widget.email.isNotEmpty)
                Text(widget.email, style: CalmType.body),
              const SizedBox(height: 6),
              Text('Rol asignado en Firebase', style: CalmType.caption),
            ],
          ),
        ),
        const SizedBox(height: CalmSpace.md),
        ProfileMenu(
          items: [
            (
              'candado',
              'Cambiar contraseña',
              () => sendPasswordReset(context),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const SignOutButton(),
      ],
    );
  }
}
