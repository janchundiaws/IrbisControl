import 'package:flutter/material.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:rflutter_alert/rflutter_alert.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/registry_controller.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/type_plc_controller.dart';
import 'package:frontend/models/registry_model.dart';
import 'package:frontend/models/tipo_model.dart';
import 'package:frontend/models/plc_model.dart';

class RegistryManagementPage extends StatefulWidget {
  const RegistryManagementPage({super.key});

  @override
  State<RegistryManagementPage> createState() => _RegistryManagementPageState();
}

class _RegistryManagementPageState extends State<RegistryManagementPage> {
  final _registryController = RegistryController();
  final _authController = AuthController();
  final _typePlcController = TypePLCController();
  
  // Controladores de formulario dinámico
  final Map<String, TextEditingController> _fieldControllers = {};
  
  // Para añadir campos personalizados adicionales
  final _newKeyController = TextEditingController();
  final _newValueController = TextEditingController();
  
  // Controladores de filtros locales
  final _searchController = TextEditingController();
  final _fechaFilterController = TextEditingController();
  final _horaFilterController = TextEditingController();
  
  String _searchQuery = '';
  String _fechaFilterQuery = '';
  String _horaFilterQuery = '';

  // Selección múltiple para eliminación masiva
  final Set<String> _selectedIds = {};

  int _rowsPerPage = 10;

  String? _message;
  bool _isSuccess = false;

  // Filtros en cascada: Usuario -> Tipo -> PLC
  String? _selectedUserIdForAdmin;
  String? _selectedTipoId;
  String? _selectedPlcId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _fechaFilterController.addListener(_onFechaChanged);
    _horaFilterController.addListener(_onHoraChanged);
    
