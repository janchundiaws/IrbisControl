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
                      'ESCRITORIO',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeDisplay,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Monitoreo de métricas clave y actividad del sistema.',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeBody,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyBody,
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
          const SizedBox(height: 10),
          // Metrics Bento Grid
          ListenableBuilder(
            listenable: _dashboardController,
            builder: (context, _) {
              final conexion = _dashboardController.estadoConexion;
              final dispositivos = _dashboardController.estadoDispositivos;
              final desconexiones = _dashboardController.estadoDesconexion;

              // 1. Estado de Conexión
              final conexionActual = conexion?['actual']?.toString() ?? '';
              final conexionAnterior = conexion?['anterior']?.toString() ?? '';

              // 2. Estado de Dispositivos
              final buenEstado = dispositivos?['buenEstado']?.toString() ?? '';
              final totalDispositivos = dispositivos?['total']?.toString() ?? '';
              final malEstado = dispositivos?['malEstado']?.toString() ?? '';
              final requiereAtencion = dispositivos?['requiereAtencion']?.toString() ?? '';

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
                    _buildDispositivosKpiCard(
                      buenEstado: buenEstado,
                      totalDispositivos: totalDispositivos,
                      requiereAtencion: requiereAtencion,
                      malEstado: malEstado,
                    ),
                    _buildDesconexionKpiCard(
                      context: context,
                      desconexiones: desconexiones,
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
                            Expanded(child: cards.length > 3 ? cards[3] : const SizedBox.shrink()),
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
          const SizedBox(height: 5),
          _buildChartsSection(context),
          const SizedBox(height: 5),
          // Sección inferior: Estado de Dispositivos PLC y Telemetría Reciente
          _buildDeviceTelemetrySummary(),
          const SizedBox(height: 5),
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
                      const SizedBox(width: AppConstants.spacingMd2),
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

  Widget _buildDispositivosKpiCard({
    required String buenEstado,
    required String totalDispositivos,
    required String requiereAtencion,
    required String malEstado,
  }) {
    const kpiColor = Color(0xFF059669);

    final nBuen = double.tryParse(buenEstado) ?? 0.0;
    final nAtencion = double.tryParse(requiereAtencion) ?? 0.0;
    final nMal = double.tryParse(malEstado) ?? 0.0;
    final nTotal = double.tryParse(totalDispositivos) ?? (nBuen + nAtencion + nMal);

    final buenStr = buenEstado.isNotEmpty ? buenEstado : '0';
    final totalStr = totalDispositivos.isNotEmpty ? totalDispositivos : (nBuen + nAtencion + nMal).toInt().toString();
    final atencionStr = requiereAtencion.isNotEmpty ? requiereAtencion : '0';
    final malStr = malEstado.isNotEmpty ? malEstado : '0';

    return Container(
      constraints: const BoxConstraints(minHeight: 130),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Encabezado
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ESTADO DE DISPOSITIVOS',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeSmall,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kpiColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: kpiColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Valor principal en línea
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$buenStr/$totalStr',
                style: const TextStyle(
                  fontSize: AppConstants.fontSizeDisplay,
                  fontWeight: FontWeight.bold,
                  color: kpiColor,
                  fontFamily: AppConstants.fontFamilyHeading,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'operativos',
                style: TextStyle(
                  fontSize: AppConstants.fontSizeSmall,
                  fontWeight: FontWeight.w500,
                  color: AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Línea de estado segmentada (barra lineal proporcional)
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: SizedBox(
              height: 4,
              child: nTotal > 0
                  ? Row(
                      children: [
                        if (nBuen > 0)
                          Expanded(
                            flex: (nBuen * 1000).toInt(),
                            child: Container(color: kpiColor),
                          ),
                        if (nAtencion > 0)
                          Expanded(
                            flex: (nAtencion * 1000).toInt(),
                            child: Container(color: const Color(0xFFD97706)),
                          ),
                        if (nMal > 0)
                          Expanded(
                            flex: (nMal * 1000).toInt(),
                            child: Container(color: AppColors.error),
                          ),
                      ],
                    )
                  : Container(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
            ),
          ),
          const SizedBox(height: 8),

          // Estados en línea (horizontal)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildDispositivoStatusDot(
                color: kpiColor,
                count: buenStr,
                label: 'buen estado',
              ),
              _buildDispositivoStatusDot(
                color: const Color(0xFFD97706),
                count: atencionStr,
                label: 'atención',
              ),
              _buildDispositivoStatusDot(
                color: AppColors.error,
                count: malStr,
                label: 'mal estado',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDispositivoStatusDot({
    required Color color,
    required String count,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$count ',
          style: TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            fontWeight: FontWeight.bold,
            color: color,
            fontFamily: AppConstants.fontFamilyBody,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            fontWeight: FontWeight.w500,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildDesconexionKpiCard({
    required BuildContext context,
    required List<Map<String, dynamic>> desconexiones,
  }) {
    const kpiColor = Color(0xFFD97706);
    final totalTipos = desconexiones.length;

    return Container(
      constraints: const BoxConstraints(minHeight: 130),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        child: InkWell(
          onTap: desconexiones.length > 1
              ? () => _showDesconexionesModal(context, desconexiones)
              : null,
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          hoverColor: kpiColor.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Encabezado del KPI
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Flexible(
                            child: Text(
                              'ESTADO DE DESCONEXIÓN',
                              style: TextStyle(
                                fontSize: AppConstants.fontSizeSmall,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                                letterSpacing: 0.8,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (totalTipos > 1) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: kpiColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: Text(
                                '$totalTipos tipos',
                                style: const TextStyle(
                                  fontSize: AppConstants.fontSizeSmall,
                                  fontWeight: FontWeight.w600,
                                  color: kpiColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: kpiColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.link_off_outlined,
                        size: 18,
                        color: kpiColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Cuerpo visual según cantidad de elementos
                if (desconexiones.isEmpty) ...[
                  const SizedBox(height: 2),
                  const Text(
                    '0%',
                    style: TextStyle(
                      fontSize: AppConstants.fontSizeDisplay,
                      fontWeight: FontWeight.bold,
                      color: kpiColor,
                      fontFamily: AppConstants.fontFamilyHeading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                        ),
                        child: const Text(
                          '0 tipos',
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSmall,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'sin desconexión registrada',
                          style: TextStyle(fontSize: AppConstants.fontSizeSmall, color: AppColors.outline),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ] else if (desconexiones.length == 1) ...[
                  Builder(builder: (context) {
                    final first = desconexiones.first;
                    final pctStr = first['porcentaje']?.toString() ?? '0%';
                    final tipoName = first['tipo']?.toString() ?? 'General';
                    final pctNum = (double.tryParse(pctStr.replaceAll('%', '')) ?? 0.0) / 100.0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              pctStr,
                              style: const TextStyle(
                                fontSize: AppConstants.fontSizeDisplay,
                                fontWeight: FontWeight.bold,
                                color: kpiColor,
                                fontFamily: AppConstants.fontFamilyHeading,
                              ),
                            ),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: kpiColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                  border: Border.all(
                                    color: kpiColor.withValues(alpha: 0.3),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  tipoName,
                                  style: const TextStyle(
                                    fontSize: AppConstants.fontSizeSmall,
                                    fontWeight: FontWeight.w600,
                                    color: kpiColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: pctNum.clamp(0.0, 1.0),
                            minHeight: 3,
                            backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.4),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              pctNum > 0.5 ? AppColors.error : kpiColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'mayor afectación por tipo',
                          style: TextStyle(fontSize: AppConstants.fontSizeSmall, color: AppColors.outline),
                        ),
                      ],
                    );
                  }),
                ] else ...[
                  SizedBox(
                    height: 58,
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      physics: const BouncingScrollPhysics(),
                      itemCount: desconexiones.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 5),
                      itemBuilder: (context, index) {
                        final item = desconexiones[index];
                        final tipo = item['tipo']?.toString() ?? 'Tipo';
                        final pctStr = item['porcentaje']?.toString() ?? '0%';
                        final isHighest = index == 0;

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isHighest
                                ? kpiColor.withValues(alpha: 0.08)
                                : AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                            border: Border.all(
                              color: isHighest
                                  ? kpiColor.withValues(alpha: 0.28)
                                  : AppColors.outlineVariant.withValues(alpha: 0.4),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: isHighest ? kpiColor : AppColors.outline,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Tooltip(
                                  message: tipo,
                                  child: Text(
                                    tipo,
                                    style: TextStyle(
                                      fontSize: AppConstants.fontSizeSmall,
                                      fontWeight: isHighest ? FontWeight.bold : FontWeight.w500,
                                      color: AppColors.onSurface,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                pctStr,
                                style: TextStyle(
                                  fontSize: AppConstants.fontSizeSmall,
                                  fontWeight: FontWeight.bold,
                                  color: isHighest ? kpiColor : AppColors.onSurfaceVariant,
                                  fontFamily: AppConstants.fontFamilyBody,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDesconexionesModal(BuildContext context, List<Map<String, dynamic>> desconexiones) {
    const kpiColor = Color(0xFFD97706);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          backgroundColor: AppColors.surfaceContainerLowest,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kpiColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.link_off_outlined, size: 20, color: kpiColor),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estado de Desconexión',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeTitle,
                        fontWeight: FontWeight.bold,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    Text(
                      'Porcentaje de desconexión por tipo de PLC',
                      style: TextStyle(fontSize: AppConstants.fontSizeSmall, color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: desconexiones.length,
              separatorBuilder: (_, __) => const Divider(height: 16, color: AppColors.outlineVariant),
              itemBuilder: (context, index) {
                final item = desconexiones[index];
                final tipo = item['tipo']?.toString() ?? 'Tipo';
                final pctStr = item['porcentaje']?.toString() ?? '0%';
                final pctNum = (double.tryParse(pctStr.replaceAll('%', '')) ?? 0.0) / 100.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            tipo,
                            style: const TextStyle(
                              fontSize: AppConstants.fontSizeBody,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: kpiColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                            border: Border.all(color: kpiColor.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            pctStr,
                            style: const TextStyle(
                              fontSize: AppConstants.fontSizeSmall,
                              fontWeight: FontWeight.bold,
                              color: kpiColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pctNum.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.outlineVariant.withValues(alpha: 0.4),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          pctNum > 0.5 ? AppColors.error : kpiColor,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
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
                    fontSize: AppConstants.fontSizeBody,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: AppConstants.fontSizeSmall,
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
                  fontSize: AppConstants.fontSizeSmall,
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
                        style: TextStyle(
                          fontSize: AppConstants.fontSizeBody,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: AppConstants.fontFamilyHeading,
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
