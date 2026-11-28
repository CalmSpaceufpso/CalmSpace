import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/psychologist_model.dart';
import '../../providers/psychologist_provider.dart';
import 'psychologist_detail_screen.dart';
import 'widgets/psychologist_card.dart';
import 'widgets/search_bar_widget.dart';
import 'widgets/filter_chips_widget.dart';
import 'widgets/loading_skeleton_widget.dart';
import 'widgets/empty_state_widget.dart';
import '../../theme/calm_theme.dart';
import '../../widgets/calm_icon.dart';
import '../patient/patient_card.dart';
import '../../widgets/calm_underline.dart';
import '../../widgets/calm_ui.dart';

class PsychologistCatalogScreen extends StatefulWidget {
  const PsychologistCatalogScreen({super.key});

  @override
  State<PsychologistCatalogScreen> createState() =>
      _PsychologistCatalogScreenState();
}

class _PsychologistCatalogScreenState
    extends State<PsychologistCatalogScreen> {
  String  _search            = '';
  String? _selectedSpecialty;
  String? _selectedModalidad;
  bool    _onlyAvail         = false;
  /// Tema elegido en los chips; nulo es "Todos".
  String? _selectedArea;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      await context.read<PsychologistProvider>().loadPsychologists();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  CatalogFilters get _filters => (
        area: _selectedArea,
        specialty: _selectedSpecialty,
        modality: _selectedModalidad,
      );

  void _apply(CatalogFilters filters) => setState(() {
        _selectedArea = filters.area;
        _selectedSpecialty = filters.specialty;
        _selectedModalidad = filters.modality;
      });

  List<PsychologistModel> _filtered(
    List<PsychologistModel> all,
    CatalogFilters filters,
  ) {
    final search = _search.toLowerCase();
    return all.where((p) {
      final matchSearch = p.name.toLowerCase().contains(search) ||
          p.specialty.toLowerCase().contains(search);
      final matchSpec =
          filters.specialty == null || p.specialty == filters.specialty;
      final matchMod = filters.modality == null ||
          p.modalidad?.toLowerCase() == filters.modality!.toLowerCase();
      final matchAvail = !_onlyAvail || p.isAvailable;
      final matchArea =
          filters.area == null || p.topics.contains(filters.area);
      return matchSearch &&
          matchSpec &&
          matchMod &&
          matchAvail &&
          matchArea;
    }).toList();
  }

  bool get _hasActiveFilters => _filters != noFilters || _onlyAvail;

  void _clearFilters() {
    _onlyAvail = false;
    _apply(noFilters);
  }

  /// Valores distintos que existen en los datos.
  List<String> _distinct(Iterable<String?> values) => values
      .whereType<String>()
      .where((v) => v.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  void _openFilters(List<PsychologistModel> all) {
    showCatalogFilters(
      context,
      specialties: _distinct(all.map((p) => p.specialty)),
      modalities: _distinct(all.map((p) => p.modalidad)),
      initial: _filters,
      countFor: (filters) => _filtered(all, filters).length,
      onChanged: _apply,
      onRefresh: _load,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider  = context.watch<PsychologistProvider>();
    final filtered  = _filtered(provider.psychologists, _filters);
    final sheetFilters = [_selectedSpecialty, _selectedModalidad]
        .whereType<String>()
        .length;

    // Margen lateral que además centra el contenido en pantallas anchas.
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 594 ? (width - 560) / 2 : patientMargin;
    final inset = EdgeInsets.symmetric(horizontal: side);

    return Scaffold(
      backgroundColor: patientBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8FAFD), patientBackground],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: CalmColors.primary,
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: inset.copyWith(top: patientGap),
                  sliver: SliverToBoxAdapter(
                    child: _Header(
                      activeFilters: sheetFilters,
                      onFilters: () =>
                          _openFilters(provider.psychologists),
                    ),
                  ),
                ),

                SliverPadding(
                  padding: inset.copyWith(top: 16),
                  sliver: SliverToBoxAdapter(
                    child: SearchBarWidget(
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        side - patientMargin, 14, side - patientMargin, 10),
                    child: AreaChipsRow(
                      selected: _selectedArea,
                      onSelected: (v) => setState(() => _selectedArea = v),
                    ),
                  ),
                ),

                if (sheetFilters > 0)
                  SliverPadding(
                    padding: inset.copyWith(bottom: 8),
                    sliver: SliverToBoxAdapter(
                      child:
                          ActiveFilters(filters: _filters, onChanged: _apply),
                    ),
                  ),

                // ── Contenido ────────────────────────────────────────────
                if (provider.isLoading)
                  const SliverToBoxAdapter(child: LoadingSkeletonWidget())
                else if (_error != null && provider.psychologists.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: inset,
                      child: CalmStateCard(
                        icon: 'buscar',
                        title: 'No se pudieron cargar los psicólogos',
                        text: 'Revisa tu conexión e inténtalo de nuevo.',
                        action: 'Reintentar',
                        onAction: _load,
                      ),
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateWidget(
                      searchQuery: _search,
                      hasFilters: _hasActiveFilters,
                      topic: _selectedArea,
                      onClearFilters: _clearFilters,
                    ),
                  )
                else
                  SliverPadding(
                    padding: inset.copyWith(bottom: 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: patientGap),
                          child: PsychologistCard(
                            key: ValueKey(filtered[i].id),
                            psychologist: filtered[i],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PsychologistDetailScreen(
                                    psychologist: filtered[i]),
                              ),
                            ),
                          ),
                        ),
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Etiqueta, botón de filtros y título.
class _Header extends StatelessWidget {
  const _Header({required this.activeFilters, required this.onFilters});

  /// Filtros activos que no se ven en la fila de temas.
  final int activeFilters;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: CalmColors.tint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CalmIcon('buscar', size: 17),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Tu bienestar, primero',
                          style: patientSubtitle(size: 13, weight: FontWeight.w700)
                              .copyWith(
                                color: CalmColors.primary,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Badge(
              isLabelVisible: activeFilters > 0,
              backgroundColor: CalmColors.primary,
              label: Text('$activeFilters'),
              child: Material(
                color: CalmColors.tint,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Filtros',
                  onPressed: onFilters,
                  icon: const CalmIcon('filtro', size: 22),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Encuentra',
          style: patientSubtitle(size: 18)
              .copyWith(color: CalmColors.textFaint),
        ),
        // En una sola línea; se reduce si no cabe.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Psicólogos',
            maxLines: 1,
            softWrap: false,
            style: patientTitle(size: 32, weight: FontWeight.w700)
                .copyWith(
                  height: 1.15,
                ),
          ),
        ),
        const SizedBox(height: 6),
        const CalmUnderline(),
      ],
    );
  }
}
