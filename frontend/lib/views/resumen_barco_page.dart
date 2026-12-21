import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/dashboard_controller.dart';
import 'package:frontend/controllers/type_plc_controller.dart';
import 'package:frontend/models/plc_model.dart';
import 'package:frontend/models/tipo_model.dart';

class _CubaTempPoint {
  final DateTime timestamp;
  final double cuba1;
  final double cuba2;

  const _CubaTempPoint({
    required this.timestamp,
    required this.cuba1,
    required this.cuba2,
  });
}

class _FilterOption {
  final String id;
  final String label;
  final String subtitle;

  const _FilterOption({
    required this.id,
    required this.label,
    this.subtitle = '',
  });
}

class ResumenBarcoPage extends StatefulWidget {
  final VoidCallback onAddUserPressed;
  final String? selectedCategory;

  const ResumenBarcoPage({
    super.key,
    required this.onAddUserPressed,
    this.selectedCategory,
  });

  @override
  State<ResumenBarcoPage> createState() => _ResumenBarcoPageState();
}

class _ResumenBarcoPageState extends State<ResumenBarcoPage> {
  final _dashboardController = DashboardController();
  final _authController = AuthController();
  final _typePlcController = TypePLCController();

  String _selectedPeriod = 'Mensual'; // 'Semanal', 'Mensual', 'Anual'
  String? _selectedCategory;

  // Filtros de Barco, PLC y Rango de Fechas
  String? _selectedBarcoId;
  String? _selectedPlcId;
  late DateTime _startDate;
  late DateTime _endDate;

  // Índice interactivo sobre el gráfico (hover / touch)
  int? _hoveredIndex;

  // Datos simulados de respaldo cuando no existan barcos/PLCs cargados aún
  static const List<_FilterOption> _simulatedBarcos = [
    _FilterOption(id: 'sim_barco_1', label: 'Barco Don Manuel II', subtitle: 'Flota Atunera'),
    _FilterOption(id: 'sim_barco_2', label: 'Barco Pacífico I', subtitle: 'Flota Pesquera'),
    _FilterOption(id: 'sim_barco_3', label: 'Barco Estrella del Mar', subtitle: 'Flota Industrial'),
  ];

