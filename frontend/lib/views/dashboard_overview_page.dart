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
              final isWide = constraints.maxWidth > 900;
              final isTablet = constraints.maxWidth > 600 && !isWide;

              final cards = [
                _buildKpiCard(
                  title: 'HORAS DE OPERACIÓN',
                  value: '164.2 hrs',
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
                  value: '14,850 kWh',
                  icon: Icons.bolt_outlined,
                  color: const Color(0xFFD97706),
                  trend: '-3.5%',
                  trendPositive: true, // Reducción de consumo es positiva
                  subtitle: 'ahorro activo',
                ),
                _buildKpiCard(
                  title: 'ALERTAS / TELEMETRÍA',
                  value: '512 eventos',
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
                      'Gráficas interactivas generadas con data importada, en tiempo real.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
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
}
