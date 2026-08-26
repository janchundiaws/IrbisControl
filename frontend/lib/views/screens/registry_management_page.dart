import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/registry_controller.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/models/registry_model.dart';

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
  
  // Controladores de filtros locales
  final _searchController = TextEditingController();
  final _fechaFilterController = TextEditingController();
  final _horaFilterController = TextEditingController();
  
  String _searchQuery = '';
  String _fechaFilterQuery = '';
  String _horaFilterQuery = '';

  // Selección múltiple para eliminación masiva
  final Set<String> _selectedIds = {};

  String? _message;
  bool _isSuccess = false;

  // ID del usuario seleccionado (si se es Administrador)
  String? _selectedUserIdForAdmin;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _fechaFilterController.addListener(_onFechaChanged);
    _horaFilterController.addListener(_onHoraChanged);
    
    final user = _authController.currentUser;
    if (user != null && user.rol == 'administrador') {
      _selectedUserIdForAdmin = user.id;
      _authController.getAllUsers().then((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
    _loadRegistry();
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

  Future<void> _loadRegistry() async {
    final user = _authController.currentUser;
    if (user == null) return;
    
    setState(() {
      _selectedIds.clear();
    });
    
    if (user.rol == 'administrador') {
      final targetUserId = _selectedUserIdForAdmin ?? user.id;
      await _registryController.getRegistryAdmin(targetUserId);
    } else {
      await _registryController.getRegistry(user.id);
    }
    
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
                child: const Text('Agregar Campo'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRegistryFormModal({RegistryModel? editingRegistry}) {
    if (editingRegistry != null) {
      _initFormControllersForEditing(editingRegistry);
    } else {
      final user = _authController.currentUser;
      if (user != null) {
        final targetUser = user.rol == 'administrador'
            ? _authController.users.firstWhere((u) => u.id == _selectedUserIdForAdmin, orElse: () => user)
            : user;
        _initDefaultFormControllers(targetUser.tipo);
      }
    }

    _message = null;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              title: Text(
                editingRegistry == null ? 'Crear Nuevo Registro' : 'Editar Registro',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_message != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _isSuccess ? const Color(0xFFD1FAE5) : AppColors.errorContainer,
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          ),
                          child: Text(
                            _message!,
                            style: TextStyle(
                              color: _isSuccess ? const Color(0xFF065F46) : AppColors.onErrorContainer,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      
                      ..._fieldControllers.entries.map((entry) {
                        final keyName = entry.key;
                        final controller = entry.value;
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
                                      setModalState(() {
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
                      
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: () => _showAddCustomFieldModal(setModalState),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text('Campo Personalizado'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 40),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ListenableBuilder(
                  listenable: _registryController,
                  builder: (context, _) {
                    final loading = _registryController.isLoading;
                    return ElevatedButton(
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
                                if (mounted) {
                                  Navigator.pop(context);
                                }
                              }
                            },
                      child: loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Guardar'),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteSelectedRegistries() async {
    if (_selectedIds.isEmpty) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Registros'),
        content: Text('¿Está seguro de eliminar de manera masiva los ${_selectedIds.length} registros seleccionados?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );

    if (confirm != true) return;

    final response = await _registryController.deleteRegistries(_selectedIds.toList());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response.mensaje),
          backgroundColor: response.success ? AppColors.secondary : AppColors.error,
        ),
      );
    }

    if (response.success) {
      _loadRegistry();
    }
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
                      'Gestión de Registros',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.rol == 'administrador'
                          ? 'Visualizando registros de: ${targetUser.fullName} (${targetUser.tipo.toUpperCase()})'
                          : 'Su cuenta está asociada a registros de tipo: ${user.tipo.toUpperCase()}',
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
                onPressed: () => _showRegistryFormModal(),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Crear Registro'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(130, 40),
                ),
              ),
            ],
          ),
          
          if (user.rol == 'administrador') ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                border: Border.all(color: AppColors.outlineVariant),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_search_outlined, color: AppColors.primary, size: 20),
                  const SizedBox(width: 12),
                  const Text(
                    'Visualizar registros de:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: _authController,
                      builder: (context, _) {
                        final usersList = _authController.users;
                        if (usersList.isEmpty) {
                          return const Text('Cargando usuarios...');
                        }
                        
                        final hasSelected = usersList.any((u) => u.id == _selectedUserIdForAdmin);
                        if (!hasSelected && usersList.isNotEmpty) {
                          _selectedUserIdForAdmin = usersList.first.id;
                        }

                        return DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedUserIdForAdmin,
                            isExpanded: true,
                            items: usersList.map((u) {
                              return DropdownMenuItem<String>(
                                value: u.id,
                                child: Text('${u.fullName} (${u.tipo.toUpperCase()} - ${u.rol.toUpperCase()})'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedUserIdForAdmin = val;
                                });
                                _loadRegistry();
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
          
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
                      fontSize: 13,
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
          const Text(
            'Registros Recientes del Sistema',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(height: 4),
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
                      Text('No hay registros guardados para este usuario.', style: TextStyle(color: AppColors.onSurfaceVariant)),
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

              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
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
                      const DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.bold))),
                      const DataColumn(label: Text('Fecha', style: TextStyle(fontWeight: FontWeight.bold))),
                      const DataColumn(label: Text('Hora', style: TextStyle(fontWeight: FontWeight.bold))),
                      ...sortedKeys.map((key) {
                        final label = key
                            .split('_')
                            .map((word) => word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1)}' : '')
                            .join(' ');
                        return DataColumn(
                          label: Text(
                            label,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      }),
                      const DataColumn(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: filtered.map((reg) {
                      final displayFecha = reg.extraFields['fecha']?.toString() ?? 'N/A';
                      final displayHora = reg.extraFields['hora']?.toString() ?? 'N/A';
                      final displayId = reg.id.toUpperCase();

                      return DataRow(
                        selected: _selectedIds.contains(reg.id),
                        onSelectChanged: (selected) {
                          setState(() {
                            if (selected == true) {
                              _selectedIds.add(reg.id);
                            } else {
                              _selectedIds.remove(reg.id);
                            }
                          });
                        },
                        cells: [
                          DataCell(Text(displayId, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(displayFecha)),
                          DataCell(Text(displayHora)),
                          ...sortedKeys.map((key) {
                            final val = reg.extraFields[key]?.toString() ?? '-';
                            return DataCell(Text(val));
                          }),
                          DataCell(Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, color: AppColors.secondary, size: 18),
                                onPressed: () {
                                  _showRegistryFormModal(editingRegistry: reg);
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                onPressed: () async {
                                  final response = await _registryController.deleteRegistries([reg.id]);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(response.mensaje),
                                        backgroundColor: response.success ? AppColors.secondary : AppColors.error,
                                      ),
                                    );
                                  }
                                  if (response.success) {
                                    _loadRegistry();
                                  }
                                },
                              ),
                            ],
                          )),
                        ],
                      );
                    }).toList(),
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
