import 'package:flutter/material.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:package_reports/report_module/charts/chart_data.dart';
import 'package:package_reports/report_module/charts/charts.dart';
import 'package:frontend/controllers/dashboard_controller.dart';

class ResumenCamaroneraPage extends StatefulWidget {
  final VoidCallback onAddUserPressed;
  final String? selectedCategory;

  const ResumenCamaroneraPage({
    super.key,
    required this.onAddUserPressed,
    this.selectedCategory,
  });

  @override
  State<ResumenCamaroneraPage> createState() => _ResumenCamaroneraPageState();
}

class _ResumenCamaroneraPageState extends State<ResumenCamaroneraPage> with Charts {
  final _dashboardController = DashboardController();
  String _selectedPeriod = 'Mensual'; // 'Semanal', 'Mensual', 'Anual'
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.selectedCategory;
    _dashboardController.fetchDashboardControl();
  }

  @override
  void didUpdateWidget(covariant ResumenCamaroneraPage oldWidget) {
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Encabezado con selector de periodo
          _buildHeader(),
          const SizedBox(height: 20),

          // Tarjetas Bento de Métricas Clave (KPIs)
          _buildKpiMetricsGrid(),
          const SizedBox(height: 24),

          // Título de Sección de Gráficos
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: const Icon(Icons.analytics_outlined, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reportes Visuales y Telemetría',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    Text(
                      'Análisis de datos operativos generados con package_reports',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Cuadrícula de Gráficos Interactivos
          _buildChartsGrid(context),
          const SizedBox(height: 32),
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
            trendPositive: true, // Reducción de consumo es positiva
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
            children: cards.map((c) => Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: c,
            ))).toList(),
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
            children: cards.map((c) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: c,
            )).toList(),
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeSmall,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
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
  // CUADRÍCULA DE GRÁFICOS (PACKAGE_REPORTS)
  // ==========================================
  Widget _buildChartsGrid(BuildContext context) {
    // 1. Datos para gráfico de Barras (Histórico Operativo)
    final barData = _selectedPeriod == 'Semanal'
        ? [
            ChartData(nome: 'Lun', valor: 45, type: int, color: AppColors.primary),
            ChartData(nome: 'Mar', valor: 82, type: int, color: const Color(0xFF0284C7)),
            ChartData(nome: 'Mié', valor: 70, type: int, color: const Color(0xFF10B981)),
            ChartData(nome: 'Jue', valor: 115, type: int, color: const Color(0xFFF59E0B)),
            ChartData(nome: 'Vie', valor: 130, type: int, color: const Color(0xFF6366F1)),
            ChartData(nome: 'Sáb', valor: 95, type: int, color: const Color(0xFF0D9488)),
            ChartData(nome: 'Dom', valor: 60, type: int, color: const Color(0xFFEC4899)),
          ]
        : _selectedPeriod == 'Anual'
            ? [
                ChartData(nome: '2021', valor: 2100, type: int, color: AppColors.primary),
                ChartData(nome: '2022', valor: 3450, type: int, color: const Color(0xFF0284C7)),
                ChartData(nome: '2023', valor: 4800, type: int, color: const Color(0xFF10B981)),
                ChartData(nome: '2024', valor: 6200, type: int, color: const Color(0xFFF59E0B)),
                ChartData(nome: '2025', valor: 7850, type: int, color: const Color(0xFF6366F1)),
                ChartData(nome: '2026', valor: 9100, type: int, color: const Color(0xFF0D9488)),
              ]
            : [
                ChartData(nome: 'Ene', valor: 180, type: int, color: AppColors.primary),
                ChartData(nome: 'Feb', valor: 240, type: int, color: const Color(0xFF0284C7)),
                ChartData(nome: 'Mar', valor: 310, type: int, color: const Color(0xFF10B981)),
                ChartData(nome: 'Abr', valor: 290, type: int, color: const Color(0xFFF59E0B)),
                ChartData(nome: 'May', valor: 420, type: int, color: const Color(0xFF6366F1)),
                ChartData(nome: 'Jun', valor: 480, type: int, color: const Color(0xFF0D9488)),
              ];

    // 2. Datos para gráfico Circular (Distribución por Tipo)
    final circularData = [
      ChartData(nome: 'Barcos', valor: 42, perc: 42, color: const Color(0xFF0284C7)),
      ChartData(nome: 'Industrias', valor: 33, perc: 33, color: const Color(0xFFD97706)),
      ChartData(nome: 'Camaroneras', valor: 25, perc: 25, color: const Color(0xFF059669)),
    ];

    // 3. Datos para gráfico de Líneas (Flujo y Rendimiento)
    final lineData = [
      ChartData(nome: '06:00', valor: 65, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '09:00', valor: 88, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '12:00', valor: 96, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '15:00', valor: 92, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '18:00', valor: 98, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '21:00', valor: 84, type: int, title: 'Eficiencia %', color: AppColors.primary),
      ChartData(nome: '00:00', valor: 72, type: int, title: 'Eficiencia %', color: AppColors.primary),
    ];

    // 4. Datos para gráfico de Área (Telemetría de Temperatura / Sensores)
    final areaData = [
      ChartData(nome: '02h', valor: 21.5, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
      ChartData(nome: '06h', valor: 22.8, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
      ChartData(nome: '10h', valor: 27.4, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
      ChartData(nome: '14h', valor: 31.2, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
      ChartData(nome: '18h', valor: 26.5, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
      ChartData(nome: '22h', valor: 23.1, type: double, title: 'Temp Promedio (°C)', color: const Color(0xFF10B981)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;

        // Tarjeta 1: Barras
        final barChartCard = _buildChartBox(
          title: 'Registros Operativos ($_selectedPeriod)',
          subtitle: 'Histórico de eventos registrados en el período',
          icon: Icons.bar_chart_outlined,
          chart: barChartHorizontal(
            dados: barData,
            isTransposed: false,
            numberFormatSymbol: '',
          ),
        );

        // Tarjeta 2: Circular
        final circularChartCard = _buildChartBox(
          title: 'Distribución por Categoría',
          subtitle: 'Participación porcentual de Barcos, Industrias y Camaroneras',
          icon: Icons.pie_chart_outline,
          chart: sfCircularChart(
            dados: circularData,
          ),
        );

        // Tarjeta 3: Líneas
        final lineChartCard = _buildChartBox(
          title: 'Curva de Estabilidad Operativa',
          subtitle: 'Monitoreo dinámico del ciclo continuo de trabajo',
          icon: Icons.show_chart_outlined,
          chart: sfLineCartesianChart(
            dados: lineData,
          ),
        );

        // Tarjeta 4: Área
        final areaChartCard = _buildChartBox(
          title: 'Telemetría Térmica de Sensores (Área)',
          subtitle: 'Comportamiento térmico durante la jornada de medición',
          icon: Icons.area_chart_outlined,
          chart: sfAreaCartesianChart(
            dados: areaData,
          ),
        );

        if (isWide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: barChartCard),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(child: circularChartCard),
                ],
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: lineChartCard),
                  const SizedBox(width: AppConstants.spacingMd),
                  Expanded(child: areaChartCard),
                ],
              ),
            ],
          );
        } else {
          return Column(
            children: [
              barChartCard,
              const SizedBox(height: AppConstants.spacingMd),
              circularChartCard,
              const SizedBox(height: AppConstants.spacingMd),
              lineChartCard,
              const SizedBox(height: AppConstants.spacingMd),
              areaChartCard,
            ],
          );
        }
      },
    );
  }

  Widget _buildChartBox({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget chart,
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
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                ),
                child: Icon(icon, size: 18, color: AppColors.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: AppConstants.fontSizeBody,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: AppConstants.fontSizeSmall,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 12),
          ClipRect(
            child: SizedBox(
              height: 260,
              child: chart,
            ),
          ),
        ],
      ),
    );
  }
}
