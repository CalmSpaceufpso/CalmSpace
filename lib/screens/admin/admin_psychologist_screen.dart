// Tarjeta profesional de un psicólogo, con aprobar y rechazar.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_service.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_chip.dart';
import '../../widgets/calm_dialog.dart';
import '../../widgets/calm_icon.dart';
import '../../widgets/calm_toast.dart';
import '../../widgets/calm_ui.dart';
import '../../widgets/profile_avatar.dart';
import '../auth/widgets/auth_widgets.dart';
import 'admin_widgets.dart';

void openAdminPsychologist(BuildContext context, String id) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminPsychologistScreen(id: id)),
    );

const List<String> _reasons = [
  'La cédula no se pudo verificar.',
  'Faltan datos profesionales.',
  'La información no coincide con la cédula.',
];

class AdminPsychologistScreen extends StatefulWidget {
  const AdminPsychologistScreen({super.key, required this.id});

  final String id;

  @override
  State<AdminPsychologistScreen> createState() =>
      _AdminPsychologistScreenState();
}

class _AdminPsychologistScreenState extends State<AdminPsychologistScreen> {
  final String _adminId = FirebaseAuth.instance.currentUser?.uid ?? '';
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _account = _watch();
  late final Stream<List<AdminLog>> _history = AdminService.history(widget.id);

  Stream<DocumentSnapshot<Map<String, dynamic>>> _watch() => FirebaseFirestore
      .instance
      .collection('users')
      .doc(widget.id)
      .snapshots();

  Future<void> _approve(AdminAccount account) => showCalmDialog(
        context,
        icon: const CalmIcon('usuario_check', size: 30),
        ask: CalmDialogText(
          'Aprobar psicólogo',
          '${account.name} podrá aparecer en el catálogo y atender pacientes.',
          highlight: account.name,
        ),
        confirmLabel: 'Aprobar',
        loadingLabel: 'Aprobando',
        onConfirm: () => AdminService.review(
          adminId: _adminId,
          psychologistId: account.id,
          approve: true,
        ),
        success: const CalmDialogText(
            'Solicitud aprobada', 'La cuenta quedó activa.'),
        failure: (_) => const CalmDialogText('No se pudo aprobar',
            'Revisa tu conexión y tus permisos.'),
      );

