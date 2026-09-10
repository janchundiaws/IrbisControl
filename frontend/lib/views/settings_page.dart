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

  bool _rep1Activo = false;
  bool _rep2Activo = false;
  bool _rep3Activo = false;

  String? _message;
  bool _isSuccess = false;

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
    super.dispose();
  }

  Future<void> _loadConfig() async {
    final user = _authController.currentUser;
    if (user == null) return;

    final response = await _configController.getConfig(user.id);
    if (response.success && _configController.currentConfig != null) {
      final config = _configController.currentConfig!;
      setState(() {
        _rep1Titulo.text = config.reporte1['titulo'] ?? 'Reporte de Operaciones';
        _rep1Activo = config.reporte1['activo'] ?? true;

        _rep2Titulo.text = config.reporte2['titulo'] ?? 'Reporte de Eficiencia';
        _rep2Activo = config.reporte2['activo'] ?? false;

        _rep3Titulo.text = config.reporte3['titulo'] ?? 'Reporte de Mantenimiento';
        _rep3Activo = config.reporte3['activo'] ?? true;
      });
    }
  }

  Future<void> _saveConfig() async {
    final user = _authController.currentUser;
    if (user == null) return;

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

    final response = await _configController.updateConfig(
      user.id,
      reporte1: rep1,
      reporte2: rep2,
      reporte3: rep3,
    );

    setState(() {
      _isSuccess = response.success;
      _message = response.mensaje;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null) {
      return const Center(child: Text('Inicie sesión para ver configuraciones.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Configuración de Reportes',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Personalice las propiedades de visualización de reporte 1, 2 y 3.',
            style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),

          if (_message != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _isSuccess ? const Color(0xFFD1FAE5) : AppColors.errorContainer,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(
                    _isSuccess ? Icons.check_circle : Icons.error,
                    color: _isSuccess ? const Color(0xFF065F46) : AppColors.onErrorContainer,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _isSuccess ? const Color(0xFF065F46) : AppColors.onErrorContainer,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Reporte 1 Card
          _buildReportConfigCard(
            titleLabel: 'Configuración de Reporte 1',
            textController: _rep1Titulo,
            isActive: _rep1Activo,
            onActiveChanged: (val) {
              setState(() => _rep1Activo = val);
            },
          ),
          const SizedBox(height: 16),

          // Reporte 2 Card
          _buildReportConfigCard(
            titleLabel: 'Configuración de Reporte 2',
            textController: _rep2Titulo,
            isActive: _rep2Activo,
            onActiveChanged: (val) {
              setState(() => _rep2Activo = val);
            },
          ),
          const SizedBox(height: 16),

          // Reporte 3 Card
          _buildReportConfigCard(
            titleLabel: 'Configuración de Reporte 3',
            textController: _rep3Titulo,
            isActive: _rep3Activo,
            onActiveChanged: (val) {
              setState(() => _rep3Activo = val);
            },
          ),
          const SizedBox(height: 24),

          // Action button
          ListenableBuilder(
            listenable: _configController,
            builder: (context, _) {
              final loading = _configController.isLoading;
              return ElevatedButton(
                onPressed: loading ? null : _saveConfig,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                child: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save),
                          SizedBox(width: 8),
                          Text('Guardar Configuración'),
                        ],
                      ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildReportConfigCard({
    required String titleLabel,
    required TextEditingController textController,
    required bool isActive,
    required ValueChanged<bool> onActiveChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingLg),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titleLabel,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Stack(
            clipBehavior: Clip.none,
            children: [
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  hintText: 'Título del reporte...',
                ),
              ),
              Positioned(
                top: -2,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  color: AppColors.surfaceContainerLowest,
                  child: const Text(
                    'Título del Reporte',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Generación de Reporte Activo',
                style: TextStyle(fontSize: 14, color: AppColors.onSurface),
              ),
              Switch(
                value: isActive,
                onChanged: onActiveChanged,
                activeTrackColor: AppColors.secondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
