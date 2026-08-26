import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/registry_controller.dart';
import 'package:frontend/controllers/auth_controller.dart';

class RegistryManagementPage extends StatefulWidget {
  const RegistryManagementPage({super.key});

  @override
  State<RegistryManagementPage> createState() => _RegistryManagementPageState();
}

class _RegistryManagementPageState extends State<RegistryManagementPage> {
  final _registryController = RegistryController();
  final _authController = AuthController();
  
  // Controladores de formulario dinámico
  final Map<String, TextEditingController> _fieldControllers = {};
  
  // Para añadir campos personalizados adicionales
  final _newKeyController = TextEditingController();
  final _newValueController = TextEditingController();

  String? _message;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadRegistry();
  }

  @override
  void dispose() {
    _newKeyController.dispose();
    _newValueController.dispose();
    for (var controller in _fieldControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadRegistry() async {
    final user = _authController.currentUser;
    if (user == null) return;

    final response = await _registryController.getRegistry(user.id);
    if (response.success && _registryController.currentRegistry != null) {
      _initFormControllers();
    } else {
      // Si no existe, inicializamos los controladores con los campos base de su tipo
      _initDefaultFormControllers(user.tipo);
    }
  }

  void _initFormControllers() {
    final registry = _registryController.currentRegistry!;
    _fieldControllers.clear();
    
    // Rellenamos controladores con los datos dinámicos (extraFields)
    registry.extraFields.forEach((key, value) {
      _fieldControllers[key] = TextEditingController(text: value.toString());
    });
    setState(() {});
  }

  void _initDefaultFormControllers(String userType) {
    _fieldControllers.clear();
    if (userType == 'barco') {
      _fieldControllers['nombre_embarcacion'] = TextEditingController();
      _fieldControllers['matricula'] = TextEditingController();
      _fieldControllers['eslora'] = TextEditingController();
    } else if (userType == 'auto') {
      _fieldControllers['placa'] = TextEditingController();
      _fieldControllers['marca'] = TextEditingController();
      _fieldControllers['modelo'] = TextEditingController();
    } else {
      // empresa
      _fieldControllers['ruc'] = TextEditingController();
      _fieldControllers['razon_social'] = TextEditingController();
      _fieldControllers['direccion'] = TextEditingController();
    }
    setState(() {});
  }

  Future<void> _saveRegistry() async {
    final user = _authController.currentUser;
    if (user == null) return;

    setState(() {
      _message = null;
    });

    // Construir mapa de datos dinámicos a enviar
    final Map<String, dynamic> data = {};
    _fieldControllers.forEach((key, controller) {
      final text = controller.text.trim();
      // Intentar castear números si aplica
      final number = double.tryParse(text);
      if (number != null) {
        data[key] = number;
      } else {
        data[key] = text;
      }
    });

    final hasRegistry = _registryController.currentRegistry != null;
    final response = hasRegistry
        ? await _registryController.updateRegistry(user.id, data)
        : await _registryController.createRegistry(data);

    setState(() {
      _isSuccess = response.success;
      _message = response.mensaje;
    });

    if (response.success) {
      _loadRegistry();
    }
  }

  void _addCustomField() {
    final key = _newKeyController.text.trim();
    final val = _newValueController.text.trim();

    if (key.isEmpty || val.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La clave y valor personalizados son obligatorios')),
      );
      return;
    }

    if (_fieldControllers.containsKey(key)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta clave ya existe')),
      );
      return;
    }

    setState(() {
      _fieldControllers[key] = TextEditingController(text: val);
      _newKeyController.clear();
      _newValueController.clear();
    });
    Navigator.pop(context); // Cerrar bottomsheet
  }

  void _showAddCustomFieldModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusLg)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16, 
            16, 
            16, 
            MediaQuery.of(context).viewInsets.bottom + 24
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Añadir Campo Personalizado',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _newKeyController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del Campo (Clave)',
                  hintText: 'ej: color, anio, cilindrada',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _newValueController,
                decoration: const InputDecoration(
                  labelText: 'Valor del Campo',
                  hintText: 'ej: Azul, 2024, 2500',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _addCustomField,
                child: const Text('Agregar Campo'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null) {
      return const Center(child: Text('Inicie sesión para gestionar registros.'));
    }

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
                      'Gestión de Registros',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Su cuenta está asociada a registros de tipo: ${user.tipo.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant.withOpacity(0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _showAddCustomFieldModal,
                icon: const Icon(Icons.add_box_outlined, size: 16),
                label: const Text('+ Campo'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(100, 40),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Formulario de edición del registro dinámico
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingLg),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.secondaryContainer.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.list_alt, color: AppColors.secondary),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detalles del Registro',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                          Text(
                            'Los campos varían y soportan adiciones dinámicas',
                            style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.surfaceContainerHigh),
                const SizedBox(height: 16),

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

                if (_fieldControllers.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        'Cargando campos del registro...',
                        style: TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ),
                ] else ...[
                  // Render de todos los campos que tenemos configurados en el mapa
                  ..._fieldControllers.entries.map((entry) {
                    final keyName = entry.key;
                    final controller = entry.value;
                    
                    // Formatear la etiqueta de la clave (ej: nombre_embarcacion -> Nombre Embarcacion)
                    final label = keyName
                        .split('_')
                        .map((word) => word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
                        .join(' ');

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          TextFormField(
                            controller: controller,
                            decoration: InputDecoration(
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                onPressed: () {
                                  setState(() {
                                    _fieldControllers.remove(keyName);
                                  });
                                },
                              ),
                            ),
                          ),
                          Positioned(
                            top: -2,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              color: AppColors.surfaceContainerLowest,
                              child: Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 8),

                ListenableBuilder(
                  listenable: _registryController,
                  builder: (context, _) {
                    final loading = _registryController.isLoading;
                    return ElevatedButton(
                      onPressed: loading ? null : _saveRegistry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        minimumSize: const Size(double.infinity, 44),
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
                                Icon(Icons.save, size: 16),
                                SizedBox(width: 8),
                                Text('Guardar Registro'),
                              ],
                            ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Tabla decorativa de Registros Históricos (Basada en el mockup)
          const Text(
            'Registros Recientes del Sistema',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(height: 4),
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: 12),

          // Tabla decorativa responsive
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(AppColors.surfaceContainerLow),
                columns: const [
                  DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Fecha / Hora', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Dato 1', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Dato 2', style: TextStyle(fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Dato 3', style: TextStyle(fontWeight: FontWeight.bold))),
                ],
                rows: [
                  DataRow(cells: [
                    const DataCell(Text('REQ-8902', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.errorContainer, borderRadius: BorderRadius.circular(AppConstants.radiusFull)),
                      child: const Text('Error', style: TextStyle(color: AppColors.onErrorContainer, fontSize: 11, fontWeight: FontWeight.bold)),
                    )),
                    const DataCell(Text('14/05/24 08:30')),
                    const DataCell(Text('SRV-MAIN-01')),
                    const DataCell(Text('Autenticación')),
                    const DataCell(Text('ERR-503', style: TextStyle(color: AppColors.error))),
                  ]),
                  DataRow(cells: [
                    const DataCell(Text('REQ-8901', style: TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(AppConstants.radiusFull)),
                      child: const Text('Aprobado', style: TextStyle(color: Color(0xFF166534), fontSize: 11, fontWeight: FontWeight.bold)),
                    )),
                    const DataCell(Text('14/05/24 08:25')),
                    const DataCell(Text('A. Torres')),
                    const DataCell(Text('Administrador')),
                    const DataCell(Text('192.168.1.45')),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
