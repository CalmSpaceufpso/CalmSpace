// lib/screens/psychologists/widgets/filter_chips_widget.dart
// Fila de temas y hoja con los filtros de especialidad y modalidad.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../models/user_profile.dart';
import '../../../theme/calm_theme.dart';
import '../../auth/widgets/auth_widgets.dart';
import '../../patient/patient_card.dart';

/// Fila deslizable: "Todos" y las áreas de atención.
class AreaChipsRow extends StatelessWidget {
  const AreaChipsRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  /// Nulo significa "Todos".
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      // Con ratón también se puede arrastrar (web y escritorio).
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        scrollbars: false,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: patientMargin),
        child: Row(
          children: [
            _TopicChip(
              label: 'Todos',
              selected: selected == null,
              onTap: () => onSelected(null),
            ),
            for (final area in psychologyAreas) ...[
              const SizedBox(width: 7),
              _TopicChip(
                label: area,
                selected: selected == area,
                onTap: () => onSelected(selected == area ? null : area),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chip pequeño de la fila de temas.
class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Margen vertical para ampliar la zona táctil.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: selected ? null : CalmColors.tint,
              gradient: selected ? calmPrimaryGradient : null,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : CalmColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filtros del catálogo. Nulo significa "sin filtrar".
typedef CatalogFilters = ({String? area, String? specialty, String? modality});

const CatalogFilters noFilters = (area: null, specialty: null, modality: null);

/// Hoja con todos los filtros. Cada cambio se aplica al momento.
Future<void> showCatalogFilters(
  BuildContext context, {
  required List<String> specialties,
  required List<String> modalities,
  required CatalogFilters initial,
  required int Function(CatalogFilters) countFor,
  required ValueChanged<CatalogFilters> onChanged,
  required VoidCallback onRefresh,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(CalmRadius.sheet)),
    ),
    builder: (sheetContext) {
      var filters = initial;

      return StatefulBuilder(
        builder: (context, setSheetState) {
          void update(CatalogFilters value) {
            setSheetState(() => filters = value);
            onChanged(value);
          }

          Widget group(
            String title,
            List<String> options,
            String? selected,
            ValueChanged<String?> onSelect,
          ) {
            if (options.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: patientTitle(size: 15)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    children: [
                      for (final option in options)
                        _TopicChip(
                          label: option,
                          selected: selected == option,
                          onTap: () => onSelect(
                              selected == option ? null : option),
                        ),
                    ],
                  ),
                ],
              ),
            );
          }

          final count = countFor(filters);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Filtros', style: patientTitle(size: 22)),
                    ),
                    IconButton(
                      tooltip: 'Actualizar lista',
                      icon: const Icon(Icons.refresh_rounded,
                          color: CalmColors.primary),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onRefresh();
                      },
                    ),
                    TextButton(
                      onPressed: filters == noFilters
                          ? null
                          : () => update(noFilters),
                      child: const Text('Limpiar'),
                    ),
                  ],
                ),
              ),
              // Los filtros se desplazan y el botón queda siempre a la vista.
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        group(
                          'Tema',
                          psychologyAreas,
                          filters.area,
                          (v) => update((
                            area: v,
                            specialty: filters.specialty,
                            modality: filters.modality,
                          )),
                        ),
                        group(
                          'Especialidad',
                          specialties,
                          filters.specialty,
                          (v) => update((
                            area: filters.area,
                            specialty: v,
                            modality: filters.modality,
                          )),
                        ),
                        group(
                          'Modalidad',
                          modalities,
                          filters.modality,
                          (v) => update((
                            area: filters.area,
                            specialty: filters.specialty,
                            modality: v,
                          )),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20,
                    16 + MediaQuery.paddingOf(context).bottom),
                child: AuthPrimaryButton(
                  label: count == 1
                      ? 'Ver 1 psicólogo'
                      : 'Ver $count psicólogos',
                  showArrow: false,
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Filtros de especialidad y modalidad activos, que se quitan con un toque.
class ActiveFilters extends StatelessWidget {
  const ActiveFilters({
    super.key,
    required this.filters,
    required this.onChanged,
  });

  final CatalogFilters filters;
  final ValueChanged<CatalogFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, CatalogFilters without) => InputChip(
          label: Text(label),
          onDeleted: () => onChanged(without),
          deleteButtonTooltipMessage: 'Quitar filtro',
          deleteIconColor: CalmColors.primary,
          backgroundColor: Colors.white,
          side: const BorderSide(color: CalmColors.primary),
          shape: const StadiumBorder(),
          labelStyle: patientSubtitle(size: 12, weight: FontWeight.w700)
              .copyWith(
                color: CalmColors.primary,
              ),
        );

    return Wrap(
      spacing: 8,
      children: [
        if (filters.specialty case final specialty?)
          chip(specialty, (
            area: filters.area,
            specialty: null,
            modality: filters.modality,
          )),
        if (filters.modality case final modality?)
          chip(modality, (
            area: filters.area,
            specialty: filters.specialty,
            modality: null,
          )),
      ],
    );
  }
}
