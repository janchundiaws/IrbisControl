import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:package_reports/report_module/charts/chart_data.dart';
import 'package:package_reports/report_module/charts/charts.dart';

class DashboardOverviewPage extends StatelessWidget with Charts {
  final VoidCallback onAddUserPressed;

  const DashboardOverviewPage({
    super.key,
    required this.onAddUserPressed,
  });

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
            ],
          ),
          const SizedBox(height: 20),

          // Metrics Bento Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 600;
              return GridView.count(
                crossAxisCount: isWide ? 3 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppConstants.spacingMd,
                crossAxisSpacing: AppConstants.spacingMd,
                childAspectRatio: isWide ? 1.4 : 2.5,
                children: [
                  _buildMetricCard(
                    title: 'TOTAL USERS',
                    value: '12,450',
                    icon: Icons.group_outlined,
                    iconBgColor: AppColors.secondaryContainer.withOpacity(0.1),
                    iconColor: AppColors.secondary,
                    footer: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.trending_up, size: 12, color: Color(0xFF059669)),
                              SizedBox(width: 2),
                              Text(
                                '+5.2%',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF059669),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'vs last month',
                          style: TextStyle(fontSize: 11, color: AppColors.outline),
                        ),
                      ],
                    ),
                  ),
                  _buildMetricCard(
                    title: 'ACTIVE NOW',
                    value: '3,102',
                    icon: Icons.online_prediction_outlined,
                    iconBgColor: AppColors.primaryContainer.withOpacity(0.1),
                    iconColor: AppColors.secondary,
                    footer: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF059669),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Live sessions active',
                          style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  _buildMetricCard(
                    title: 'NEW (7D)',
                    value: '845',
                    icon: Icons.person_add_alt_1_outlined,
                    iconBgColor: AppColors.surfaceContainerHigh,
                    iconColor: AppColors.primary,
                    footer: const Text(
                      '8% increase from prior week',
                      style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 28),

          // Sección de Gráficas con package_reports
          Row(
            children: [
              const Icon(Icons.analytics_outlined, size: 22, color: AppColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reportes y Gráficas de Rendimiento',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: 'Inter',
                      ),
                    ),
                    Text(
                      'Gráficas interactivas generadas mediante package_reports',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                  border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
                ),
                child: const Text(
                  'package_reports ^1.0.0',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildChartsSection(context),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildChartsSection(BuildContext context) {
    final barData = [
      ChartData(nome: 'Ene', valor: 140, type: int, color: AppColors.primary),
      ChartData(nome: 'Feb', valor: 210, type: int, color: const Color(0xFF0284C7)),
      ChartData(nome: 'Mar', valor: 320, type: int, color: const Color(0xFF10B981)),
      ChartData(nome: 'Abr', valor: 280, type: int, color: const Color(0xFFF59E0B)),
      ChartData(nome: 'May', valor: 390, type: int, color: const Color(0xFF6366F1)),
      ChartData(nome: 'Jun', valor: 450, type: int, color: const Color(0xFFEC4899)),
    ];

    final circularData = [
      ChartData(nome: 'Barcos', valor: 45, perc: 45, color: const Color(0xFF0284C7)),
      ChartData(nome: 'Vehículos', valor: 35, perc: 35, color: const Color(0xFF10B981)),
      ChartData(nome: 'Empresas', valor: 20, perc: 20, color: const Color(0xFFF59E0B)),
    ];

    final lineData = [
      ChartData(nome: 'Lun', valor: 45, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Mar', valor: 82, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Mié', valor: 68, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Jue', valor: 110, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Vie', valor: 135, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Sáb', valor: 90, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
      ChartData(nome: 'Dom', valor: 55, type: int, title: 'Flujo Semanal__', color: AppColors.primary),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;

        final barChartCard = _buildChartContainer(
          title: 'Registros por Mes (Barras)',
          subtitle: 'Histórico de ingresos en los últimos 6 meses',
          icon: Icons.bar_chart_outlined,
          chart: barChartHorizontal(
            dados: barData,
            isTransposed: false,
            numberFormatSymbol: '',
          ),
        );

        final circularChartCard = _buildChartContainer(
          title: 'Distribución por Tipo (Circular)',
          subtitle: 'Proporción de usuarios según categoría',
          icon: Icons.pie_chart_outline,
          chart: sfCircularChart(
            dados: circularData,
          ),
        );

        final lineChartCard = _buildChartContainer(
          title: 'Flujo de Actividad Semanal (Líneas)',
          subtitle: 'Tendencia diaria de flujo de registros en tiempo real',
          icon: Icons.show_chart_outlined,
          chart: sfLineCartesianChart(
            dados: lineData,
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
              lineChartCard,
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
            ],
          );
        }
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

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required Widget footer,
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
                  fontWeight: FontWeight.w500,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          footer,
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
}
