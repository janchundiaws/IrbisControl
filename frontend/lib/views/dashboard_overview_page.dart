import 'package:flutter/material.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/dashboard_controller.dart';
import 'package:package_reports/report_module/charts/chart_data.dart';
import 'package:package_reports/report_module/charts/charts.dart';

class DashboardOverviewPage extends StatefulWidget {
  final VoidCallback onAddUserPressed;

  const DashboardOverviewPage({
    super.key,
    required this.onAddUserPressed,
  });

  @override
  State<DashboardOverviewPage> createState() => _DashboardOverviewPageState();
}

class _DashboardOverviewPageState extends State<DashboardOverviewPage> with Charts {
  final _dashboardController = DashboardController();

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
          // Header & Primary Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Escritorio',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: 'Inter',
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Monitoreo de métricas clave y actividad del sistema.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              ListenableBuilder(
                listenable: _dashboardController,
                builder: (context, _) {
                  final isLoading = _dashboardController.isLoading;
                  return Row(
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
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Metrics Bento Grid
          ListenableBuilder(
            listenable: _dashboardController,
            builder: (context, _) {
              final conexion = _dashboardController.estadoConexion;
              final dispositivos = _dashboardController.estadoDispositivos;
              final desconexiones = _dashboardController.estadoDesconexion;

              // 1. Estado de Conexión
              final conexionActual = conexion?['actual']?.toString() ?? '80/80';
              final conexionAnterior = conexion?['anterior']?.toString() ?? '78/80';

              // 2. Estado de Dispositivos
              final buenEstado = dispositivos?['buenEstado']?.toString() ?? '70';
              final totalDispositivos = dispositivos?['total']?.toString() ?? '80';
              final malEstado = dispositivos?['malEstado']?.toString() ?? '2';
              final requiereAtencion = dispositivos?['requiereAtencion']?.toString() ?? '8';

              // 3. Estado de Desconexión
              final firstDesconexion = desconexiones.isNotEmpty ? desconexiones.first : null;
              final desconexionTipo = firstDesconexion?['tipo']?.toString() ?? 'Industria anchundia';
              final desconexionPct = firstDesconexion?['porcentaje']?.toString() ?? '10%';

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 900;
                  final isTablet = constraints.maxWidth > 600 && !isWide;

                  final cards = [
                    _buildKpiCard(
                      title: 'ESTADO DE CONEXIÓN',
                      value: conexionActual,
                      icon: Icons.wifi_outlined,
                      color: AppColors.primary,
                      trend: 'Ant: $conexionAnterior',
                      trendPositive: true,
                      subtitle: 'vs período anterior',
                    ),
                    _buildKpiCard(
                      title: 'ESTADO DE DISPOSITIVOS',
                      value: '$buenEstado / $totalDispositivos',
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF059669),
                      trend: '$buenEstado óptimos',
                      trendPositive: true,
                      subtitle: 'de $totalDispositivos dispositivos',
                    ),
                    _buildKpiCard(
                      title: 'ESTADO DE DESCONEXIÓN',
                      value: desconexionPct,
                      icon: Icons.link_off_outlined,
                      color: const Color(0xFFD97706),
                      trend: desconexionTipo,
                      trendPositive: false,
                      subtitle: 'mayor afectación',
                    ),
                    _buildKpiCard(
                      title: 'ALERTAS / TELEMETRÍA',
                      value: '$requiereAtencion en atención',
                      icon: Icons.notifications_active_outlined,
                      color: const Color(0xFF6366F1),
                      trend: '$malEstado críticos',
                      trendPositive: malEstado == '0',
                      subtitle: 'estabilidad del sistema',
                    ),
                  ];

                  if (isWide) {
                    return Row(
                      children: cards
                          .map((c) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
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
            },
          ),
          const SizedBox(height: 20),
          _buildChartsSection(context),
          const SizedBox(height: 28),
          // Sección inferior: Estado de Dispositivos PLC y Telemetría Reciente
          _buildDeviceTelemetrySummary(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildChartsSection(BuildContext context) {
    return ListenableBuilder(
      listenable: _dashboardController,
      builder: (context, _) {
        final registros = _dashboardController.registrosPorMes;
        final barData = registros.map((e) {
          return ChartData(
            nome: e['mes'],
            valor: e['total'],
            type: int,
            color: AppColors.primary,
          );
        }).toList();

        final distribucion = _dashboardController.distribucion;
        final circularData = distribucion.isNotEmpty
            ? distribucion.map((item) {
                final tipo = (item['tipo']?.toString() ?? 'barco').toLowerCase();
                final total = (item['totalPlcs'] as num?)?.toDouble() ?? 0.0;
                final pct = (item['porcentaje'] as num?)?.toDouble() ?? 0.0;
                Color color;
                switch (tipo) {
                  case 'barco':
                    color = const Color(0xFF0284C7);
                    break;
                  case 'industria':
                    color = const Color(0xFF10B981);
                    break;
                  case 'camaronera':
                    color = const Color(0xFFF59E0B);
                    break;
                  default:
                    color = const Color(0xFF6366F1);
                }
                final label = tipo.isNotEmpty
                    ? '${tipo[0].toUpperCase()}${tipo.substring(1)}'
                    : 'Otro';
                final countLabel = total.toInt() == 1 ? '1 PLC' : '${total.toInt()} PLCs';
                return ChartData(nome: '$label ($countLabel)', valor: total, perc: pct, color: color);
              }).toList()
            : [
                ChartData(nome: 'Barco (5 PLCs)', valor: 5.0, perc: 62.5, color: const Color(0xFF0284C7)),
                ChartData(nome: 'Industria (2 PLCs)', valor: 2.0, perc: 25.0, color: const Color(0xFF10B981)),
                ChartData(nome: 'Camaronera (1 PLC)', valor: 1.0, perc: 12.5, color: const Color(0xFFF59E0B)),
              ];

        final totalPlcs = circularData.fold<int>(
          0,
          (sum, item) => sum + item.valor.toInt(),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 800;

            final barChartCard = _buildChartContainer(
              title: 'Registros por Mes',
              subtitle: 'Histórico de ingresos en los últimos 6 meses',
              icon: Icons.bar_chart_outlined,
              chart: barChartHorizontal(
                dados: barData,
                isTransposed: false,
                numberFormatSymbol: '',
              ),
            );

            final circularChartCard = _buildChartContainer(
              title: 'Distribución por Tipo',
              subtitle: 'Total: $totalPlcs PLCs distribuidos por categoría',
              icon: Icons.pie_chart_outline,
              chart: sfCircularChart(
                dados: circularData,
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
                  )
                ],
              );
            } else {
              return Column(
                children: [
                  barChartCard,
                  const SizedBox(height: AppConstants.spacingMd),
                  circularChartCard,
                ],
              );
            }
          },
        );
      },
    );
  }

  Widget _buildChartContainer({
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
                  color: AppColors.secondaryContainer.withOpacity(0.1),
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
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: 'Inter',
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: 'Inter',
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
                  fontSize: 11,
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
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
              fontFamily: 'Inter',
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
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: trendPositive ? const Color(0xFF059669) : AppColors.error,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppColors.outline),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String time,
    String? actionText,
    VoidCallback? onActionPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (actionText != null && onActionPressed != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onActionPressed,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionText,
                style: const TextStyle(
                  color: AppColors.secondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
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
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: 'Inter',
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
                        style: const TextStyle(color: AppColors.error, fontSize: 13),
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
                                fontSize: 12,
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
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }
}