  Future<void> _reject(AdminAccount account) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
      ),
      builder: (_) => const _ReasonSheet(),
    );
    if (reason == null || !mounted) return;
    await showCalmDialog(
      context,
      icon: const Icon(Icons.block_rounded,
          size: 30, color: CalmColors.coral),
      ask: CalmDialogText(
        'Rechazar solicitud',
        '${account.name} verá este motivo: $reason',
        highlight: reason,
      ),
      confirmLabel: 'Rechazar',
      loadingLabel: 'Rechazando',
      onConfirm: () => AdminService.review(
        adminId: _adminId,
        psychologistId: account.id,
        approve: false,
        reason: reason,
      ),
      success: const CalmDialogText(
          'Solicitud rechazada', 'La cuenta ya no puede atender pacientes.'),
      failure: (_) => const CalmDialogText(
          'No se pudo rechazar', 'Revisa tu conexión y tus permisos.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _account,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final account =
            data == null ? null : AdminAccount.from(widget.id, data);

        return AdminPage(
          showBack: true,
          title: 'Tarjeta profesional',
          children: [
            if (snapshot.hasError)
              CalmStateCard(
                text: 'No se pudo cargar la cuenta.',
                action: 'Reintentar',
                onAction: () => setState(() => _account = _watch()),
              )
            else if (!snapshot.hasData)
              const CalmSkeletonList(rows: 4)
            else if (account == null)
              const CalmStateCard(text: 'La cuenta ya no existe.')
            else ...[
              _card(account),
              const SizedBox(height: CalmSpace.md),
              ..._actions(account),
              _historyCard(),
            ],
          ],
        );
      },
    );
  }

  Widget _card(AdminAccount account) {
    final years = account.experienceYears;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: calmCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ProfileAvatar(
                  name: account.name, photoUrl: account.photoUrl, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(account.name, style: CalmType.heading),
                    Text(account.email, style: CalmType.caption),
                    const SizedBox(height: 6),
                    CalmPill(account.status.label,
                        tone: statusTone(account.status)),
                  ],
                ),
              ),
            ],
          ),
          if (account.missing.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: CalmTone.pending.background,
                borderRadius: BorderRadius.circular(CalmRadius.iconBox),
              ),
              child: Text(
                'Falta: ${account.missing.join(', ')}.',
                style: CalmType.body
                    .copyWith(color: CalmTone.pending.foreground),
              ),
            ),
          ],
          const Divider(height: 24),
          _field('Especialidad', account.specialty),
          Row(
            children: [
              Expanded(child: _field('Cédula profesional', account.license)),
              if (account.license.isNotEmpty)
                IconButton(
                  tooltip: 'Copiar cédula',
                  icon: const Icon(Icons.copy_rounded,
                      size: 20, color: CalmColors.primary),
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: account.license));
                    if (mounted) showCalmToast(context, 'Cédula copiada');
                  },
                ),
            ],
          ),
          _field(
            'Experiencia',
            years == null ? '' : '$years ${years == 1 ? 'año' : 'años'}',
          ),
          _field('Descripción', account.description),
          _field('Áreas de atención', account.areas.join(', ')),
          _field('Registro', adminDate(account.createdAt)),
          if (account.status == AccountStatus.rejected)
            _field('Motivo del rechazo', account.rejectionReason),
        ],
      ),
    );
  }

  Widget _field(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: CalmType.caption),
            SelectableText(
              value.isEmpty ? 'Sin registrar' : value,
              style: CalmType.heading
                  .copyWith(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );

  List<Widget> _actions(AdminAccount account) {
    final canApprove = account.status == AccountStatus.pending ||
        account.status == AccountStatus.rejected;
    final canReject = account.status == AccountStatus.pending ||
        account.status == AccountStatus.active;

    return [
      if (canApprove)
        AuthPrimaryButton(
          label: 'Aprobar',
          showArrow: false,
          onPressed: () => _approve(account),
        ),
      if (canReject) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _reject(account),
          style: OutlinedButton.styleFrom(
            foregroundColor: CalmTone.danger.foreground,
            side: const BorderSide(color: CalmColors.coral, width: 1.5),
            minimumSize: const Size.fromHeight(50),
          ),
          child: Text(account.status == AccountStatus.active
              ? 'Revocar aprobación'
              : 'Rechazar'),
        ),
      ],
      if (canApprove || canReject) const SizedBox(height: CalmSpace.md),
    ];
  }

  Widget _historyCard() {
    return StreamBuilder<List<AdminLog>>(
      stream: _history,
      builder: (context, snapshot) {
        final logs = snapshot.data ?? const <AdminLog>[];
        if (logs.isEmpty) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: calmCardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Historial de revisiones',
                  style: CalmType.label.copyWith(fontSize: 15)),
              for (final log in logs)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    '${log.label} · ${adminDate(log.at)}'
                    '${log.reason.isEmpty ? '' : '\n${log.reason}'}',
                    style: CalmType.body,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Pide el motivo del rechazo.
class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet();

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 22, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Motivo del rechazo', style: CalmType.title),
          Text('El psicólogo lo verá al entrar.', style: CalmType.body),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final reason in _reasons)
                CalmFilterChip(
                  label: reason.replaceAll('.', ''),
                  selected: _text.text == reason,
                  onTap: () => setState(() => _text.text = reason),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 5,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: calmMultilineDecoration('Escribe el motivo'),
          ),
          const SizedBox(height: 8),
          AuthPrimaryButton(
            label: 'Continuar',
            showArrow: false,
            onPressed: _text.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _text.text.trim()),
          ),
        ],
      ),
    );
  }
}
