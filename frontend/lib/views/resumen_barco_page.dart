import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/dashboard_controller.dart';
import 'package:frontend/controllers/type_plc_controller.dart';
import 'package:frontend/models/plc_model.dart';
import 'package:frontend/models/tipo_model.dart';

class _CubaRecord {
  final DateTime timestamp;
  final Map<String, double> readings; // 'Babor 1'..'Babor N', 'Estribor 1'..'Estribor N'

  const _CubaRecord({
    required this.timestamp,
    required this.readings,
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

  // Filtros de Barco, PLC, Fecha+Hora Inicio/Fin y Cubas (Babor / Estribor)
  String? _selectedBarcoId;
  String? _selectedPlcId;
  late DateTime _startDateTime;
  late DateTime _endDateTime;
  final Set<String> _selectedSensors = {};

  // Estado interactivo del gráfico y paginación de la tabla BR / ER
  int? _hoveredIndex;
  int _tablePage = 0;
  int _recordsPerPage = 3;

  // Paleta profesional de colores para hasta 10 Babor (fríos) y 10 Estribor (cálidos)
  static const List<Color> _baborPalette = [
    Color(0xFF4B89C8), // Babor 1 (azul principal)
    Color(0xFF0284C7), // Babor 2
    Color(0xFF0EA5E9), // Babor 3
    Color(0xFF0891B2), // Babor 4
    Color(0xFF0D9488), // Babor 5
    Color(0xFF2563EB), // Babor 6
    Color(0xFF4F46E5), // Babor 7
    Color(0xFF7C3AED), // Babor 8
    Color(0xFF0369A1), // Babor 9
    Color(0xFF1D4ED8), // Babor 10
  ];

  static const List<Color> _estriborPalette = [
    Color(0xFFE07A38), // Estribor 1 (naranja principal)
    Color(0xFFD97706), // Estribor 2
    Color(0xFFEA580C), // Estribor 3
    Color(0xFFDC2626), // Estribor 4
    Color(0xFFE11D48), // Estribor 5
    Color(0xFFDB2777), // Estribor 6
    Color(0xFFCA8A04), // Estribor 7
    Color(0xFF059669), // Estribor 8
    Color(0xFF65A30D), // Estribor 9
    Color(0xFFB45309), // Estribor 10
  ];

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
    _endDateTime = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _startDateTime = DateTime(now.year, now.month, now.day, 0, 0).subtract(const Duration(days: 3));

    _syncDefaultFilters(resetSensors: true);
    _dashboardController.fetchDashboardControl();
    _loadBarcosAndPlcs();
  }

  Future<void> _loadBarcosAndPlcs() async {
    final user = _authController.currentUser;
    if (user == null) return;
    await _typePlcController.loadDataForUser(user.id);
    if (mounted) {
      setState(() {
        _syncDefaultFilters(resetSensors: _selectedSensors.isEmpty);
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

  // Cantidad de pares Babor/Estribor disponibles en la data del PLC seleccionado (ej. 1..10 o 1..9)
  int get _cubaCountForCurrentPlc {
    final plcId = _selectedPlcId ?? '';
    if (plcId.endsWith('b')) return 9;
    return 10;
  }

  List<String> get _availableBaborSensors =>
      List.generate(_cubaCountForCurrentPlc, (i) => 'Babor ${i + 1}');

  List<String> get _availableEstriborSensors =>
      List.generate(_cubaCountForCurrentPlc, (i) => 'Estribor ${i + 1}');

  List<String> get _allAvailableSensors => [
        ..._availableBaborSensors,
        ..._availableEstriborSensors,
      ];

  List<String> get _orderedSelectedSensors {
    return _allAvailableSensors.where(_selectedSensors.contains).toList();
  }

  Color _colorForSensor(String sensor) {
    final parts = sensor.split(' ');
    final idx = (parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1) - 1;
    if (sensor.startsWith('Babor')) {
      return _baborPalette[idx % _baborPalette.length];
    }
    return _estriborPalette[idx % _estriborPalette.length];
  }

  void _syncDefaultFilters({bool resetSensors = false}) {
    final barcos = _barcoOptions;
    if (_selectedBarcoId == null || !barcos.any((b) => b.id == _selectedBarcoId)) {
      _selectedBarcoId = barcos.isNotEmpty ? barcos.first.id : null;
    }
    final plcs = _plcOptions;
    if (_selectedPlcId == null || !plcs.any((p) => p.id == _selectedPlcId)) {
      _selectedPlcId = plcs.isNotEmpty ? plcs.first.id : null;
    }

    final validSensors = _allAvailableSensors.toSet();
    _selectedSensors.removeWhere((s) => !validSensors.contains(s));
    if (resetSensors || _selectedSensors.isEmpty) {
      _selectedSensors
        ..clear()
        ..addAll(validSensors);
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

  String _formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $h:$min';
  }

  String _formatTableHeaderDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d-$m-${dt.year}';
  }

  String _formatTableHeaderTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${h}H$min';
  }

  String _formatTempCell(double? value) {
    if (value == null) return '-';
    final sign = value >= 0 ? '+' : '-';
    final absVal = value.abs();
    final intPart = absVal.floor().toString().padLeft(2, '0');
    final decPart = ((absVal - absVal.floor()) * 10).round();
    if (decPart == 10) {
      final roundedInt = (absVal.floor() + 1).toString().padLeft(2, '0');
      return '$sign $roundedInt.0 °C';
    }
    return '$sign $intPart.$decPart °C';
  }

  Future<void> _pickStartDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _startDateTime,
      firstDate: DateTime(2020),
      lastDate: _endDateTime,
      helpText: 'Seleccionar fecha de inicio',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startDateTime),
      helpText: 'Seleccionar hora de inicio',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (pickedTime == null || !mounted) return;

    final candidate = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      _startDateTime = candidate.isAfter(_endDateTime) ? _endDateTime : candidate;
      _hoveredIndex = null;
      _tablePage = 0;
    });
  }