    _initCascadeFilters();
  }

  Future<void> _initCascadeFilters() async {
    final user = _authController.currentUser;
    if (user == null) return;

    if (user.rol == 'administrador') {
      _selectedUserIdForAdmin = user.id;
      await _authController.getAllUsers();
      if (_authController.users.isNotEmpty &&
          !_authController.users.any((u) => u.id == _selectedUserIdForAdmin)) {
        _selectedUserIdForAdmin = _authController.users.first.id;
      }
      final targetUserId = _selectedUserIdForAdmin ?? user.id;
      await _typePlcController.loadDataForUser(targetUserId);
    } else {
      _selectedUserIdForAdmin = user.id;
      await _typePlcController.loadDataForUser(user.id);
    }

    _registryController.clearRegistries();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _fechaFilterController.removeListener(_onFechaChanged);
    _horaFilterController.removeListener(_onHoraChanged);
    _searchController.dispose();
    _fechaFilterController.dispose();
    _horaFilterController.dispose();
    _newKeyController.dispose();
    _newValueController.dispose();
    for (var controller in _fieldControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
    });
  }

  void _onFechaChanged() {
    setState(() {
      _fechaFilterQuery = _fechaFilterController.text;
    });
  }

  void _onHoraChanged() {
    setState(() {
      _horaFilterQuery = _horaFilterController.text;
    });
  }

  Future<void> _onUserChanged(String? newUserId) async {
    if (newUserId == null || newUserId == _selectedUserIdForAdmin) return;
    setState(() {
      _selectedUserIdForAdmin = newUserId;
      _selectedTipoId = null;
      _selectedPlcId = null;
    });
    _registryController.clearRegistries();
    await _typePlcController.loadDataForUser(newUserId);
    if (mounted) {
      setState(() {});
    }
  }

  void _onTipoChanged(String? newTipoId) {
    if (newTipoId == _selectedTipoId) return;
    setState(() {
      _selectedTipoId = newTipoId;
      _selectedPlcId = null;
    });
    _registryController.clearRegistries();
  }

  Future<void> _onPlcChanged(String? newPlcId) async {
    if (newPlcId == null || newPlcId == _selectedPlcId) return;
    setState(() {
      _selectedPlcId = newPlcId;
    });
    await _loadRegistry();
  }

  Future<void> _loadRegistry() async {
    if (_selectedPlcId == null) {
      _registryController.clearRegistries();
      return;
    }
    
    setState(() {
      _selectedIds.clear();
    });
    
    await _registryController.getRegistriesByPlc(_selectedPlcId!);
    
    if (mounted) {
      setState(() {});
    }
  }

  // Filtrado local por fecha y hora
  List<RegistryModel> get _filteredRegistries {
    final query = _searchQuery.toLowerCase().trim();
    final fechaQuery = _fechaFilterQuery.toLowerCase().trim();
    final horaQuery = _horaFilterQuery.toLowerCase().trim();

    return _registryController.registries.where((reg) {
      final fechaVal = reg.extraFields['fecha']?.toString().toLowerCase() ?? '';
      final horaVal = reg.extraFields['hora']?.toString().toLowerCase() ?? '';

      if (fechaQuery.isNotEmpty && !fechaVal.contains(fechaQuery)) {
        return false;
      }
      if (horaQuery.isNotEmpty && !horaVal.contains(horaQuery)) {
        return false;
      }
      if (query.isEmpty) return true;

      final idMatches = reg.id.toLowerCase().contains(query);
      final extraMatches = reg.extraFields.entries
          .where((e) => e.key != 'fecha' && e.key != 'hora')
          .any((e) => e.value.toString().toLowerCase().contains(query));

      return idMatches || extraMatches;
    }).toList();
  }

  List<Map<String, dynamic>> parseCSV(String csvText) {
    final lines = csvText.split('\n');
    if (lines.isEmpty || lines[0].trim().isEmpty) return [];
    
    final headers = lines[0].split(',').map((h) => h.trim()).toList();
    final List<Map<String, dynamic>> parsed = [];
    
    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      
      final values = line.split(',').map((v) => v.trim()).toList();
      if (values.length != headers.length) continue;
      
      final Map<String, dynamic> row = {};
      for (int j = 0; j < headers.length; j++) {
        final header = headers[j];
        final valStr = values[j];
        
        final numVal = double.tryParse(valStr);
        if (numVal != null) {
          row[header] = numVal;
        } else {
          row[header] = valStr;
        }
      }
      parsed.add(row);
    }
    return parsed;
  }

  void _initFormControllersForEditing(RegistryModel registry) {
    _fieldControllers.clear();
    registry.extraFields.forEach((key, value) {
      _fieldControllers[key] = TextEditingController(text: value.toString());
    });
  }

  void _initDefaultFormControllers(String userType) {
    _fieldControllers.clear();
    _fieldControllers['fecha'] = TextEditingController();
    _fieldControllers['hora'] = TextEditingController();
    _fieldControllers['origen'] = TextEditingController();
    
    if (userType == 'barco') {
      _fieldControllers['nombre_embarcacion'] = TextEditingController();
    } else if (userType == 'auto') {
      _fieldControllers['placa'] = TextEditingController();
    } else {
      _fieldControllers['ruc'] = TextEditingController();
    }
  }

  void _showAddCustomFieldModal(StateSetter setModalState) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusLg),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryContainer,
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          ),
                          child: const Icon(Icons.add_circle_outline, color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Añadir Campo Personalizado',
                            style: TextStyle(
                              fontSize: AppConstants.fontSizeTitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurface,
                              fontFamily: AppConstants.fontFamilyHeading,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20, color: AppColors.onSurfaceVariant),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _newKeyController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del Campo (Clave)',
                            hintText: 'ej: color, anio, cilindrada',
                            prefixIcon: Icon(Icons.vpn_key_outlined, size: 18),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _newValueController,
                          decoration: const InputDecoration(
                            labelText: 'Valor Inicial',
                            hintText: 'ej: Azul, 2024, 2500',
                            prefixIcon: Icon(Icons.edit_note, size: 20),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancelar'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(110, 40),
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: () {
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

                                setModalState(() {
                                  _fieldControllers[key] = TextEditingController(text: val);
                                });
                                _newKeyController.clear();
                                _newValueController.clear();
                                Navigator.pop(context);
                              },
                              icon: const Icon(Icons.check, size: 16),
                              label: const Text('Agregar'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                minimumSize: const Size(110, 40),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showImportCSVModal() {
    if (_selectedPlcId == null) {
      Alert(
        context: context,
        type: AlertType.warning,
        title: "PLC Requerido",
        desc: "Debe seleccionar un PLC en los filtros superiores antes de importar registros.",
        buttons: [
          DialogButton(
            onPressed: () => Navigator.pop(context),
            color: AppColors.primary,
            child: const Text("Entendido", style: TextStyle(color: Colors.white, fontSize: AppConstants.fontSizeBody)),
          )
        ],
      ).show();
      return;
    }

    final csvController = TextEditingController();
    List<Map<String, dynamic>> parsedList = [];
    String? importMessage;
    bool isImportSuccess = false;

    final user = _authController.currentUser;
    final selectedTipo = _typePlcController.tipos.where((t) => t.id == _selectedTipoId).firstOrNull;
    final userType = selectedTipo?.tipo ?? user?.tipo ?? 'barco';
    
    String getTemplate(String type) {
      if (type == 'barco') {
        return 'fecha,hora,origen,nombre_embarcacion,babor,estribor\n'
               '12-12-2022,12:12,Barco,janchundia barco54,12,12\n'
               '12-12-2022,12:12,Barco,janchundia barco11,12,12';
      } else if (type == 'auto') {
        return 'fecha,hora,origen,placa,marca,color\n'
               '12-12-2022,12:12,Auto,PBA-1234,Toyota,Rojo\n'
               '12-12-2022,12:12,Auto,PBA-5678,Hyundai,Azul';
      } else {
        return 'fecha,hora,origen,ruc,razon_social,sucursal\n'
               '12-12-2022,12:12,Empresa,0991234567001,Irbis Corp,Guayaquil\n'
               '12-12-2022,12:12,Empresa,1791234567001,Tech Solutions,Quito';
      }
    }

    csvController.text = getTemplate(userType);
    parsedList = parseCSV(csvController.text);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void updatePreview() {
              setModalState(() {
                parsedList = parseCSV(csvController.text);
              });
            }

            final previewHeaders = parsedList.isNotEmpty ? parsedList.first.keys.toList() : [];

            return Dialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Línea superior decorativa
                      Container(
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                        ),
                      ),
                      // Encabezado del modal
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 16, 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer,
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: const Icon(Icons.upload_file, color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 14),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Importar Registros (CSV)',
                                    style: TextStyle(
                                      fontSize: AppConstants.fontSizeTitle,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.onSurface,
                                      fontFamily: AppConstants.fontFamilyHeading,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Carga masiva de datos en formato delimitado por comas',
                                    style: TextStyle(
                                      fontSize: AppConstants.fontSizeSmall,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                              tooltip: 'Cerrar',
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                      // Contenido
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (importMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isImportSuccess ? AppColors.secondaryContainer : AppColors.errorContainer,
                                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      isImportSuccess ? Icons.check_circle_outline : Icons.error_outline,
                                      color: isImportSuccess ? AppColors.primary : AppColors.onErrorContainer,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        importMessage!,
                                        style: TextStyle(
                                          color: isImportSuccess ? AppColors.primary : AppColors.onErrorContainer,
                                          fontSize: AppConstants.fontSizeBody,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Selector de plantillas
                            Row(
                              children: [
                                const Text(
                                  'Cargar plantilla rápida:',
                                  style: TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.bold, color: AppColors.onSurface),
                                ),
                                const SizedBox(width: 8),
                                ActionChip(
                                  avatar: const Icon(Icons.directions_boat_outlined, size: 16, color: AppColors.primary),
                                  label: const Text('Barco', style: TextStyle(fontSize: AppConstants.fontSizeSmall)),
                                  onPressed: () {
                                    csvController.text = getTemplate('barco');
                                    updatePreview();
                                  },
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  avatar: const Icon(Icons.directions_car_outlined, size: 16, color: AppColors.primary),
                                  label: const Text('Auto', style: TextStyle(fontSize: AppConstants.fontSizeSmall)),
                                  onPressed: () {
                                    csvController.text = getTemplate('auto');
                                    updatePreview();
                                  },
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  avatar: const Icon(Icons.business_outlined, size: 16, color: AppColors.primary),
                                  label: const Text('Empresa', style: TextStyle(fontSize: AppConstants.fontSizeSmall)),
                                  onPressed: () {
                                    csvController.text = getTemplate('empresa');
                                    updatePreview();
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            TextField(
                              controller: csvController,
                              maxLines: 5,
                              style: const TextStyle(
                                fontFamily: AppConstants.fontFamilyBody,
                                fontSize: AppConstants.fontSizeSmall,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Contenido CSV *',
                                hintText: 'columna1,columna2,...\nvalor1,valor2,...',
                                alignLabelWithHint: true,
                              ),
                              onChanged: (_) => updatePreview(),
                            ),
                            const SizedBox(height: 18),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Vista Previa de Importación:',
                                  style: TextStyle(fontSize: AppConstants.fontSizeBody, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                                if (parsedList.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondaryContainer,
                                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                    ),
                                    child: Text(
                                      '${parsedList.length} registros detectados',
                                      style: const TextStyle(fontSize: AppConstants.fontSizeSmall, fontWeight: FontWeight.bold, color: AppColors.primary),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            Container(
                              height: 180,
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.outlineVariant),
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: parsedList.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Ningún registro válido para importar.',
                                        style: TextStyle(color: AppColors.outline, fontSize: AppConstants.fontSizeSmall),
                                      ),
                                    )
                                  : SingleChildScrollView(
                                      scrollDirection: Axis.vertical,
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: DataTable(
                                          headingRowHeight: 34,
                                          dataRowMinHeight: 30,
                                          dataRowMaxHeight: 30,
                                          headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                                          columns: previewHeaders.map((header) {
                                            return DataColumn(
                                              label: Text(
                                                header.toUpperCase(),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppConstants.fontSizeSmall, color: AppColors.onSurface),
                                              ),
                                            );
                                          }).toList(),
                                          rows: parsedList.map((row) {
                                            return DataRow(
                                              cells: previewHeaders.map((header) {
                                                return DataCell(
                                                  Text(
                                                    row[header]?.toString() ?? '',
                                                    style: const TextStyle(fontSize: AppConstants.fontSizeSmall),
                                                  ),
                                                );
                                              }).toList(),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                    // Acciones del modal
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(110, 40),
                            ),
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 12),
                          ListenableBuilder(
                            listenable: _registryController,
                            builder: (context, _) {
                              final loading = _registryController.isLoading;
                              return ElevatedButton.icon(
                                onPressed: loading || parsedList.isEmpty
                                    ? null
                                    : () async {
                                        final targetUserId = user?.rol == 'administrador'
                                            ? (_selectedUserIdForAdmin ?? user?.id)
                                            : user?.id;

                                        final payload = parsedList.map((item) {
                                          final copy = Map<String, dynamic>.from(item);
                                          if (user?.rol == 'administrador' && targetUserId != null) {
                                            copy['usuario_id'] = targetUserId;
                                          }
                                          if (copy['plc_id'] == null && _selectedPlcId != null) {
                                            copy['plc_id'] = _selectedPlcId;
                                          }
                                          return copy;
                                        }).toList();

                                        try {
                                          setModalState(() {});
                                          
                                          final response = await _registryController.createRegistryList(payload);
                                          
                                          setModalState(() {
                                            isImportSuccess = response.success;
                                            importMessage = response.mensaje;
                                          });
                                          
                                          if (response.success) {
                                            _loadRegistry();
                                            Future.delayed(const Duration(milliseconds: 1000), () {
                                              if (context.mounted) {
                                                Navigator.pop(context);
                                              }
                                            });
                                          }
                                        } catch (e) {
                                          setModalState(() {
                                            isImportSuccess = false;
                                            importMessage = 'Error al importar: $e';
                                          });
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                  minimumSize: const Size(160, 40),
                                ),
                                icon: loading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.upload_file, size: 18),
                                label: Text(loading ? 'Importando...' : 'Importar Registros'),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          },
        );
      },
    );
  }

  void _showRegistryFormModal({RegistryModel? editingRegistry}) {
    if (editingRegistry == null && _selectedPlcId == null) {
      Alert(
        context: context,
        type: AlertType.warning,
        title: "PLC Requerido",
        desc: "Debe seleccionar un PLC en los filtros superiores para asociar el nuevo registro.",
        buttons: [
          DialogButton(
            onPressed: () => Navigator.pop(context),
            color: AppColors.primary,
            child: const Text("Entendido", style: TextStyle(color: Colors.white, fontSize: AppConstants.fontSizeBody)),
          )
        ],
      ).show();
      return;
    }

    if (editingRegistry != null) {
      _initFormControllersForEditing(editingRegistry);
    } else {
      final user = _authController.currentUser;
      if (user != null) {
        final targetUser = user.rol == 'administrador'
            ? _authController.users.firstWhere((u) => u.id == _selectedUserIdForAdmin, orElse: () => user)
            : user;
        final selectedTipo = _typePlcController.tipos.where((t) => t.id == _selectedTipoId).firstOrNull;
        _initDefaultFormControllers(selectedTipo?.tipo ?? targetUser.tipo);
      }
    }

    _message = null;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isWide = MediaQuery.of(context).size.width > 640;
            final entries = _fieldControllers.entries.toList();

            Widget buildFieldWidget(MapEntry<String, TextEditingController> entry) {
              final keyName = entry.key;
              final controller = entry.value;
              final label = keyName
                  .split('_')
                  .map((word) => word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
                  .join(' ');

              return TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  prefixIcon: const Icon(Icons.edit_note, size: 20, color: AppColors.onSurfaceVariant),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                    tooltip: 'Eliminar campo',
                    onPressed: () {
                      setModalState(() {
                        _fieldControllers.remove(keyName);
                      });
                    },
                  ),
                ),
              );
            }

            List<Widget> fieldRows = [];
            if (isWide) {
              for (int i = 0; i < entries.length; i += 2) {
                final entry1 = entries[i];
                final entry2 = (i + 1 < entries.length) ? entries[i + 1] : null;
                if (entry2 != null) {
                  fieldRows.add(
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: buildFieldWidget(entry1)),
                          const SizedBox(width: 14),
                          Expanded(child: buildFieldWidget(entry2)),
                        ],
                      ),
                    ),
                  );
                } else {
                  fieldRows.add(
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: buildFieldWidget(entry1),
                    ),
                  );
                }
              }
            } else {
              for (final entry in entries) {
                fieldRows.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: buildFieldWidget(entry),
                  ),
                );
              }
            }

            return Dialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Línea decorativa superior
                      Container(
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                        ),
                      ),
                      // Encabezado del modal
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 16, 14),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.secondaryContainer,
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: Icon(
                                editingRegistry == null ? Icons.post_add_outlined : Icons.edit_note_outlined,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    editingRegistry == null ? 'Crear Nuevo Registro' : 'Editar Registro',
                                    style: const TextStyle(
                                      fontSize: AppConstants.fontSizeTitle,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.onSurface,
                                      fontFamily: AppConstants.fontFamilyHeading,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    editingRegistry == null
                                        ? 'Complete los campos para registrar un nuevo elemento'
                                        : 'Modifique la información del registro ID: ${editingRegistry.id}',
                                    style: const TextStyle(
                                      fontSize: AppConstants.fontSizeSmall,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                              tooltip: 'Cerrar',
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                      // Contenido de campos
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_message != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _isSuccess ? AppColors.secondaryContainer : AppColors.errorContainer,
                                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isSuccess ? Icons.check_circle_outline : Icons.error_outline,
                                      color: _isSuccess ? AppColors.primary : AppColors.onErrorContainer,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _message!,
                                        style: TextStyle(
                                          color: _isSuccess ? AppColors.primary : AppColors.onErrorContainer,
                                          fontSize: AppConstants.fontSizeBody,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                            ],

                            // Sección: Campos del Registro
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.list_alt, size: 18, color: AppColors.primary),
                                    SizedBox(width: 8),
                                    Text(
                                      'Campos del Registro',
                                      style: TextStyle(
                                        fontSize: AppConstants.fontSizeBody,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                        fontFamily: AppConstants.fontFamilyHeading,
                                      ),
                                    ),
                                  ],
                                ),
                                OutlinedButton(
                                  onPressed: () => _showAddCustomFieldModal(setModalState),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(110, 40),
                                  ),
                                  child: const Text('Agregar Campo'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (entries.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.outlineVariant),
                                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                ),
                                child: const Center(
                                  child: Text(
                                    'No hay campos definidos. Use el botón superior para agregar campos.',
                                    style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: AppConstants.fontSizeBody),
                                  ),
                                ),
                              )
                            else
                              ...fieldRows,
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                      // Acciones del modal
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(110, 40),
                              ),
                              child: const Text('Cancelar'),
                            ),
                            const SizedBox(width: 12),
                            ListenableBuilder(
                              listenable: _registryController,
                              builder: (context, _) {
                                final loading = _registryController.isLoading;
                                return ElevatedButton.icon(
                                  onPressed: loading
                                    ? null
                                    : () async {
                                        final user = _authController.currentUser;
                                        if (user == null) return;

                                        final Map<String, dynamic> data = {};
                                        _fieldControllers.forEach((key, controller) {
                                          final text = controller.text.trim();
                                          final number = double.tryParse(text);
                                          if (number != null) {
                                            data[key] = number;
                                          } else {
                                            data[key] = text;
                                          }
                                        });

                                        if (editingRegistry != null) {
                                          data['id'] = editingRegistry.id;
                                        } else if (_selectedPlcId != null) {
                                          data['plc_id'] = _selectedPlcId;
                                        }

                                        final targetUserId = user.rol == 'administrador'
                                            ? (_selectedUserIdForAdmin ?? user.id)
                                            : user.id;

                                        if (user.rol == 'administrador') {
                                          data['usuario_id'] = targetUserId;
                                        }

                                        final response = editingRegistry != null
                                            ? await _registryController.updateRegistry(targetUserId, data)
                                            : await _registryController.createRegistry(data);

                                        setModalState(() {
                                          _isSuccess = response.success;
                                          _message = response.mensaje;
                                        });

                                        if (response.success) {
                                          _loadRegistry();
                                          Future.delayed(const Duration(milliseconds: 600), () {
                                            if (context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          });
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.onPrimary,
                                  minimumSize: const Size(160, 40),
                                ),
                                icon: loading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.check, size: 18),
                                label: Text(
                                  loading
                                      ? 'Guardando...'
                                      : (editingRegistry == null ? 'Crear Registro' : 'Guardar Cambios'),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          },
        );
      },
    );
  }

  void _deleteSelectedRegistries() {
    if (_selectedIds.isEmpty) return;

    Alert(
      context: context,
      type: AlertType.warning,
      title: "Eliminar Registros",
      desc: "¿Está seguro de eliminar de manera masiva los ${_selectedIds.length} registros seleccionados?\nEsta acción no se puede deshacer.",
      style: AlertStyle(
        animationType: AnimationType.fromTop,
        isCloseButton: false,
        isOverlayTapDismiss: true,
        descStyle: const TextStyle(
          fontSize: AppConstants.fontSizeBody,
          color: AppColors.onSurfaceVariant,
          fontFamily: AppConstants.fontFamilyBody,
        ),
        titleStyle: const TextStyle(
          fontSize: AppConstants.fontSizeTitle,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
          fontFamily: AppConstants.fontFamilyHeading,
        ),
        alertBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
        titleTextAlign: TextAlign.center,
        descTextAlign: TextAlign.center,
      ),
      buttons: [
        DialogButton(
          onPressed: () => Navigator.pop(context),
          color: AppColors.surfaceContainerHigh,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Cancelar",
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.w600,
              fontFamily: AppConstants.fontFamilyBody,
            ),
          ),
        ),
        DialogButton(
          onPressed: () async {
            Navigator.pop(context);
            final response = await _registryController.deleteRegistries(_selectedIds.toList());
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(response.mensaje),
                backgroundColor: response.success ? AppColors.secondary : AppColors.error,
              ),
            );
            if (response.success) {
              setState(() {
                _selectedIds.clear();
              });
              _loadRegistry();
            }
          },
          color: AppColors.error,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Eliminar",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.bold,
              fontFamily: AppConstants.fontFamilyBody,
            ),
          ),
        ),
      ],
    ).show();
  }

  void _confirmDeleteRegistry(RegistryModel reg) {
    Alert(
      context: context,
      type: AlertType.warning,
      title: "Eliminar Registro",
      desc: "¿Estás seguro de que deseas eliminar este registro (${reg.id.toUpperCase()})?\nEsta acción no se puede deshacer.",
      style: AlertStyle(
        animationType: AnimationType.fromTop,
        isCloseButton: false,
        isOverlayTapDismiss: true,
        descStyle: const TextStyle(
          fontSize: AppConstants.fontSizeBody,
          color: AppColors.onSurfaceVariant,
          fontFamily: AppConstants.fontFamilyBody,
        ),
        titleStyle: const TextStyle(
          fontSize: AppConstants.fontSizeTitle,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
          fontFamily: AppConstants.fontFamilyHeading,
        ),
        alertBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
        titleTextAlign: TextAlign.center,
        descTextAlign: TextAlign.center,
      ),
      buttons: [
        DialogButton(
          onPressed: () => Navigator.pop(context),
          color: AppColors.surfaceContainerHigh,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Cancelar",
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.w600,
              fontFamily: AppConstants.fontFamilyBody,
            ),
          ),
        ),
        DialogButton(
          onPressed: () async {
            Navigator.pop(context);
            final response = await _registryController.deleteRegistries([reg.id]);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(response.mensaje),
                backgroundColor: response.success ? AppColors.secondary : AppColors.error,
              ),
            );
            if (response.success) {
              setState(() {
                _selectedIds.remove(reg.id);
              });
              _loadRegistry();
            }
          },
          color: AppColors.error,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Eliminar",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.bold,
              fontFamily: AppConstants.fontFamilyBody,
            ),
          ),
        ),
      ],
    ).show();
  }

  Widget _buildFilterCard({
    required String title,
    required IconData icon,
    required Widget child,
    bool isEnabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: isEnabled ? AppColors.primary : AppColors.outline),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: AppConstants.fontSizeSmall,
                fontWeight: FontWeight.bold,
                color: isEnabled ? AppColors.onSurface : AppColors.outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isEnabled ? AppColors.surfaceContainerLowest : AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            border: Border.all(
              color: isEnabled ? AppColors.outlineVariant : AppColors.outlineVariant.withOpacity(0.5),
            ),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _buildUserSelector(dynamic user) {
    final isAdmin = user.rol == 'administrador';
    final usersList = _authController.users;

    if (!isAdmin) {
      return _buildFilterCard(
        title: 'Usuario',
        icon: Icons.person_outline,
        child: Row(
          children: [
            const Icon(Icons.person, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${user.nombre} ${user.apellido} (${user.cedula})',
                style: const TextStyle(fontSize: AppConstants.fontSizeBody, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    if (usersList.isEmpty && _authController.isLoading) {
      return _buildFilterCard(
        title: 'Usuario',
        icon: Icons.person_outline,
        child: const Text('Cargando usuarios...', style: TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant)),
      );
    }

    return _buildFilterCard(
      title: 'Usuario',
      icon: Icons.person_outline,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: usersList.any((u) => u.id == _selectedUserIdForAdmin) ? _selectedUserIdForAdmin : null,
          isExpanded: true,
          hint: const Text('Seleccione un usuario', style: TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant)),
          items: usersList.map((u) {
            return DropdownMenuItem<String>(
              value: u.id,
              child: Text(
                '${u.fullName} (${u.cedula})',
                style: const TextStyle(fontSize: AppConstants.fontSizeBody),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) {
              _onUserChanged(val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildTipoSelector() {
    final tipos = _typePlcController.tipos;
    final isEnabled = _selectedUserIdForAdmin != null && !_typePlcController.isLoading;

    return _buildFilterCard(
      title: 'Tipo',
      icon: Icons.category_outlined,
      isEnabled: isEnabled,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: tipos.any((t) => t.id == _selectedTipoId) ? _selectedTipoId : null,
          isExpanded: true,
          disabledHint: Text(
            _selectedUserIdForAdmin == null
                ? 'Seleccione usuario'
                : (_typePlcController.isLoading ? 'Cargando tipos...' : 'Sin tipos registrados'),
            style: const TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant),
          ),
          hint: Text(
            tipos.isEmpty ? 'Sin tipos registrados' : 'Seleccione Tipo',
            style: const TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant),
          ),
          items: isEnabled
              ? tipos.map((t) {
                  return DropdownMenuItem<String>(
                    value: t.id,
                    child: Row(
                      children: [
                        Icon(t.icon, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${t.nombre} (${t.displayTipo})',
                            style: const TextStyle(fontSize: AppConstants.fontSizeBody),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList()
              : null,
          onChanged: isEnabled
              ? (val) {
                  _onTipoChanged(val);
                }
              : null,
        ),
      ),
    );
  }

  Widget _buildPlcSelector() {
    final availablePlcs = _selectedTipoId != null
        ? _typePlcController.plcs.where((p) => p.tipoId == _selectedTipoId).toList()
        : <PLCModel>[];
    final isEnabled = _selectedTipoId != null && availablePlcs.isNotEmpty;

    return _buildFilterCard(
      title: 'PLC',
      icon: Icons.memory_outlined,
      isEnabled: isEnabled,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: availablePlcs.any((p) => p.id == _selectedPlcId) ? _selectedPlcId : null,
          isExpanded: true,
          disabledHint: Text(
            _selectedTipoId == null
                ? 'Seleccione tipo primero'
                : 'Sin PLCs en este tipo',
            style: const TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant),
          ),
          hint: Text(
            availablePlcs.isEmpty ? 'Sin PLCs en este tipo' : 'Seleccione PLC',
            style: const TextStyle(fontSize: AppConstants.fontSizeBody, color: AppColors.onSurfaceVariant),
          ),
          items: isEnabled
              ? availablePlcs.map((p) {
                  return DropdownMenuItem<String>(
                    value: p.id,
                    child: Row(
                      children: [
                        const Icon(Icons.memory, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${p.nombre} (${p.ubicacion})',
                            style: const TextStyle(fontSize: AppConstants.fontSizeBody),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList()
              : null,
          onChanged: isEnabled
              ? (val) {
                  _onPlcChanged(val);
                }
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null) {
      return const Center(child: Text('Inicie sesión para gestionar registros.'));
    }

    final targetUser = user.rol == 'administrador'
        ? _authController.users.firstWhere((u) => u.id == _selectedUserIdForAdmin, orElse: () => user)
        : user;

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
                      'GESTIÓN DE REGISTROS',
                      style: TextStyle(
                        fontSize: AppConstants.fontSizeDisplay,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontFamily: AppConstants.fontFamilyHeading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Visualización de registros',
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
                  OutlinedButton.icon(
                    onPressed: () => _showImportCSVModal(),
                    icon: const Icon(Icons.upload_file, size: 16),
                    label: const Text('Importar Registros'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(150, 40),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showRegistryFormModal(),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Crear Registro'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(130, 40),
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          // Sección de Filtros en Cascada (Usuario -> Tipo -> PLC)
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (_registryController.isLoading || _typePlcController.isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                ListenableBuilder(
                  listenable: Listenable.merge([_authController, _typePlcController]),
                  builder: (context, _) {
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final isDesktop = constraints.maxWidth >= 850;
                        if (isDesktop) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildUserSelector(user)),
                              const SizedBox(width: 12),
                              Expanded(child: _buildTipoSelector()),
                              const SizedBox(width: 12),
                              Expanded(child: _buildPlcSelector()),
                            ],
                          );
                        } else {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildUserSelector(user),
                              const SizedBox(height: 12),
                              _buildTipoSelector(),
                              const SizedBox(height: 12),
                              _buildPlcSelector(),
                            ],
                          );
                        }
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          // Bento Filter Section
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search, size: 20),
                      hintText: 'Buscar por ID o propiedades...',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _fechaFilterController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.calendar_today, size: 18),
                      hintText: 'Filtrar Fecha...',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _horaFilterController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.access_time, size: 18),
                      hintText: 'Filtrar Hora...',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Banner de Eliminación Masiva
          if (_selectedIds.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.errorContainer,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: AppColors.error.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_selectedIds.length} registros seleccionados',
                    style: const TextStyle(
                      color: AppColors.onErrorContainer,
                      fontWeight: FontWeight.w600,
                      fontSize: AppConstants.fontSizeBody,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _deleteSelectedRegistries,
                    icon: const Icon(Icons.delete_sweep, size: 18),
                    label: const Text('Eliminar Masivamente'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(160, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Tabla de Registros del Usuario
          const Divider(color: AppColors.outlineVariant),
          const SizedBox(height: 12),

          ListenableBuilder(
            listenable: _registryController,
            builder: (context, _) {
              final filtered = _filteredRegistries;
              
              if (_registryController.isLoading && filtered.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (_selectedPlcId == null) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  alignment: Alignment.center,
                  child: const Column(
                    children: [
                      Icon(Icons.filter_alt_outlined, size: 48, color: AppColors.outline),
                      SizedBox(height: 12),
                      Text(
                        'Seleccione un PLC en los filtros superiores para visualizar sus registros.',
                        style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: AppConstants.fontSizeBody),
                      ),
                    ],
                  ),
                );
              }

              if (_registryController.registries.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  alignment: Alignment.center,
                  child: const Column(
                    children: [
                      Icon(Icons.list_alt, size: 48, color: AppColors.outline),
                      SizedBox(height: 12),
                      Text('No hay registros guardados para este PLC.', style: TextStyle(color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                );
              }

              if (filtered.isEmpty) {
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  alignment: Alignment.center,
                  child: const Text('Ningún registro coincide con los filtros especificados.'),
                );
              }
              
              // 1. Obtener todas las claves dinámicas (excluyendo fecha y hora) de los registros filtrados
              final allKeys = <String>{};
              for (var reg in filtered) {
                for (var key in reg.extraFields.keys) {
                  if (key != 'fecha' && key != 'hora') {
                    allKeys.add(key);
                  }
                }
              }
              final sortedKeys = allKeys.toList()..sort();

              final double calculatedMinWidth = (500.0 + sortedKeys.length * 130.0).clamp(1100.0, 4000.0);

              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: (_rowsPerPage * 56.0 + 130).clamp(350.0, 760.0),
                  child: PaginatedDataTable2(
                    minWidth: calculatedMinWidth,
                    columnSpacing: 16,
                    horizontalMargin: 16,
                    wrapInCard: false,
                    showFirstLastButtons: true,
                    rowsPerPage: _rowsPerPage,
                    availableRowsPerPage: const [5, 10, 20, 50],
                    onRowsPerPageChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _rowsPerPage = val;
                        });
                      }
                    },
                    headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                    showCheckboxColumn: true,
                    onSelectAll: (selected) {
                      setState(() {
                        if (selected == true) {
                          _selectedIds.addAll(filtered.map((reg) => reg.id));
                        } else {
                          _selectedIds.clear();
                        }
                      });
                    },
                    columns: [
                      const DataColumn2(
                        label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold)),
                        fixedWidth: 90,
                      ),
                      const DataColumn2(
                        label: Text('ID', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.L,
                      ),
                      const DataColumn2(
                        label: Text('Fecha', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.M,
                      ),
                      const DataColumn2(
                        label: Text('Hora', style: TextStyle(fontWeight: FontWeight.bold)),
                        size: ColumnSize.S,
                      ),
                      ...sortedKeys.map((key) {
                        final label = key
                            .split('_')
                            .map((word) => word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
                            .join(' ');
                        return DataColumn2(
                          label: Text(
                            label,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          size: ColumnSize.M,
                        );
                      }),
                    ],
                    source: _RegistryDataTableSource(
                      registries: filtered,
                      sortedKeys: sortedKeys,
                      selectedIds: _selectedIds,
                      onSelectRow: (id, isSelected) {
                        setState(() {
                          if (isSelected) {
                            _selectedIds.add(id);
                          } else {
                            _selectedIds.remove(id);
                          }
                        });
                      },
                      onEdit: (reg) => _showRegistryFormModal(editingRegistry: reg),
                      onDelete: (reg) => _confirmDeleteRegistry(reg),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RegistryDataTableSource extends DataTableSource {
  final List<RegistryModel> registries;
  final List<String> sortedKeys;
  final Set<String> selectedIds;
  final void Function(String id, bool isSelected) onSelectRow;
  final void Function(RegistryModel) onEdit;
  final void Function(RegistryModel) onDelete;

  _RegistryDataTableSource({
    required this.registries,
    required this.sortedKeys,
    required this.selectedIds,
    required this.onSelectRow,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= registries.length) return null;
    final reg = registries[index];
    final displayFecha = reg.extraFields['fecha']?.toString() ?? 'N/A';
    final displayHora = reg.extraFields['hora']?.toString() ?? 'N/A';
    final displayId = reg.id.toUpperCase();

    return DataRow2.byIndex(
      index: index,
      selected: selectedIds.contains(reg.id),
      onSelectChanged: (selected) {
        if (selected != null) {
          onSelectRow(reg.id, selected);
        }
      },
      cells: [
        DataCell(
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () => onEdit(reg),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                onPressed: () => onDelete(reg),
              ),
            ],
          ),
        ),
        DataCell(Text(displayId, style: const TextStyle(fontWeight: FontWeight.bold))),
        DataCell(Text(displayFecha)),
        DataCell(Text(displayHora)),
        ...sortedKeys.map((key) {
          final rawVal = reg.extraFields[key];
          String val;
          if (rawVal is Map) {
            if (key == 'tipo') {
              final nombre = rawVal['nombre']?.toString();
              final tipo = rawVal['tipo']?.toString();
              if (nombre != null && tipo != null) {
                val = '$nombre ($tipo)';
              } else {
                val = nombre ?? tipo ?? rawVal.toString();
              }
            } else if (key == 'plc') {
              val = rawVal['nombre']?.toString() ?? rawVal.toString();
            } else {
              val = rawVal.entries.map((e) => '${e.key}: ${e.value}').join(', ');
            }
          } else {
            val = rawVal?.toString() ?? '-';
          }
          return DataCell(Text(val));
        }),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => registries.length;

  @override
  int get selectedRowCount => registries.where((r) => selectedIds.contains(r.id)).length;
}
