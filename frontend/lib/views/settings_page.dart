import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/config_controller.dart';
import 'package:frontend/controllers/auth_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _configController = ConfigController();
  final _authController = AuthController();

  final _rep1Titulo = TextEditingController();
  final _rep2Titulo = TextEditingController();
  final _rep3Titulo = TextEditingController();
  final _cantidadHoras = TextEditingController();

  bool _rep1Activo = false;
  bool _rep2Activo = false;
  bool _rep3Activo = false;

  String? _message;
  bool _isSuccess = false;
  DateTime? _lastSyncedAt;

  bool get loading => _configController.isLoading;

  // Seguimiento de estado original para detectar cambios sin guardar
  String _origHoras = '';
  String _origRep1Titulo = '';
  bool _origRep1Activo = false;
  String _origRep2Titulo = '';
  bool _origRep2Activo = false;
  String _origRep3Titulo = '';
  bool _origRep3Activo = false;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _rep1Titulo.dispose();
    _rep2Titulo.dispose();
    _rep3Titulo.dispose();
    _cantidadHoras.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    return _cantidadHoras.text != _origHoras ||
        _rep1Titulo.text != _origRep1Titulo ||
        _rep1Activo != _origRep1Activo ||
        _rep2Titulo.text != _origRep2Titulo ||
        _rep2Activo != _origRep2Activo ||
        _rep3Titulo.text != _origRep3Titulo ||
        _rep3Activo != _origRep3Activo;
  }

  int get _activeReportsCount {
    int count = 0;
    if (_rep1Activo) count++;
    if (_rep2Activo) count++;
    if (_rep3Activo) count++;
    return count;
  }

  num get _currentHoursNum {
    return num.tryParse(_cantidadHoras.text.trim()) ?? 0;
  }

  String _formatHoursReadable(num hours) {
    if (hours <= 0) return '0 horas';
    if (hours == 1) return '1 hora';
    if (hours < 24) return '$hours hrs';
    if (hours == 24) return '24 hrs (1 día)';
    if (hours % 24 == 0) {
      final dias = hours ~/ 24;
      if (dias == 7) return '168 hrs (1 semana)';
      if (dias == 30) return '$hours hrs (1 mes)';
      return '$hours hrs ($dias días)';
    }
    final diasDec = (hours / 24).toStringAsFixed(1);
    return '$hours hrs (~$diasDec días)';
  }

  Future<void> _loadConfig() async {
    final response = await _configController.getConfig();
    if (response.success && _configController.currentConfig != null) {
      final config = _configController.currentConfig!;
      if (!mounted) return;
      setState(() {
        final horas = config.cantidadHoras;
        final horasStr = horas is int || horas == horas.toInt()
            ? horas.toInt().toString()
            : horas.toString();

        _cantidadHoras.text = horasStr;
        _origHoras = horasStr;

        _rep1Titulo.text = config.reporte1['titulo'] ?? 'Reporte de Operaciones';
        _origRep1Titulo = _rep1Titulo.text;
        _rep1Activo = config.reporte1['activo'] ?? true;
        _origRep1Activo = _rep1Activo;

        _rep2Titulo.text = config.reporte2['titulo'] ?? 'Reporte de Eficiencia';
        _origRep2Titulo = _rep2Titulo.text;
        _rep2Activo = config.reporte2['activo'] ?? false;
        _origRep2Activo = _rep2Activo;

        _rep3Titulo.text = config.reporte3['titulo'] ?? 'Reporte de Mantenimiento';
        _origRep3Titulo = _rep3Titulo.text;
        _rep3Activo = config.reporte3['activo'] ?? true;
        _origRep3Activo = _rep3Activo;

        _lastSyncedAt = DateTime.now();
      });
    }
  }

  Future<void> _saveConfig() async {
    setState(() {
      _message = null;
    });

    final rep1 = {
      'titulo': _rep1Titulo.text.trim(),
      'activo': _rep1Activo,
    };
    final rep2 = {
      'titulo': _rep2Titulo.text.trim(),
      'activo': _rep2Activo,
    };
    final rep3 = {
      'titulo': _rep3Titulo.text.trim(),
      'activo': _rep3Activo,
    };
    final horas = num.tryParse(_cantidadHoras.text.trim()) ?? 0;

    final response = await _configController.updateConfig(
      reporte1: rep1,
      reporte2: rep2,
      reporte3: rep3,
      cantidadHoras: horas,
    );

    if (!mounted) return;
    setState(() {
      _isSuccess = response.success;
      _message = response.mensaje;
      if (response.success) {
        _origHoras = _cantidadHoras.text;
        _origRep1Titulo = _rep1Titulo.text;
        _origRep1Activo = _rep1Activo;
        _origRep2Titulo = _rep2Titulo.text;
        _origRep2Activo = _rep2Activo;
        _origRep3Titulo = _rep3Titulo.text;
        _origRep3Activo = _rep3Activo;
        _lastSyncedAt = DateTime.now();
      }
    });

    if (mounted && response.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Configuración guardada exitosamente en el servidor.',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: AppConstants.fontSizeBody),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _setHorasPreset(num value) {
    setState(() {
      _cantidadHoras.text = value is int || value == value.toInt()
          ? value.toInt().toString()
          : value.toString();
    });
  }

  void _adjustHoras(num delta) {
    final current = num.tryParse(_cantidadHoras.text.trim()) ?? 0;
    final next = (current + delta).clamp(1, 8760);
    setState(() {
      _cantidadHoras.text = next is int || next == next.toInt()
          ? next.toInt().toString()
          : next.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_person_outlined, size: 48, color: AppColors.primary),
              SizedBox(height: 12),
              Text(
                'Sesión requerida',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeTitle,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Inicie sesión para acceder y gestionar las configuraciones del sistema.',
                style: TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 1050;
        final isTablet = constraints.maxWidth > 650 && !isWide;
        final isNarrow = constraints.maxWidth < 500;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.marginMobile),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Título de sección
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'GESTIÓN DE CONFIGURACIONES',
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeDisplay,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: AppConstants.fontFamilyHeading,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text('Configuración del sistema',
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ListenableBuilder(
                      listenable: _configController,
                      builder: (context, _) {
                        return 
                        OutlinedButton.icon(
                          onPressed: loading ? null : _saveConfig,
                          icon: loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.save_rounded, size: 20),
                          label: Text(
                            loading ? 'Guardando cambios...' : 'Guardar Configuración',
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(130, 40),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
              const SizedBox(height: 20),

              // Barra de Métricas y Resumen de Estado Bento
              _buildKpiSummaryBar(isWide, isTablet),
              const SizedBox(height: 20),

              // Banner de Mensaje / Notificación
              if (_message != null) ...[
                _buildMessageBanner(),
                const SizedBox(height: 18),
              ],

              // Tarjeta Principal: Intervalo y Cantidad de Horas
              _buildCantidadHorasCard(isWide),
              const SizedBox(height: 26),

              // Sección: Módulos de Reportes Automatizados
              _buildReportsSectionHeader(),
              const SizedBox(height: 16),

              // Bento Grid de Reportes
              _buildReportsGrid(isWide),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // RESUMEN KPI / ESTADO DE CONFIGURACIÓN
  // ==========================================
  Widget _buildKpiSummaryBar(bool isWide, bool isTablet) {
    final horas = _currentHoursNum;
    final horasLabel = _formatHoursReadable(horas);

    final items = [
      _buildKpiCard(
        icon: Icons.timelapse_rounded,
        iconBg: AppColors.primary.withValues(alpha: 0.1),
        iconColor: AppColors.primary,
        tag: 'HORIZONTE TEMPORAL',
        value: horasLabel,
        description: 'Ventana de cálculo activa para telemetría y gráficos',
      ),
      _buildKpiCard(
        icon: Icons.query_stats_rounded,
        iconBg: const Color(0xFF059669).withValues(alpha: 0.1),
        iconColor: const Color(0xFF059669),
        tag: 'REPORTES HABILITADOS',
        value: '$_activeReportsCount de 3 activos',
        description: 'Módulos visuales visibles en dashboard y reportes',
      ),
      _buildKpiCard(
        icon: Icons.verified_user_outlined,
        iconBg: const Color(0xFF6366F1).withValues(alpha: 0.1),
        iconColor: const Color(0xFF6366F1),
        tag: 'ALCANCE DEL SISTEMA',
        value: 'Registro Único Global',
        description: 'Sincronizado entre todos los operadores y terminales',
      ),
    ];

    if (isWide) {
      return Row(
        children: items.map((item) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: item,
          ),
        )).toList(),
      );
    } else if (isTablet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: items[0]),
              const SizedBox(width: 10),
              Expanded(child: items[1]),
            ],
          ),
          const SizedBox(height: 10),
          items[2],
        ],
      );
    } else {
      return Column(
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: item,
        )).toList(),
      );
    }
  }

  Widget _buildKpiCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String tag,
    required String value,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tag,
                  style: const TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: AppConstants.fontSizeTitle,
                    fontWeight: FontWeight.w800,
                    color: iconColor,
                    fontFamily: AppConstants.fontFamilyHeading,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                    fontFamily: AppConstants.fontFamilyBody,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BANNER DE NOTIFICACIÓN DE ESTADO
  // ==========================================
  Widget _buildMessageBanner() {
    final isGood = _isSuccess;
    final bgColor = isGood ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final borderColor = isGood ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA);
    final textColor = isGood ? const Color(0xFF065F46) : const Color(0xFF991B1B);
    final iconColor = isGood ? const Color(0xFF059669) : const Color(0xFFDC2626);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(isGood ? Icons.check_circle_rounded : Icons.error_rounded, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _message!,
              style: TextStyle(
                color: textColor,
                fontSize: AppConstants.fontSizeBody,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.close_rounded, size: 18, color: textColor),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => setState(() => _message = null),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TARJETA DE CANTIDAD DE HORAS (INTERACTIVA)
  // ==========================================
  Widget _buildCantidadHorasCard(bool isWide) {
    // Lista de preajustes modificada por el usuario
    const presets = [
      {'val': 1, 'label': '1 hrs', 'desc': '1 hora'},
      {'val': 3, 'label': '3 hrs', 'desc': '3 horas'},
      {'val': 6, 'label': '6 hrs', 'desc': 'Turno corto'},
      {'val': 12, 'label': '12 hrs', 'desc': 'Medio día'},
      {'val': 24, 'label': '24 hrs', 'desc': '1 día completo'},
      {'val': 48, 'label': '48 hrs', 'desc': '2 días'},
    ];

    final currentNum = _currentHoursNum;
    final sliderVal = currentNum.toDouble().clamp(1.0, 168.0);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _origHoras != _cantidadHoras.text
              ? AppColors.primary.withValues(alpha: 0.5)
              : AppColors.outlineVariant.withValues(alpha: 0.8),
          width: _origHoras != _cantidadHoras.text ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de la tarjeta
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.av_timer_rounded, size: 24, color: AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ventana de Cálculo Operativo (Horas)',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeTitle,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Especifica el rango horario que consultarán los dashboards para calcular la actividad de los PLCs y generar gráficos.',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.9),
                        fontFamily: AppConstants.fontFamilyBody,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Chip dinámico con la ventana legible
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.1),
                      AppColors.secondary.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.history_rounded, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      _formatHoursReadable(currentNum),
                      style: const TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 20),

          // Fila de Entrada Numérica + Stepper + Deslizador
          if (isWide) ...[
            Row(
              children: [
                // Input TextField
                Expanded(
                  flex: 3,
                  child: _buildHoursInputField(),
                ),
                const SizedBox(width: 14),
                // Stepper + / -
                _buildStepperButtons(),
                const SizedBox(width: 24),
                // Slider integrado interactivo
                Expanded(
                  flex: 4,
                  child: _buildSliderSection(sliderVal),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(child: _buildHoursInputField()),
                const SizedBox(width: 10),
                _buildStepperButtons(),
              ],
            ),
            const SizedBox(height: 14),
            _buildSliderSection(sliderVal),
          ],
          const SizedBox(height: 20),

          // Preajustes Frecuentes (Chips interactivos)
          const Text(
            'SELECCIÓN RÁPIDA DE PREAJUSTES',
            style: TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: presets.map((p) {
              final val = (p['val'] as num?) ?? 1;
              final label = (p['label'] as String?) ?? '$val hrs';
              final desc = (p['desc'] as String?) ?? '';
              final isSelected = currentNum == val;

              return InkWell(
                onTap: () => _setHorasPreset(val),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.outlineVariant,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeBody,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppColors.onSurface,
                        ),
                      ),
                      if (desc.isNotEmpty)
                        Text(
                          desc,
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSmall,
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.85)
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHoursInputField() {
    return TextField(
      controller: _cantidadHoras,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: AppConstants.fontSizeTitle,
        color: AppColors.primary,
        fontFamily: AppConstants.fontFamilyBody,
      ),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: 'Cantidad de Horas',
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: AppConstants.fontSizeBody),
        hintText: 'Ej. 12',
        filled: true,
        fillColor: AppColors.surfaceContainerLow,
        prefixIcon: const Icon(Icons.timer_rounded, size: 20, color: AppColors.primary),
        suffixIcon: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: const Text(
            'HRS',
            style: TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildStepperButtons() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Reducir 1 hora',
            icon: const Icon(Icons.remove_rounded, size: 20, color: AppColors.primary),
            onPressed: () => _adjustHoras(-1),
          ),
          Container(width: 1, height: 28, color: AppColors.outlineVariant),
          IconButton(
            tooltip: 'Aumentar 1 hora',
            icon: const Icon(Icons.add_rounded, size: 20, color: AppColors.primary),
            onPressed: () => _adjustHoras(1),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderSection(double sliderVal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Ajuste fino (1h a 168h):',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.w600, color: AppColors.onSurfaceVariant),
            ),
            Text(
              '${sliderVal.round()} hrs',
              style: const TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.surfaceContainerHigh,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.15),
            trackHeight: 4,
          ),
          child: Slider(
            value: sliderVal.clamp(1.0, 168.0),
            min: 1.0,
            max: 168.0,
            onChanged: (val) {
              setState(() {
                _cantidadHoras.text = val.round().toString();
              });
            },
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SECCIÓN MÓDULOS DE REPORTES
  // ==========================================
  Widget _buildReportsSectionHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.secondaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.auto_graph_rounded, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Módulos de Reportes Automatizados',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeTitle,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Personalice los títulos e independientemente habilite o silencie reportes en los tableros del sistema.',
                style: TextStyle(fontSize: AppConstants.fontSizeSmall, color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReportsGrid(bool isWide) {
    final reportCards = [
      _buildReportCard(
        reportNum: '01',
        titleLabel: 'Reporte 1: Operaciones',
        subtitle: 'Telemetría continua de PLCs, tiempos de ciclo operativo y conteo de pulsos.',
        accentColor: AppColors.primary,
        icon: Icons.precision_manufacturing_rounded,
        controller: _rep1Titulo,
        isActive: _rep1Activo,
        tags: const ['Telemetría PLC', 'Ciclos Activos', 'Pulsos'],
        onActiveChanged: (val) => setState(() => _rep1Activo = val),
      ),
      _buildReportCard(
        reportNum: '02',
        titleLabel: 'Reporte 2: Eficiencia',
        subtitle: 'Ratios de rendimiento general (OEE), métricas energéticas y comparativa por turnos.',
        accentColor: const Color(0xFF059669),
        icon: Icons.speed_rounded,
        controller: _rep2Titulo,
        isActive: _rep2Activo,
        tags: const ['Disponibilidad', 'Rendimiento', 'OEE'],
        onActiveChanged: (val) => setState(() => _rep2Activo = val),
      ),
      _buildReportCard(
        reportNum: '03',
        titleLabel: 'Reporte 3: Mantenimiento',
        subtitle: 'Histórico de eventos críticos, bitácora de paradas y tiempos medios entre fallas (MTBF).',
        accentColor: const Color(0xFFD97706),
        icon: Icons.health_and_safety_rounded,
        controller: _rep3Titulo,
        isActive: _rep3Activo,
        tags: const ['Alertas Críticas', 'Bitácora', 'Diagnóstico'],
        onActiveChanged: (val) => setState(() => _rep3Activo = val),
      ),
    ];

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: reportCards.map((card) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: card,
          ),
        )).toList(),
      );
    } else {
      return Column(
        children: reportCards.map((card) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: card,
        )).toList(),
      );
    }
  }

  Widget _buildReportCard({
    required String reportNum,
    required String titleLabel,
    required String subtitle,
    required Color accentColor,
    required IconData icon,
    required TextEditingController controller,
    required bool isActive,
    required List<String> tags,
    required ValueChanged<bool> onActiveChanged,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? accentColor.withValues(alpha: 0.5) : AppColors.outlineVariant.withValues(alpha: 0.7),
          width: isActive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isActive ? accentColor.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de la tarjeta con Switch y Título - Estructura protegida contra overflow
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isActive ? 0.14 : 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: isActive ? accentColor : AppColors.onSurfaceVariant, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'MOD $reportNum',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: accentColor,
                      ),
                    ),
                    Text(
                      titleLabel,
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeBody,
                        fontWeight: FontWeight.w800,
                        color: isActive ? AppColors.onSurface : AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: isActive,
                onChanged: onActiveChanged,
                activeTrackColor: accentColor,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Badge de Estado Habilitado/Desactivado
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFF059669).withValues(alpha: 0.12)
                  : AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isActive
                    ? const Color(0xFF059669).withValues(alpha: 0.3)
                    : AppColors.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? const Color(0xFF059669) : AppColors.onSurfaceVariant,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isActive ? 'ACTIVO EN EL PANEL' : 'SILENCIADO / INACTIVO',
                  style: TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: isActive ? const Color(0xFF059669) : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.85),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),

          // Chips descriptivos de componentes incluidos
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: tags.map((t) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Text(
                t,
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeSmall,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )).toList(),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 16),

          // Campo de Edición del Título
          TextField(
            controller: controller,
            style: const TextStyle(
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.w600,
              fontFamily: AppConstants.fontFamilyBody,
            ),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Título Personalizado',
              labelStyle: const TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.w600),
              hintText: 'Ingrese título...',
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              prefixIcon: Icon(Icons.edit_note_rounded, size: 20, color: accentColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: accentColor, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