  Future<void> _pickEndDateTime() async {
    final initial = _endDateTime.isBefore(_startDateTime) ? _startDateTime : _endDateTime;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(_startDateTime.year, _startDateTime.month, _startDateTime.day),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Seleccionar fecha de fin',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_endDateTime),
      helpText: 'Seleccionar hora de fin',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (pickedTime == null || !mounted) return;

    final candidate = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      _endDateTime = candidate.isBefore(_startDateTime) ? _startDateTime : candidate;
      _hoveredIndex = null;
      _tablePage = 0;
    });
  }

  // Genera registros simulados horarios con la estructura de BD:
  // FECHA, HORA, Babor 1..N, Estribor 1..N, filtrados por _startDateTime.._endDateTime.
  List<_CubaRecord> _generateSimulatedRecords() {
    final sensors = _allAvailableSensors;
    final totalDurationMinutes = math.max(
      60,
      _endDateTime.difference(_startDateTime).inMinutes,
    );

    // Muestreo horario por defecto; si el rango es muy amplio, ajustamos paso para mantener ~60..168 puntos fluidos
    final int stepMinutes = totalDurationMinutes <= 72 * 60
        ? 60
        : math.max(60, (totalDurationMinutes / 140).ceil());

    final seedSource = '${_selectedBarcoId ?? ''}_${_selectedPlcId ?? ''}';
    int baseSeed = 0;
    for (final code in seedSource.codeUnits) {
      baseSeed = (baseSeed * 31 + code) & 0x7fffffff;
    }

    // Temperaturas base realistas inspiradas en la data de cubas (algunas frías -16°C/-10°C, otras en carga +18°C/+28°C)
    final Map<String, double> sensorBase = {};
    final Map<String, double> sensorAmp = {};
    final Map<String, double> sensorPhase = {};
    final Map<String, bool> sensorCold = {};

    const baborBaselines = [18.7, -10.2, 20.5, -14.1, -10.4, 20.8, -14.3, 22.6, -10.8, 22.1];
    const estriborBaselines = [-15.9, -9.4, 15.2, -13.1, -9.2, 15.6, -13.4, 23.7, -9.8, 23.8];

    final rngInit = math.Random(baseSeed);
    for (int i = 0; i < _cubaCountForCurrentPlc; i++) {
      final bKey = 'Babor ${i + 1}';
      final eKey = 'Estribor ${i + 1}';

      final bBase = baborBaselines[i % baborBaselines.length] + (rngInit.nextDouble() - 0.5) * 1.4;
      final eBase = estriborBaselines[i % estriborBaselines.length] + (rngInit.nextDouble() - 0.5) * 1.4;

      sensorBase[bKey] = bBase;
      sensorBase[eKey] = eBase;
      sensorCold[bKey] = bBase < 0;
      sensorCold[eKey] = eBase < 0;
      sensorAmp[bKey] = 0.6 + rngInit.nextDouble() * 1.4;
      sensorAmp[eKey] = 0.6 + rngInit.nextDouble() * 1.4;
      sensorPhase[bKey] = rngInit.nextDouble() * math.pi * 2;
      sensorPhase[eKey] = rngInit.nextDouble() * math.pi * 2;
    }

    final records = <_CubaRecord>[];
    final rng = math.Random(baseSeed ^ 0x5A5A);

    DateTime cursor = DateTime(
      _startDateTime.year,
      _startDateTime.month,
      _startDateTime.day,
      _startDateTime.hour,
      _startDateTime.minute,
      12,
    );

    int idx = 0;
    while (!cursor.isAfter(_endDateTime) && idx < 220) {
      final t = totalDurationMinutes == 0
          ? 0.0
          : cursor.difference(_startDateTime).inMinutes / totalDurationMinutes;

      final Map<String, double> readings = {};
      for (final s in sensors) {
        final base = sensorBase[s]!;
        final amp = sensorAmp[s]!;
        final phase = sensorPhase[s]!;
        final isCold = sensorCold[s]!;

        // Tendencia suave + micro fluctuación + pico puntual de deshielo en sensores fríos
        double val = base + math.sin(t * math.pi * 3 + phase) * amp + (rng.nextDouble() - 0.5) * 0.45;
        if (isCold && (t > 0.14 && t < 0.18 || t > 0.64 && t < 0.67)) {
          val += 11.5 * math.sin(((t % 0.05) / 0.05) * math.pi);
        }
        readings[s] = double.parse(val.clamp(-24.5, 29.5).toStringAsFixed(1));
      }

      records.add(_CubaRecord(timestamp: cursor, readings: readings));
      cursor = cursor.add(Duration(minutes: stepMinutes));
      idx++;
    }

    // Garantizar al menos 2 puntos para trazar la curva si el rango es muy corto
    if (records.length == 1) {
      final only = records.first;
      records.add(_CubaRecord(
        timestamp: _endDateTime.isAfter(only.timestamp)
            ? _endDateTime
            : only.timestamp.add(const Duration(minutes: 10)),
        readings: Map<String, double>.from(only.readings),
      ));
    }

    return records;
  }

  @override
  Widget build(BuildContext context) {
    final records = _generateSimulatedRecords();
    final selectedSensors = _orderedSelectedSensors;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Encabezado con selector de periodo
          _buildHeader(),
          const SizedBox(height: 10),

          // Filtros de Barco, PLC, Fecha y Hora Inicio/Fin, y Cubas (Babor/Estribor)
          _buildFiltersBar(),
          const SizedBox(height: 10),

          // Gráfico de Temperaturas de Cubas (estilo dashboard_overview_page)
          _buildTemperaturasCubasSection(records, selectedSensors),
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
                    _endDateTime = DateTime(now.year, now.month, now.day, now.hour, now.minute);
                    final days = period == 'Semanal'
                        ? 7
                        : period == 'Anual'
                            ? 365
                            : 26;
                    _startDateTime = DateTime(now.year, now.month, now.day, 0, 0).subtract(Duration(days: days));
                    _hoveredIndex = null;
                    _tablePage = 0;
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
  // FILTROS: BARCO, PLC, FECHA/HORA Y CUBAS (BABOR / ESTRIBOR)
  // ==========================================
  Widget _buildFiltersBar() {
    final barcos = _barcoOptions;
    final plcs = _plcOptions;
    final baborList = _availableBaborSensors;
    final estriborList = _availableEstriborSensors;
    final allSensors = _allAvailableSensors;

    final allSelected = _selectedSensors.length == allSensors.length;
    final allBaborSelected = baborList.every(_selectedSensors.contains);
    final allEstriborSelected = estriborList.every(_selectedSensors.contains);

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
                _syncDefaultFilters(resetSensors: true);
                _hoveredIndex = null;
                _tablePage = 0;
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
                _syncDefaultFilters(resetSensors: true);
                _hoveredIndex = null;
                _tablePage = 0;
              });
            }
          },
        ),
      ),
    );

    final startDateTimeField = _buildFilterField(
      label: 'Fecha y Hora Inicio',
      icon: Icons.schedule_outlined,
      child: InkWell(
        onTap: _pickStartDateTime,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _formatDateTime(_startDateTime),
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontFamily: AppConstants.fontFamilyBody,
                  color: AppColors.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.date_range_outlined, size: 16, color: AppColors.primary),
          ],
        ),
      ),
    );

    final endDateTimeField = _buildFilterField(
      label: 'Fecha y Hora Fin',
      icon: Icons.event_available_outlined,
      child: InkWell(
        onTap: _pickEndDateTime,
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _formatDateTime(_endDateTime),
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontFamily: AppConstants.fontFamilyBody,
                  color: AppColors.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 960;
              final isTablet = constraints.maxWidth > 560 && !isWide;

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(flex: 3, child: barcoField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(flex: 3, child: plcField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(flex: 3, child: startDateTimeField),
                    const SizedBox(width: AppConstants.spacingMd),
                    Expanded(flex: 3, child: endDateTimeField),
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
                        Expanded(child: startDateTimeField),
                        const SizedBox(width: AppConstants.spacingMd),
                        Expanded(child: endDateTimeField),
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
                    startDateTimeField,
                    const SizedBox(height: AppConstants.spacingSm),
                    endDateTimeField,
                  ],
                );
              }
            },
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 10),

          // Selector múltiple de Cubas (Babor y Estribor)
          Row(
            children: [
              const Icon(Icons.tune_outlined, size: 15, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Cubas a graficar (${_selectedSensors.length} de ${allSensors.length})',
                  style: const TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurface,
                    fontFamily: AppConstants.fontFamilyBody,
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _buildQuickFilterAction(
                    label: 'Todas',
                    active: allSelected,
                    onTap: () {
                      setState(() {
                        _selectedSensors
                          ..clear()
                          ..addAll(allSensors);
                        _hoveredIndex = null;
                      });
                    },
                  ),
                  _buildQuickFilterAction(
                    label: 'Solo Babor (BR)',
                    active: allBaborSelected && _selectedSensors.length == baborList.length,
                    onTap: () {
                      setState(() {
                        _selectedSensors
                          ..clear()
                          ..addAll(baborList);
                        _hoveredIndex = null;
                      });
                    },
                  ),
                  _buildQuickFilterAction(
                    label: 'Solo Estribor (ER)',
                    active: allEstriborSelected && _selectedSensors.length == estriborList.length,
                    onTap: () {
                      setState(() {
                        _selectedSensors
                          ..clear()
                          ..addAll(estriborList);
                        _hoveredIndex = null;
                      });
                    },
                  ),
                  _buildQuickFilterAction(
                    label: 'Limpiar',
                    active: _selectedSensors.isEmpty,
                    onTap: () {
                      setState(() {
                        _selectedSensors.clear();
                        _hoveredIndex = null;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Fila Babor (BR)
          _buildSensorGroupRow(
            groupTag: 'BR',
            sensors: baborList,
          ),
          const SizedBox(height: 6),

          // Fila Estribor (ER)
          _buildSensorGroupRow(
            groupTag: 'ER',
            sensors: estriborList,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickFilterAction({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          border: Border.all(
            color: active ? AppColors.primary : AppColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.onPrimary : AppColors.onSurfaceVariant,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
      ),
    );
  }

  Widget _buildSensorGroupRow({
    required String groupTag,
    required List<String> sensors,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          padding: const EdgeInsets.symmetric(vertical: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.secondaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          ),
          child: Text(
            groupTag,
            style: const TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              fontFamily: AppConstants.fontFamilyHeading,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: sensors.map((sensor) {
              final isSelected = _selectedSensors.contains(sensor);
              final color = _colorForSensor(sensor);
              return InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedSensors.remove(sensor);
                    } else {
                      _selectedSensors.add(sensor);
                    }
                    _hoveredIndex = null;
                  });
                },
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withValues(alpha: 0.14)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    border: Border.all(
                      color: isSelected ? color : AppColors.outlineVariant,
                      width: isSelected ? 1.2 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected ? color : AppColors.outline.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        sensor,
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeSmall,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? AppColors.onSurface : AppColors.onSurfaceVariant,
                          fontFamily: AppConstants.fontFamilyBody,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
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
  Widget _buildTemperaturasCubasSection(
    List<_CubaRecord> records,
    List<String> selectedSensors,
  ) {
    final selectedBarco = _barcoOptions.firstWhere(
      (b) => b.id == _selectedBarcoId,
      orElse: () => _barcoOptions.first,
    );
    final selectedPlc = _plcOptions.firstWhere(
      (p) => p.id == _selectedPlcId,
      orElse: () => _plcOptions.first,
    );

    final Map<String, Color> sensorColors = {
      for (final s in selectedSensors) s: _colorForSensor(s),
    };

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
                      '${selectedBarco.label} • ${selectedPlc.label} • ${_formatDateTime(_startDateTime)} - ${_formatDateTime(_endDateTime)}',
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
            ],
          ),
          if (selectedSensors.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: selectedSensors
                  .map((s) => _buildLegendBadge(s, sensorColors[s]!))
                  .toList(),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 12),

          if (selectedSensors.isEmpty)
            Container(
              height: 220,
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.thermostat_outlined, size: 40, color: AppColors.outline),
                  SizedBox(height: 8),
                  Text(
                    'Seleccione al menos una cuba (Babor o Estribor) en los filtros superiores para visualizar el gráfico.',
                    style: TextStyle(
                      fontSize: AppConstants.fontSizeBody,
                      color: AppColors.onSurfaceVariant,
                      fontFamily: AppConstants.fontFamilyBody,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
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
                    final idx = ((dx / plotWidth) * (records.length - 1))
                        .round()
                        .clamp(0, records.length - 1);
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
                              records: records,
                              selectedSensors: selectedSensors,
                              sensorColors: sensorColors,
                              hoveredIndex: _hoveredIndex,
                              leftPad: leftPad,
                              rightPad: rightPad,
                              topPad: topPad,
                              bottomPad: bottomPad,
                            ),
                          ),
                          if (_hoveredIndex != null && _hoveredIndex! < records.length)
                            _buildFloatingTooltip(
                              record: records[_hoveredIndex!],
                              selectedSensors: selectedSensors,
                              sensorColors: sensorColors,
                              index: _hoveredIndex!,
                              total: records.length,
                              maxWidth: constraints.maxWidth,
                              leftPad: leftPad,
                              plotWidth: plotWidth,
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
          width: 12,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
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
    required _CubaRecord record,
    required List<String> selectedSensors,
    required Map<String, Color> sensorColors,
    required int index,
    required int total,
    required double maxWidth,
    required double leftPad,
    required double plotWidth,
  }) {
    final x = leftPad + (index / math.max(1, total - 1)) * plotWidth;
    final bool twoColumns = selectedSensors.length > 6;
    final double tooltipWidth = twoColumns ? 290.0 : 185.0;
    final showLeft = x + tooltipWidth + 16 > maxWidth;
    final leftPos = showLeft ? math.max(leftPad, x - tooltipWidth - 12) : x + 12;

    final d = record.timestamp;
    final dateStr = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final timeStr =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';

    Widget buildItem(String sensor) {
      final val = record.readings[sensor];
      final color = sensorColors[sensor] ?? AppColors.primary;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$sensor: ${val != null ? '${val >= 0 ? '+' : ''}${val.toStringAsFixed(1)} °C' : '-'}',
              style: const TextStyle(
                fontSize: AppConstants.fontSizeSmall,
                color: AppColors.onSurfaceVariant,
                fontFamily: AppConstants.fontFamilyBody,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    return Positioned(
      left: leftPos,
      top: 10,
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
              const SizedBox(height: 5),
              if (!twoColumns)
                ...selectedSensors.map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: buildItem(s),
                    ))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: selectedSensors
                      .map((s) => SizedBox(width: 128, child: buildItem(s)))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }


  // Renderiza una tabla individual con el formato exacto de la imagen de referencia:
  //        TEMPERATURA DE CUBAS    dd-MM-yyyy    HHhMM
  //        |  1  |  2  |  3  | ... |  N  |
  //   | BR | +23 | -10 | +20 | ... | -10 |
  //   | ER | +24 | -09 | +15 | ... | -09 |
  Widget _buildSingleCubaMatrixTable({
    required _CubaRecord record,
    required List<int> cubaNumbers,
    required bool showBabor,
    required bool showEstribor,
  }) {
    const borderSide = BorderSide(color: AppColors.onSurfaceVariant, width: 0.9);
    const labelColWidth = 64.0;
    const dataColWidth = 92.0;

    Widget buildHeaderCell(String text) {
      return Container(
        width: dataColWidth,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.surfaceContainerLow,
          border: Border(
            top: borderSide,
            right: borderSide,
            bottom: borderSide,
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: AppConstants.fontSizeBody,
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
            fontFamily: AppConstants.fontFamilyHeading,
          ),
        ),
      );
    }

    Widget buildRowLabelCell(String label, {required bool drawTopBorder}) {
      return Container(
        width: labelColWidth,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          border: Border(
            top: drawTopBorder ? borderSide : BorderSide.none,
            left: borderSide,
            right: borderSide,
            bottom: borderSide,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: AppConstants.fontSizeBody,
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
            fontFamily: AppConstants.fontFamilyHeading,
          ),
        ),
      );
    }

    Widget buildValueCell(double? value, bool isSelected) {
      final bool isCold = value != null && value < 0;
      return Container(
        width: dataColWidth,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          border: const Border(
            right: borderSide,
            bottom: borderSide,
          ),
        ),
        child: Text(
          isSelected ? _formatTempCell(value) : '-',
          style: TextStyle(
            fontSize: AppConstants.fontSizeBody,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
            color: !isSelected
                ? AppColors.outline
                : isCold
                    ? AppColors.primary
                    : AppColors.onSurface,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encabezado estilo "TEMPERATURA DE CUBAS    21-12-2026    16H53"
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Wrap(
            spacing: 20,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'TEMPERATURA DE CUBAS',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                  fontFamily: AppConstants.fontFamilyHeading,
                  letterSpacing: 0.4,
                ),
              ),
              Text(
                _formatTableHeaderDate(record.timestamp),
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              Text(
                _formatTableHeaderTime(record.timestamp),
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeBody,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fila de números de cuba (celda superior izquierda vacía como en la referencia)
              Row(
                children: [
                  Container(
                    width: labelColWidth,
                    height: 32,
                    decoration: const BoxDecoration(
                      border: Border(right: borderSide),
                    ),
                  ),
                  ...cubaNumbers.map((n) => buildHeaderCell('$n')),
                ],
              ),
              // Fila BR (Babor)
              if (showBabor)
                Row(
                  children: [
                    buildRowLabelCell('BR', drawTopBorder: true),
                    ...cubaNumbers.map((n) {
                      final key = 'Babor $n';
                      final selected = _selectedSensors.contains(key);
                      return buildValueCell(record.readings[key], selected);
                    }),
                  ],
                ),
              // Fila ER (Estribor)
              if (showEstribor)
                Row(
                  children: [
                    buildRowLabelCell('ER', drawTopBorder: !showBabor),
                    ...cubaNumbers.map((n) {
                      final key = 'Estribor $n';
                      final selected = _selectedSensors.contains(key);
                      return buildValueCell(record.readings[key], selected);
                    }),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TemperaturasCubasPainter extends CustomPainter {
  final List<_CubaRecord> records;
  final List<String> selectedSensors;
  final Map<String, Color> sensorColors;
  final int? hoveredIndex;
  final double leftPad;
  final double rightPad;
  final double topPad;
  final double bottomPad;

  static const double _minY = -25.0;
  static const double _maxY = 30.0;

  const _TemperaturasCubasPainter({
    required this.records,
    required this.selectedSensors,
    required this.sensorColors,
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
    if (records.length <= 1) return leftPad;
    return leftPad + (index / (records.length - 1)) * plotWidth;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (records.isEmpty || selectedSensors.isEmpty) return;

    final plotWidth = math.max(1.0, size.width - leftPad - rightPad);
    final plotHeight = math.max(1.0, size.height - topPad - bottomPad);
    final zeroY = _yForValue(0.0, plotHeight);

    // 1. Título centrado sobre el gráfico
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

    // 2. Cuadrícula horizontal y etiquetas eje Y (-25 a 30 cada 5 °C)
    final gridPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.45)
      ..strokeWidth = 0.8;

    final zeroAxisPaint = Paint()
      ..color = AppColors.onSurfaceVariant.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;

    for (int temp = -25; temp <= 30; temp += 5) {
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

    // 3. Líneas verticales sutiles desde 0 °C hacia la envolvente de las curvas seleccionadas
    final dropLinePaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.45)
      ..strokeWidth = 0.7;

    for (int i = 0; i < records.length; i++) {
      final x = _xForIndex(i, plotWidth);
      double minYVal = zeroY;
      double maxYVal = zeroY;
      for (final sensor in selectedSensors) {
        final v = records[i].readings[sensor];
        if (v == null) continue;
        final y = _yForValue(v, plotHeight);
        if (y < minYVal) minYVal = y;
        if (y > maxYVal) maxYVal = y;
      }
      canvas.drawLine(Offset(x, minYVal), Offset(x, maxYVal), dropLinePaint);
    }

    // 4. Trazado de cada serie seleccionada (Babor / Estribor)
    final double lineWidth = selectedSensors.length <= 4 ? 2.2 : 1.7;
    for (final sensor in selectedSensors) {
      final path = Path();
      bool started = false;
      for (int i = 0; i < records.length; i++) {
        final v = records[i].readings[sensor];
        if (v == null) continue;
        final x = _xForIndex(i, plotWidth);
        final y = _yForValue(v, plotHeight);
        if (!started) {
          path.moveTo(x, y);
          started = true;
        } else {
          path.lineTo(x, y);
        }
      }

      if (started) {
        final linePaint = Paint()
          ..color = sensorColors[sensor] ?? AppColors.primary
          ..strokeWidth = lineWidth
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(path, linePaint);
      }
    }

    // 5. Eje X: marcas de hora rotadas + fechas por día debajo
    final bottomLineY = topPad + plotHeight;
    final maxTicks = math.max(6, (plotWidth / 34).floor()).clamp(6, 28);
    final step = math.max(1, (records.length / maxTicks).ceil());
    String? lastDrawnDate;

    final dividerPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.7)
      ..strokeWidth = 0.8;

    for (int i = 0; i < records.length; i += step) {
      final x = _xForIndex(i, plotWidth);
      final ts = records[i].timestamp;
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

    // 6. Indicador interactivo (crosshair + puntos activos de cada serie seleccionada)
    if (hoveredIndex != null && hoveredIndex! >= 0 && hoveredIndex! < records.length) {
      final idx = hoveredIndex!;
      final x = _xForIndex(idx, plotWidth);

      final crosshairPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(x, topPad), Offset(x, bottomLineY), crosshairPaint);

      final haloPaint = Paint()..color = Colors.white;
      for (final sensor in selectedSensors) {
        final v = records[idx].readings[sensor];
        if (v == null) continue;
        final y = _yForValue(v, plotHeight);
        final color = sensorColors[sensor] ?? AppColors.primary;
        canvas.drawCircle(Offset(x, y), 4.8, haloPaint);
        canvas.drawCircle(Offset(x, y), 3.4, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturasCubasPainter oldDelegate) {
    return oldDelegate.records != records ||
        oldDelegate.selectedSensors != selectedSensors ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}
