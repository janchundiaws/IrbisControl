import 'package:flutter/material.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:package_reports/report_module/charts/chart_data.dart';
import 'package:package_reports/report_module/charts/charts.dart';
import 'package:frontend/controllers/dashboard_controller.dart';

class ResumenPage extends StatefulWidget {
  final VoidCallback onAddUserPressed;

  const ResumenPage({
    super.key,
    required this.onAddUserPressed,
  });

  @override
  State<ResumenPage> createState() => _ResumenPageState();
}

class _ResumenPageState extends State<ResumenPage> with Charts {
  final _dashboardController = DashboardController();
  String _selectedPeriod = 'Mensual'; // 'Semanal', 'Mensual', 'Anual'

  @override
  void initState() {
    super.initState();
    _dashboardController.fetchDashboardControl();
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
          const SizedBox(height: 24),

          // Sección inferior: Estado de Dispositivos PLC y Telemetría Reciente
          _buildDeviceTelemetrySummary(),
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
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RESUMEN OPERATIVO',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeDisplay,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              SizedBox(height: 4),
              Text(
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

  // ==========================================
  // RESUMEN DE TELEMETRÍA Y DISPOSITIVOS (GRAPHQL)
  // ==========================================
  Widget _buildDeviceTelemetrySummary() {
    return ListenableBuilder(
      listenable: _dashboardController,
      builder: (context, _) {
        final isLoading = _dashboardController.isLoading;
        final devices = _dashboardController.devices;
        final error = _dashboardController.errorMessage;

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
                  const Row(
                    children: [
                      Icon(Icons.memory_outlined, size: 20, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Estado de Controladores PLC',
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeBody,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: AppConstants.fontFamilyHeading,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 18, color: AppColors.primary),
                          tooltip: 'Recargar GraphQL',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => _dashboardController.fetchDashboardControl(),
                        ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.circle, size: 8, color: Color(0xFF059669)),
                            const SizedBox(width: 6),
                            Text(
                              'Online ${devices.length}/${devices.length}',
                              style: const TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.outlineVariant),
              const SizedBox(height: 12),

              if (isLoading && devices.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (error != null && devices.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, size: 36, color: AppColors.error),
                      const SizedBox(height: 8),
                      Text(
                        error,
                        style: const TextStyle(color: AppColors.error, fontSize: AppConstants.fontSizeBody),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _dashboardController.fetchDashboardControl(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: (devices.isEmpty ? 160.0 : (devices.length * 52.0 + 56.0)).clamp(180.0, 450.0),
                  child: DataTable2(
                    minWidth: 800,
                    columnSpacing: 16,
                    horizontalMargin: 12,
                    headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                    empty: const Center(
                      child: Text(
                        'No hay dispositivos PLC registrados en GraphQL',
                        style: TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    columns: const [
                      DataColumn2(
                        label: Text('Tipo', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.S,
                      ),
                      DataColumn2(
                        label: Text('Dispositivo', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.L,
                      ),
                      DataColumn2(
                        label: Text('Ubicación', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.M,
                      ),
                      DataColumn2(
                        label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.S,
                      ),
                      DataColumn2(
                        label: Text('Última Señal', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.M,
                      ),
                    ],
                    rows: devices.map((d) {
                      final statusColor = (d['statusColor'] as Color?) ?? const Color(0xFF059669);
                      final name = d['name'] as String? ?? 'PLC';
                      final type = d['type'] as String? ?? '-';
                      final location = d['location'] as String? ?? '-';
                      final status = d['status'] as String? ?? 'Activo';
                      final lastPing = d['lastPing'] as String? ?? '-';

                      return DataRow(
                        cells: [
                          DataCell(_buildCategoryBadge(type)),
                          DataCell(Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.developer_board_outlined, size: 16, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          )),
                          DataCell(Text(location)),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                fontSize: AppConstants.fontSizeSmall,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          )),
                          DataCell(Text(
                            lastPing,
                            style: const TextStyle(color: AppColors.onSurfaceVariant),
                          )),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryBadge(String tipo) {
    Color badgeColor;
    String label;
    IconData icon;
    switch (tipo.toLowerCase()) {
      case 'barco':
        badgeColor = const Color(0xFF0284C7);
        label = 'Barco';
        icon = Icons.directions_boat_outlined;
        break;
      case 'industria':
        badgeColor = const Color(0xFFD97706);
        label = 'Industria';
        icon = Icons.factory_outlined;
        break;
      case 'camaronera':
        badgeColor = const Color(0xFF059669);
        label = 'Camaronera';
        icon = Icons.water_outlined;
        break;
      default:
        badgeColor = AppColors.primary;
        label = 'Otro';
        icon = Icons.category_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: badgeColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: AppConstants.fontSizeSmall,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }
}