  static const Map<String, List<_FilterOption>> _simulatedPlcsByBarco = {
    'sim_barco_1': [
      _FilterOption(id: 'sim_plc_1a', label: 'PLC Cubas Proa', subtitle: 'Tablero Principal'),
      _FilterOption(id: 'sim_plc_1b', label: 'PLC Cubas Popa', subtitle: 'Sala de Máquinas'),
    ],
    'sim_barco_2': [
      _FilterOption(id: 'sim_plc_2a', label: 'PLC Refrigeración A', subtitle: 'Cubierta Inferior'),
      _FilterOption(id: 'sim_plc_2b', label: 'PLC Refrigeración B', subtitle: 'Bodega Central'),
    ],
    'sim_barco_3': [
      _FilterOption(id: 'sim_plc_3a', label: 'PLC Control Térmico', subtitle: 'Puente de Mando'),
    ],
  };

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.selectedCategory;
    final now = DateTime.now();
    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    _startDate = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 26));

    _syncDefaultFilters();
    _dashboardController.fetchDashboardControl();
    _loadBarcosAndPlcs();
  }

  Future<void> _loadBarcosAndPlcs() async {
    final user = _authController.currentUser;
    if (user == null) return;
    await _typePlcController.loadDataForUser(user.id);
    if (mounted) {
      setState(() {
        _syncDefaultFilters();
      });
    }
  }

  List<TipoModel> get _realBarcos => _typePlcController.tipos
      .where((t) => t.tipo.toLowerCase() == 'barco')
      .toList();

  List<_FilterOption> get _barcoOptions {
    final real = _realBarcos;
    if (real.isNotEmpty) {
      return real
          .map((b) => _FilterOption(id: b.id, label: b.nombre, subtitle: b.displayTipo))
          .toList();
    }
    return _simulatedBarcos;
  }

  List<_FilterOption> get _plcOptions {
    final realBarcos = _realBarcos;
    if (realBarcos.isNotEmpty && _selectedBarcoId != null) {
      final List<PLCModel> plcs = _typePlcController.plcs
          .where((p) => p.tipoId == _selectedBarcoId)
          .toList();
      if (plcs.isNotEmpty) {
        return plcs
            .map((p) => _FilterOption(id: p.id, label: p.nombre, subtitle: p.ubicacion))
            .toList();
      }
      return const [
        _FilterOption(id: 'sim_plc_default', label: 'PLC Cubas Principal (Simulado)', subtitle: 'Sala de Máquinas'),
      ];
    }
    return _simulatedPlcsByBarco[_selectedBarcoId] ?? _simulatedPlcsByBarco['sim_barco_1']!;
  }

  void _syncDefaultFilters() {
    final barcos = _barcoOptions;
    if (_selectedBarcoId == null || !barcos.any((b) => b.id == _selectedBarcoId)) {
      _selectedBarcoId = barcos.isNotEmpty ? barcos.first.id : null;
    }
    final plcs = _plcOptions;
    if (_selectedPlcId == null || !plcs.any((p) => p.id == _selectedPlcId)) {
      _selectedPlcId = plcs.isNotEmpty ? plcs.first.id : null;
    }
  }

  @override
  void didUpdateWidget(covariant ResumenBarcoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory) {
      setState(() {
        _selectedCategory = widget.selectedCategory;
      });
    }
  }

  String get _categoryDisplayLabel {
    switch ((_selectedCategory ?? '').toLowerCase()) {
      case 'barco':
        return 'Barco';
      case 'industria':
        return 'Industria';
      case 'camaronera':
        return 'Camaronera';
      default:
        return '';
    }
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: _endDate,
      helpText: 'Seleccionar fecha de inicio',
    );
    if (picked != null) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
        _hoveredIndex = null;
      });
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Seleccionar fecha de fin',
    );
    if (picked != null) {
      setState(() {
        _endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        _hoveredIndex = null;
      });
    }
  }

  // Genera una serie simulada realista de temperaturas de cubas (-25 °C a 25 °C)
  // adaptada al barco, PLC y rango de fechas seleccionado.
  List<_CubaTempPoint> _generateSimulatedTemperatures() {
    const int totalPoints = 180;
    final totalDurationMs = math.max(
      const Duration(hours: 1).inMilliseconds,
      _endDate.difference(_startDate).inMilliseconds,
    );

    final seedSource = '${_selectedBarcoId ?? ''}_${_selectedPlcId ?? ''}';
    int seed = 0;
    for (final code in seedSource.codeUnits) {
      seed = (seed * 31 + code) & 0x7fffffff;
    }
    final rng = math.Random(seed);
    final double offset1 = (rng.nextDouble() - 0.5) * 1.6;
    final double offset2 = (rng.nextDouble() - 0.5) * 1.6;

    // Puntos de control basados en el comportamiento real de temperaturas de cubas
    // (fracción de tiempo 0.0 -> 1.0, valor en °C)
    const cuba1Keyframes = <(double, double)>[
      (0.00, -4.3),
      (0.03, -1.2),
      (0.05, -5.0),
      (0.062, -5.0),
      (0.068, 13.8),
      (0.075, 13.6),
      (0.079, -13.5),
      (0.11, -15.4),
      (0.14, -14.2),
      (0.18, -15.3),
      (0.20, -13.4),
      (0.26, -14.2),
      (0.32, -15.8),
      (0.40, -15.7),
      (0.45, -16.8),
      (0.55, -16.4),
      (0.60, -14.6),
      (0.625, -15.2),
      (0.630, 10.2),
      (0.638, 6.2),
      (0.642, -13.2),
      (0.655, -13.6),
      (0.662, -1.5),
      (0.678, -5.8),
      (0.71, -8.1),
      (0.76, -14.6),
      (0.84, -14.4),
      (0.90, -16.2),
      (0.96, -17.9),
      (1.00, -17.8),
    ];

    const cuba2Keyframes = <(double, double)>[
      (0.00, 2.8),
      (0.03, -7.2),
      (0.06, -12.8),
      (0.073, -12.5),
      (0.078, 13.0),
      (0.095, 10.4),
      (0.105, 10.8),
      (0.110, 19.6),
      (0.130, 18.2),
      (0.142, 20.8),
      (0.150, 20.1),
      (0.155, -7.4),
      (0.175, -14.8),
      (0.180, -7.2),
      (0.205, -8.3),
      (0.23, -12.1),
      (0.29, -13.4),
      (0.33, -15.6),
      (0.39, -15.5),
      (0.415, -18.8),
      (0.45, -19.8),
      (0.54, -19.3),
      (0.59, -17.3),
      (0.62, -18.0),
      (0.652, -15.4),
      (0.660, 1.8),
      (0.672, -7.0),
      (0.71, -10.5),
      (0.75, -14.3),
      (0.82, -14.1),
      (0.91, -14.2),
      (0.96, -15.2),
      (1.00, -13.8),
    ];

    double interpolate(List<(double, double)> frames, double t) {
      if (t <= frames.first.$1) return frames.first.$2;
      if (t >= frames.last.$1) return frames.last.$2;
      for (int i = 0; i < frames.length - 1; i++) {
        final a = frames[i];
        final b = frames[i + 1];
        if (t >= a.$1 && t <= b.$1) {
          final span = b.$1 - a.$1;
          final localT = span == 0 ? 0.0 : (t - a.$1) / span;
          return a.$2 + (b.$2 - a.$2) * localT;
        }
      }
      return frames.last.$2;
    }

    final points = <_CubaTempPoint>[];
    for (int i = 0; i < totalPoints; i++) {
      final t = i / (totalPoints - 1);
      final ts = _startDate.add(Duration(milliseconds: (totalDurationMs * t).round()));
      final noise1 = (rng.nextDouble() - 0.5) * 0.7;
      final noise2 = (rng.nextDouble() - 0.5) * 0.7;

      final v1 = (interpolate(cuba1Keyframes, t) + offset1 + noise1).clamp(-24.5, 24.5);
      final v2 = (interpolate(cuba2Keyframes, t) + offset2 + noise2).clamp(-24.5, 24.5);

      points.add(_CubaTempPoint(timestamp: ts, cuba1: v1, cuba2: v2));
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Encabezado con selector de periodo
          _buildHeader(),
          const SizedBox(height: 10),

          // Tarjetas Bento de Métricas Clave (KPIs)
          _buildKpiMetricsGrid(),
          const SizedBox(height: 10),

          // Filtros de Barco, PLC y Rango de Fechas
          _buildFiltersBar(),
          const SizedBox(height: 10),

          // Gráfico de Temperaturas de Cubas (estilo dashboard_overview_page)
          _buildTemperaturasCubasSection(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // ==========================================
  // ENCABEZADO
  // ==========================================
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _categoryDisplayLabel.isEmpty
                    ? 'RESUMEN OPERATIVO'
                    : 'RESUMEN OPERATIVO - ${_categoryDisplayLabel.toUpperCase()}',
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeDisplay,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Monitoreo gráfico integral de controladores, consumo y eventos del sistema.',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  color: AppColors.onSurfaceVariant,
                  fontFamily: AppConstants.fontFamilyBody,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Selector de período interactivo
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: ['Semanal', 'Mensual', 'Anual'].map((period) {
              final isSelected = _selectedPeriod == period;
              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedPeriod = period;
                    final now = DateTime.now();
                    _endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
                    final days = period == 'Semanal'
                        ? 7
                        : period == 'Anual'
                            ? 365
                            : 26;
                    _startDate = DateTime(now.year, now.month, now.day).subtract(Duration(days: days));
                    _hoveredIndex = null;
                  });
                },
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  ),
                  child: Text(
                    period,
                    style: TextStyle(
                      fontSize: AppConstants.fontSizeSmall,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? AppColors.onPrimary : AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // KPI METRICS BENTO GRID
  // ==========================================
  Widget _buildKpiMetricsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final isTablet = constraints.maxWidth > 600 && !isWide;

        final cards = [
          _buildKpiCard(
            title: 'HORAS DE OPERACIÓN',
            value: _selectedPeriod == 'Semanal' ? '164.2 hrs' : _selectedPeriod == 'Mensual' ? '718.5 hrs' : '8,620 hrs',
            icon: Icons.timer_outlined,
            color: AppColors.primary,
            trend: '+8.4%',
            trendPositive: true,
            subtitle: 'vs período anterior',
          ),
          _buildKpiCard(
            title: 'EFICIENCIA GENERAL',
            value: '96.8%',
            icon: Icons.speed_outlined,
            color: const Color(0xFF059669),
            trend: '+1.2%',
            trendPositive: true,
            subtitle: 'rendimiento óptimo',
          ),
          _buildKpiCard(
            title: 'CONSUMO ENERGÉTICO',
            value: _selectedPeriod == 'Semanal' ? '3,410 kWh' : _selectedPeriod == 'Mensual' ? '14,850 kWh' : '178,200 kWh',
            icon: Icons.bolt_outlined,
            color: const Color(0xFFD97706),
            trend: '-3.5%',
            trendPositive: true,
            subtitle: 'ahorro activo',
          ),
          _buildKpiCard(
            title: 'ALERTAS / TELEMETRÍA',
            value: _selectedPeriod == 'Semanal' ? '12 eventos' : _selectedPeriod == 'Mensual' ? '48 eventos' : '512 eventos',
            icon: Icons.notifications_active_outlined,
            color: const Color(0xFF6366F1),
            trend: '0 críticas',
            trendPositive: true,
            subtitle: 'estabilidad 100%',
          ),
        ];

        if (isWide) {
          return Row(
            children: cards
                .map((c) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: c,
                      ),
                    ))
                .toList(),
          );
        } else if (isTablet) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          );
        } else {
          return Column(
            children: cards
                .map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: c,
                    ))
                .toList(),
          );
        }
      },
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String trend,
    required bool trendPositive,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 0.8,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: color),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: AppConstants.fontSizeDisplay,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: AppConstants.fontFamilyHeading,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (trendPositive ? const Color(0xFF059669) : AppColors.error).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Text(
                  trend,
                  style: TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    fontWeight: FontWeight.bold,
                    color: trendPositive ? const Color(0xFF059669) : AppColors.error,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  style: const TextStyle(fontSize: AppConstants.fontSizeSmall, color: AppColors.outline),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // FILTROS: BARCO, PLC Y RANGO DE FECHAS
  // ==========================================
  Widget _buildFiltersBar() {
    final barcos = _barcoOptions;
    final plcs = _plcOptions;

    final barcoField = _buildFilterField(
      label: 'Barco',
      icon: Icons.directions_boat_outlined,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: barcos.any((b) => b.id == _selectedBarcoId) ? _selectedBarcoId : null,
          isExpanded: true,
          isDense: true,
          items: barcos.map((b) {
            return DropdownMenuItem<String>(
              value: b.id,
              child: Text(
                b.label,
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontFamily: AppConstants.fontFamilyBody,
                  color: AppColors.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedBarcoId = val;
                final nextPlcs = _plcOptions;
                _selectedPlcId = nextPlcs.isNotEmpty ? nextPlcs.first.id : null;
                _hoveredIndex = null;
              });
            }
          },
        ),
      ),
    );

    final plcField = _buildFilterField(
      label: 'PLC',
      icon: Icons.memory_outlined,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: plcs.any((p) => p.id == _selectedPlcId) ? _selectedPlcId : null,
          isExpanded: true,
          isDense: true,
          items: plcs.map((p) {
            return DropdownMenuItem<String>(
              value: p.id,
              child: Text(
                p.subtitle.isNotEmpty ? '${p.label} (${p.subtitle})' : p.label,
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontFamily: AppConstants.fontFamilyBody,
                  color: AppColors.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedPlcId = val;
                _hoveredIndex = null;
              });
            }
          },
        ),
      ),
    );

    final startDateField = _buildFilterField(
      label: 'Fecha Inicio',
      icon: Icons.calendar_today_outlined,
      child: InkWell(
        onTap: _pickStartDate,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatDate(_startDate),
              style: const TextStyle(
                fontSize: AppConstants.fontSizeBody,
                fontFamily: AppConstants.fontFamilyBody,
                color: AppColors.onSurface,
              ),
            ),
            const Icon(Icons.date_range_outlined, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    );

    final endDateField = _buildFilterField(
      label: 'Fecha Fin',
      icon: Icons.event_outlined,
      child: InkWell(
        onTap: _pickEndDate,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatDate(_endDate),
              style: const TextStyle(
                fontSize: AppConstants.fontSizeBody,
                fontFamily: AppConstants.fontFamilyBody,
                color: AppColors.onSurface,
              ),
            ),
            const Icon(Icons.date_range_outlined, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 900;
          final isTablet = constraints.maxWidth > 560 && !isWide;

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(flex: 3, child: barcoField),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(flex: 3, child: plcField),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(flex: 2, child: startDateField),
                const SizedBox(width: AppConstants.spacingMd),
                Expanded(flex: 2, child: endDateField),
              ],
            );
          } else if (isTablet) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: barcoField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(child: plcField),
                  ],
                ),
                const SizedBox(height: AppConstants.spacingMd),
                Row(
                  children: [
                    Expanded(child: startDateField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(child: endDateField),
                  ],
                ),
              ],
            );
          } else {
            return Column(
              children: [
                barcoField,
                const SizedBox(height: AppConstants.spacingSm),
                plcField,
                const SizedBox(height: AppConstants.spacingSm),
                Row(
                  children: [
                    Expanded(child: startDateField),
                    const SizedBox(width: AppConstants.spacingSm),
                    Expanded(child: endDateField),
                  ],
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildFilterField({
    required String label,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: AppConstants.fontSizeSmall,
                fontWeight: FontWeight.bold,
                color: AppColors.onSurface,
                fontFamily: AppConstants.fontFamilyBody,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 44,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: child,
        ),
      ],
    );
  }

  // ==========================================
  // GRÁFICO: TEMPERATURAS DE CUBAS
  // ==========================================
  Widget _buildTemperaturasCubasSection() {
    final points = _generateSimulatedTemperatures();
    final selectedBarco = _barcoOptions.firstWhere(
      (b) => b.id == _selectedBarcoId,
      orElse: () => _barcoOptions.first,
    );
    final selectedPlc = _plcOptions.firstWhere(
      (p) => p.id == _selectedPlcId,
      orElse: () => _plcOptions.first,
    );

    const cuba1Color = Color(0xFF4B89C8);
    const cuba2Color = Color(0xFFE07A38);

    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado del contenedor (misma estructura que dashboard_overview_page)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: const Icon(Icons.thermostat_outlined, size: 18, color: AppColors.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Temperaturas de cubas',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeBody,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    Text(
                      '${selectedBarco.label} • ${selectedPlc.label} • ${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
                      style: const TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyBody,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _buildLegendBadge('Cuba 1', cuba1Color),
                  _buildLegendBadge('Cuba 2', cuba2Color),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 12),

          // Área del gráfico interactivo
          SizedBox(
            height: 370,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                const leftPad = 62.0;
                const rightPad = 16.0;
                const topPad = 24.0;
                const bottomPad = 82.0;
                final plotWidth = math.max(1.0, constraints.maxWidth - leftPad - rightPad);

                void updateHover(Offset localPosition) {
                  final dx = localPosition.dx - leftPad;
                  if (dx < 0 || dx > plotWidth) {
                    if (_hoveredIndex != null) setState(() => _hoveredIndex = null);
                    return;
                  }
                  final idx = ((dx / plotWidth) * (points.length - 1))
                      .round()
                      .clamp(0, points.length - 1);
                  if (_hoveredIndex != idx) {
                    setState(() => _hoveredIndex = idx);
                  }
                }

                return MouseRegion(
                  onHover: (event) => updateHover(event.localPosition),
                  onExit: (_) {
                    if (_hoveredIndex != null) {
                      setState(() => _hoveredIndex = null);
                    }
                  },
                  child: GestureDetector(
                    onTapDown: (d) => updateHover(d.localPosition),
                    onHorizontalDragUpdate: (d) => updateHover(d.localPosition),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CustomPaint(
                          size: Size(constraints.maxWidth, 370),
                          painter: _TemperaturasCubasPainter(
                            points: points,
                            cuba1Color: cuba1Color,
                            cuba2Color: cuba2Color,
                            hoveredIndex: _hoveredIndex,
                            leftPad: leftPad,
                            rightPad: rightPad,
                            topPad: topPad,
                            bottomPad: bottomPad,
                          ),
                        ),
                        if (_hoveredIndex != null && _hoveredIndex! < points.length)
                          _buildFloatingTooltip(
                            point: points[_hoveredIndex!],
                            index: _hoveredIndex!,
                            total: points.length,
                            maxWidth: constraints.maxWidth,
                            leftPad: leftPad,
                            plotWidth: plotWidth,
                            cuba1Color: cuba1Color,
                            cuba2Color: cuba2Color,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendBadge(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurfaceVariant,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingTooltip({
    required _CubaTempPoint point,
    required int index,
    required int total,
    required double maxWidth,
    required double leftPad,
    required double plotWidth,
    required Color cuba1Color,
    required Color cuba2Color,
  }) {
    final x = leftPad + (index / math.max(1, total - 1)) * plotWidth;
    const tooltipWidth = 178.0;
    final showLeft = x + tooltipWidth + 16 > maxWidth;
    final leftPos = showLeft ? math.max(leftPad, x - tooltipWidth - 12) : x + 12;

    final d = point.timestamp;
    final dateStr = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final timeStr =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';

    return Positioned(
      left: leftPos,
      top: 12,
      child: IgnorePointer(
        child: Container(
          width: tooltipWidth,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            border: Border.all(color: AppColors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$dateStr  $timeStr',
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeSmall,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: cuba1Color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(
                    'Cuba 1: ${point.cuba1.toStringAsFixed(1)} °C',
                    style: const TextStyle(
                      fontSize: AppConstants.fontSizeSmall,
                      color: AppColors.onSurfaceVariant,
                      fontFamily: AppConstants.fontFamilyBody,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: cuba2Color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(
                    'Cuba 2: ${point.cuba2.toStringAsFixed(1)} °C',
                    style: const TextStyle(
                      fontSize: AppConstants.fontSizeSmall,
                      color: AppColors.onSurfaceVariant,
                      fontFamily: AppConstants.fontFamilyBody,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemperaturasCubasPainter extends CustomPainter {
  final List<_CubaTempPoint> points;
  final Color cuba1Color;
  final Color cuba2Color;
  final int? hoveredIndex;
  final double leftPad;
  final double rightPad;
  final double topPad;
  final double bottomPad;

  static const double _minY = -25.0;
  static const double _maxY = 25.0;

  const _TemperaturasCubasPainter({
    required this.points,
    required this.cuba1Color,
    required this.cuba2Color,
    required this.hoveredIndex,
    required this.leftPad,
    required this.rightPad,
    required this.topPad,
    required this.bottomPad,
  });

  double _yForValue(double value, double plotHeight) {
    final normalized = (value - _minY) / (_maxY - _minY);
    return topPad + plotHeight * (1.0 - normalized);
  }

  double _xForIndex(int index, double plotWidth) {
    if (points.length <= 1) return leftPad;
    return leftPad + (index / (points.length - 1)) * plotWidth;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final plotWidth = math.max(1.0, size.width - leftPad - rightPad);
    final plotHeight = math.max(1.0, size.height - topPad - bottomPad);
    final zeroY = _yForValue(0.0, plotHeight);

    // 1. Título centrado sobre el gráfico (como en el diseño de referencia)
    final chartTitlePainter = TextPainter(
      text: const TextSpan(
        text: 'Temperaturas de cubas',
        style: TextStyle(
          fontSize: AppConstants.fontSizeBody,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurfaceVariant,
          fontFamily: AppConstants.fontFamilyHeading,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    chartTitlePainter.paint(
      canvas,
      Offset(leftPad + (plotWidth - chartTitlePainter.width) / 2, 0),
    );

    // 2. Cuadrícula horizontal y etiquetas eje Y (-25 a 25 cada 5 °C)
    final gridPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.45)
      ..strokeWidth = 0.8;

    final zeroAxisPaint = Paint()
      ..color = AppColors.onSurfaceVariant.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;

    for (int temp = -25; temp <= 25; temp += 5) {
      final y = _yForValue(temp.toDouble(), plotHeight);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + plotWidth, y),
        temp == 0 ? zeroAxisPaint : gridPaint,
      );

      final yLabel = TextPainter(
        text: TextSpan(
          text: '$temp',
          style: const TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            color: AppColors.onSurfaceVariant,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      yLabel.paint(
        canvas,
        Offset(leftPad - yLabel.width - 8, y - yLabel.height / 2),
      );
    }

    // Etiqueta vertical del eje Y ("TEMPERATURAS °C")
    final yAxisTitle = TextPainter(
      text: const TextSpan(
        text: 'TEMPERATURAS °C',
        style: TextStyle(
          fontSize: AppConstants.fontSizeSmall,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurfaceVariant,
          fontFamily: AppConstants.fontFamilyBody,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(14, topPad + plotHeight / 2 + yAxisTitle.width / 2);
    canvas.rotate(-math.pi / 2);
    yAxisTitle.paint(canvas, Offset.zero);
    canvas.restore();

    // 3. Líneas verticales sutiles desde 0 °C hacia las curvas (estilo gráfico de cubas)
    final dropLinePaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.5)
      ..strokeWidth = 0.8;

    for (int i = 0; i < points.length; i++) {
      final x = _xForIndex(i, plotWidth);
      final y1 = _yForValue(points[i].cuba1, plotHeight);
      final y2 = _yForValue(points[i].cuba2, plotHeight);
      final topY = math.min(zeroY, math.min(y1, y2));
      final bottomY = math.max(zeroY, math.max(y1, y2));
      canvas.drawLine(Offset(x, topY), Offset(x, bottomY), dropLinePaint);
    }

    // 4. Trazado de las dos líneas de temperatura (Cuba 1 Azul, Cuba 2 Naranja)
    final path1 = Path();
    final path2 = Path();

    for (int i = 0; i < points.length; i++) {
      final x = _xForIndex(i, plotWidth);
      final y1 = _yForValue(points[i].cuba1, plotHeight);
      final y2 = _yForValue(points[i].cuba2, plotHeight);
      if (i == 0) {
        path1.moveTo(x, y1);
        path2.moveTo(x, y2);
      } else {
        path1.lineTo(x, y1);
        path2.lineTo(x, y2);
      }
    }

    final line1Paint = Paint()
      ..color = cuba1Color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final line2Paint = Paint()
      ..color = cuba2Color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path1, line1Paint);
    canvas.drawPath(path2, line2Paint);

    // 5. Eje X: marcas de hora rotadas + fechas por día debajo
    final bottomLineY = topPad + plotHeight;
    final maxTicks = math.max(6, (plotWidth / 34).floor()).clamp(6, 28);
    final step = math.max(1, (points.length / maxTicks).ceil());
    String? lastDrawnDate;

    final dividerPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.7)
      ..strokeWidth = 0.8;

    for (int i = 0; i < points.length; i += step) {
      final x = _xForIndex(i, plotWidth);
      final ts = points[i].timestamp;
      final timeLabel =
          '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}:${ts.second.toString().padLeft(2, '0')}';

      final tp = TextPainter(
        text: TextSpan(
          text: timeLabel,
          style: const TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            color: AppColors.onSurfaceVariant,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(x - tp.height / 2, bottomLineY + tp.width + 6);
      canvas.rotate(-math.pi / 2);
      tp.paint(canvas, Offset.zero);
      canvas.restore();

      final dateKey = '${ts.day}/${ts.month}';
      if (dateKey != lastDrawnDate) {
        lastDrawnDate = dateKey;
        canvas.drawLine(
          Offset(x, bottomLineY + 60),
          Offset(x, bottomLineY + 76),
          dividerPaint,
        );
        final dp = TextPainter(
          text: TextSpan(
            text: dateKey,
            style: const TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
              fontFamily: AppConstants.fontFamilyBody,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        if (x + dp.width < size.width - 4) {
          dp.paint(canvas, Offset(x + 4, bottomLineY + 62));
        }
      }
    }

    // 6. Indicador interactivo (crosshair + puntos activos)
    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < points.length) {
      final idx = hoveredIndex!;
      final x = _xForIndex(idx, plotWidth);
      final y1 = _yForValue(points[idx].cuba1, plotHeight);
      final y2 = _yForValue(points[idx].cuba2, plotHeight);

      final crosshairPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, topPad), Offset(x, bottomLineY), crosshairPaint);

      final haloPaint = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(x, y1), 5.5, haloPaint);
      canvas.drawCircle(Offset(x, y1), 4.0, Paint()..color = cuba1Color);

      canvas.drawCircle(Offset(x, y2), 5.5, haloPaint);
      canvas.drawCircle(Offset(x, y2), 4.0, Paint()..color = cuba2Color);
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturasCubasPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.cuba1Color != cuba1Color ||
        oldDelegate.cuba2Color != cuba2Color;
  }
}
