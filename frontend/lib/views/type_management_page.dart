import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:rflutter_alert/rflutter_alert.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/controllers/type_plc_controller.dart';
import 'package:frontend/models/tipo_model.dart';
import 'package:frontend/models/plc_model.dart';
import 'package:frontend/models/user_model.dart';

class TypeManagementPage extends StatefulWidget {
  const TypeManagementPage({super.key});

  @override
  State<TypeManagementPage> createState() => _TypeManagementPageState();
}

class _TypeManagementPageState extends State<TypeManagementPage>
    with SingleTickerProviderStateMixin {
  final _authController = AuthController();
  final _typePlcController = TypePLCController();

  late TabController _tabController;

  // Filtros para Tipos
  final _tipoSearchController = TextEditingController();
  String _tipoSearchQuery = '';
  String _tipoCategoryFilter = 'todos'; // todos, barco, industria, camaronera

  // Filtros para PLCs
  final _plcSearchController = TextEditingController();
  String _plcSearchQuery = '';
  String? _plcSelectedTipoIdFilter; // null = todos los tipos

  // Paginación
  int _rowsPerPageTipos = AppConstants.defaultPageSize;
  int _rowsPerPagePlcs = AppConstants.defaultPageSize;

  // Usuario seleccionado para Administradores
  String? _selectedUserIdForAdmin;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _tipoSearchController.addListener(() {
      setState(() {
        _tipoSearchQuery = _tipoSearchController.text.trim().toLowerCase();
      });
    });

    _plcSearchController.addListener(() {
      setState(() {
        _plcSearchQuery = _plcSearchController.text.trim().toLowerCase();
      });
    });

    final currentUser = _authController.currentUser;
    if (currentUser != null) {
      _selectedUserIdForAdmin = currentUser.id;
      if (currentUser.rol == 'administrador') {
        _authController.getAllUsers().then((_) {
          if (mounted) setState(() {});
        });
      }
      _loadData();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tipoSearchController.dispose();
    _plcSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final user = _authController.currentUser;
    if (user == null) return;

    final targetUserId = user.rol == 'administrador'
        ? (_selectedUserIdForAdmin ?? user.id)
        : user.id;

    await _typePlcController.loadDataForUser(targetUserId);
    if (mounted) {
      setState(() {
        // Si el filtro de tipo para PLCs ya no existe en los tipos actuales, resetearlo
        if (_plcSelectedTipoIdFilter != null &&
            !_typePlcController.tipos.any((t) => t.id == _plcSelectedTipoIdFilter)) {
          _plcSelectedTipoIdFilter = null;
        }
      });
    }
  }

  UserModel? get _currentTargetUser {
    final user = _authController.currentUser;
    if (user == null) return null;
    if (user.rol != 'administrador') return user;
    if (_authController.users.isEmpty) return user;
    return _authController.users.firstWhere(
      (u) => u.id == _selectedUserIdForAdmin,
      orElse: () => user,
    );
  }

  // Filtrado de Tipos
  List<TipoModel> get _filteredTipos {
    return _typePlcController.tipos.where((t) {
      if (_tipoCategoryFilter != 'todos' &&
          t.tipo.toLowerCase() != _tipoCategoryFilter.toLowerCase()) {
        return false;
      }
      if (_tipoSearchQuery.isEmpty) return true;

      final nameMatch = t.nombre.toLowerCase().contains(_tipoSearchQuery);
      final idMatch = t.id.toLowerCase().contains(_tipoSearchQuery);
      final obsMatch = (t.observacion ?? '').toLowerCase().contains(_tipoSearchQuery);
      final tipoMatch = t.tipo.toLowerCase().contains(_tipoSearchQuery);

      return nameMatch || idMatch || obsMatch || tipoMatch;
    }).toList();
  }

  // Filtrado de PLCs
  List<PLCModel> get _filteredPlcs {
    return _typePlcController.plcs.where((p) {
      if (_plcSelectedTipoIdFilter != null && p.tipoId != _plcSelectedTipoIdFilter) {
        return false;
      }
      if (_plcSearchQuery.isEmpty) return true;

      final nameMatch = p.nombre.toLowerCase().contains(_plcSearchQuery);
      final ubiMatch = p.ubicacion.toLowerCase().contains(_plcSearchQuery);
      final idMatch = p.id.toLowerCase().contains(_plcSearchQuery);
      final obsMatch = (p.observacion ?? '').toLowerCase().contains(_plcSearchQuery);

      return nameMatch || ubiMatch || idMatch || obsMatch;
    }).toList();
  }

  // Helper para contar PLCs de un Tipo
  int _countPlcsForTipo(String tipoId) {
    return _typePlcController.plcs.where((p) => p.tipoId == tipoId).length;
  }

  // Helper para obtener el nombre del Tipo de un PLC
  TipoModel? _getTipoForPlc(String tipoId) {
    try {
      return _typePlcController.tipos.firstWhere((t) => t.id == tipoId);
    } catch (_) {
      return null;
    }
  }

  // ==========================================
  // MODAL: CREAR / EDITAR TIPO
  // ==========================================
  void _showTipoFormModal({TipoModel? editingTipo}) {
    final isEditing = editingTipo != null;
    final targetUser = _currentTargetUser;
    if (targetUser == null) return;

    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(text: editingTipo?.nombre ?? '');
    final obsController = TextEditingController(text: editingTipo?.observacion ?? '');
    String selectedTipoEnum = editingTipo?.tipo ?? 'barco';
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Barra decorativa superior
                      Container(
                        height: 4,
                        decoration: const BoxDecoration(color: AppColors.primary),
                      ),
                      // Cabecera del modal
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
                                isEditing ? Icons.edit_outlined : Icons.add_circle_outline,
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
                                    isEditing ? 'Editar Tipo de Operación' : 'Nuevo Tipo de Operación',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.onSurface,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Para: ${targetUser.fullName} (${targetUser.cedula})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                              onPressed: isSaving ? null : () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                      // Formulario
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Selector de Categoría (Barco, Industria, Camaronera)
                              const Text(
                                'Categoría del Tipo *',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildCategoryOption(
                                      title: 'Barco',
                                      icon: Icons.directions_boat_outlined,
                                      value: 'barco',
                                      selected: selectedTipoEnum == 'barco',
                                      onTap: () {
                                        setModalState(() {
                                          selectedTipoEnum = 'barco';
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildCategoryOption(
                                      title: 'Industria',
                                      icon: Icons.factory_outlined,
                                      value: 'industria',
                                      selected: selectedTipoEnum == 'industria',
                                      onTap: () {
                                        setModalState(() {
                                          selectedTipoEnum = 'industria';
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildCategoryOption(
                                      title: 'Camaronera',
                                      icon: Icons.water_outlined,
                                      value: 'camaronera',
                                      selected: selectedTipoEnum == 'camaronera',
                                      onTap: () {
                                        setModalState(() {
                                          selectedTipoEnum = 'camaronera';
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Nombre del Tipo
                              TextFormField(
                                controller: nombreController,
                                decoration: InputDecoration(
                                  labelText: 'Nombre identificador *',
                                  hintText: selectedTipoEnum == 'barco'
                                      ? 'ej: Barco Don Manuel II'
                                      : selectedTipoEnum == 'industria'
                                          ? 'ej: Planta Principal Durán'
                                          : 'ej: Piscina Camaronera Sector 3',
                                  prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'El nombre es obligatorio';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Observación
                              TextFormField(
                                controller: obsController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Observación (Opcional)',
                                  hintText: 'Detalles adicionales o notas sobre este tipo...',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 40),
                                    child: Icon(Icons.notes_outlined, size: 20),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Botones de acción
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: isSaving ? null : () => Navigator.pop(context),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(110, 42),
                                    ),
                                    child: const Text('Cancelar'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    onPressed: isSaving
                                        ? null
                                        : () async {
                                            if (!formKey.currentState!.validate()) return;
                                            setModalState(() => isSaving = true);

                                            final scaffoldMessenger = ScaffoldMessenger.of(context);
                                            final nav = Navigator.of(dialogContext);

                                            final payload = {
                                              'usuario_id': targetUser.id,
                                              'tipo': selectedTipoEnum,
                                              'nombre': nombreController.text.trim(),
                                              'observacion': obsController.text.trim().isEmpty
                                                  ? null
                                                  : obsController.text.trim(),
                                            };

                                            final res = isEditing
                                                ? await _typePlcController.updateType(editingTipo.id, payload)
                                                : await _typePlcController.createType(payload);

                                            nav.pop();

                                            scaffoldMessenger.showSnackBar(
                                              SnackBar(
                                                content: Text(res.mensaje),
                                                backgroundColor: res.success ? AppColors.success : AppColors.error,
                                              ),
                                            );
                                          },
                                    icon: isSaving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.onPrimary,
                                            ),
                                          )
                                        : const Icon(Icons.check, size: 18),
                                    label: Text(isEditing ? 'Actualizar' : 'Guardar Tipo'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: AppColors.onPrimary,
                                      minimumSize: const Size(140, 42),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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

  // ==========================================
  // MODAL: CREAR / EDITAR PLC
  // ==========================================
  void _showPlcFormModal({PLCModel? editingPlc}) {
    final isEditing = editingPlc != null;
    final targetUser = _currentTargetUser;
    if (targetUser == null) return;

    if (_typePlcController.tipos.isEmpty) {
      _showWarningNoTiposModal();
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(text: editingPlc?.nombre ?? '');
    final ubicacionController = TextEditingController(text: editingPlc?.ubicacion ?? '');
    final obsController = TextEditingController(text: editingPlc?.observacion ?? '');

    String? selectedTipoId = editingPlc?.tipoId;
    if (selectedTipoId == null || !_typePlcController.tipos.any((t) => t.id == selectedTipoId)) {
      selectedTipoId = _typePlcController.tipos.first.id;
    }

    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 4,
                        decoration: const BoxDecoration(color: AppColors.secondary),
                      ),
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
                                isEditing ? Icons.edit_outlined : Icons.memory_outlined,
                                color: AppColors.secondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isEditing ? 'Editar Controlador PLC' : 'Nuevo Controlador PLC',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.onSurface,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Para: ${targetUser.fullName} (${targetUser.cedula})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                              onPressed: isSaving ? null : () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Selector de Tipo Asociado
                              const Text(
                                'Tipo de Operación Asociado *',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: selectedTipoId,
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.category_outlined, size: 20),
                                  hintText: 'Seleccione un tipo...',
                                ),
                                items: _typePlcController.tipos.map((tipo) {
                                  return DropdownMenuItem<String>(
                                    value: tipo.id,
                                    child: Row(
                                      children: [
                                        Icon(tipo.icon, size: 18, color: AppColors.primary),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${tipo.nombre} (${tipo.displayTipo})',
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setModalState(() {
                                      selectedTipoId = val;
                                    });
                                  }
                                },
                                validator: (val) =>
                                    val == null ? 'Seleccione el tipo asociado' : null,
                              ),
                              const SizedBox(height: 16),

                              // Nombre del PLC
                              TextFormField(
                                controller: nombreController,
                                decoration: const InputDecoration(
                                  labelText: 'Nombre del PLC *',
                                  hintText: 'ej: PLC Sala de Máquinas, PLC Turbina A',
                                  prefixIcon: Icon(Icons.developer_board_outlined, size: 20),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'El nombre del PLC es obligatorio';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Ubicación
                              TextFormField(
                                controller: ubicacionController,
                                decoration: const InputDecoration(
                                  labelText: 'Ubicación física *',
                                  hintText: 'ej: Popa Tablero 3, Bodega 2, Tablero Principal',
                                  prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'La ubicación es obligatoria';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Observación
                              TextFormField(
                                controller: obsController,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Observación (Opcional)',
                                  hintText: 'Notas de mantenimiento, IP, protocolo u otras especificaciones...',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(bottom: 40),
                                    child: Icon(Icons.notes_outlined, size: 20),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Botones
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton(
                                    onPressed: isSaving ? null : () => Navigator.pop(context),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(110, 42),
                                    ),
                                    child: const Text('Cancelar'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    onPressed: isSaving
                                        ? null
                                        : () async {
                                            if (!formKey.currentState!.validate()) return;
                                            setModalState(() => isSaving = true);

                                            final scaffoldMessenger = ScaffoldMessenger.of(context);
                                            final nav = Navigator.of(dialogContext);

                                            final payload = {
                                              'tipo_id': selectedTipoId,
                                              'nombre': nombreController.text.trim(),
                                              'ubicacion': ubicacionController.text.trim(),
                                              'observacion': obsController.text.trim().isEmpty
                                                  ? null
                                                  : obsController.text.trim(),
                                            };

                                            final res = isEditing
                                                ? await _typePlcController.updatePlc(editingPlc.id, payload)
                                                : await _typePlcController.createPlc(payload);

                                            nav.pop();

                                            scaffoldMessenger.showSnackBar(
                                              SnackBar(
                                                content: Text(res.mensaje),
                                                backgroundColor: res.success ? AppColors.success : AppColors.error,
                                              ),
                                            );
                                          },
                                    icon: isSaving
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.onPrimary,
                                            ),
                                          )
                                        : const Icon(Icons.check, size: 18),
                                    label: Text(isEditing ? 'Actualizar' : 'Guardar PLC'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.secondary,
                                      foregroundColor: AppColors.onPrimary,
                                      minimumSize: const Size(140, 42),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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

  void _showWarningNoTiposModal() {
    Alert(
      context: context,
      type: AlertType.info,
      title: "Sin Tipos Registrados",
      desc: "El usuario seleccionado no tiene ningún Tipo registrado.\nDebe crear al menos un Tipo (Barco, Industria o Camaronera) antes de asignarle un PLC.",
      style: AlertStyle(
        animationType: AnimationType.fromTop,
        isCloseButton: false,
        isOverlayTapDismiss: true,
        descStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
          fontFamily: 'Inter',
        ),
        titleStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          fontFamily: 'Inter',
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
            "Cerrar",
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
        DialogButton(
          onPressed: () {
            Navigator.pop(context);
            _showTipoFormModal();
          },
          color: AppColors.primary,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Crear Tipo Ahora",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    ).show();
  }

  // ==========================================
  // CONFIRMACIÓN DE ELIMINACIÓN
  // ==========================================
  void _confirmDeleteTipo(TipoModel tipo) {
    final plcsCount = _countPlcsForTipo(tipo.id);
    final warningText = plcsCount > 0
        ? "⚠️ Atención: Este tipo tiene $plcsCount PLC(s) asociados.\n"
        : "";

    Alert(
      context: context,
      type: AlertType.warning,
      title: "Eliminar Tipo",
      desc: "$warningText¿Está seguro de eliminar '${tipo.nombre}' (${tipo.displayTipo})?\nEsta acción no se puede deshacer.",
      style: AlertStyle(
        animationType: AnimationType.fromTop,
        isCloseButton: false,
        isOverlayTapDismiss: true,
        descStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
          fontFamily: 'Inter',
        ),
        titleStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
          fontFamily: 'Inter',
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
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
        DialogButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await _typePlcController.deleteType(tipo.id);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(res.mensaje),
                backgroundColor: res.success ? AppColors.success : AppColors.error,
              ),
            );
          },
          color: AppColors.error,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Eliminar",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    ).show();
  }

  void _confirmDeletePlc(PLCModel plc) {
    Alert(
      context: context,
      type: AlertType.warning,
      title: "Eliminar PLC",
      desc: "¿Está seguro de eliminar el PLC '${plc.nombre}'?\nEsta acción no se puede deshacer.",
      style: AlertStyle(
        animationType: AnimationType.fromTop,
        isCloseButton: false,
        isOverlayTapDismiss: true,
        descStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.onSurfaceVariant,
          fontFamily: 'Inter',
        ),
        titleStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
          fontFamily: 'Inter',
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
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
        DialogButton(
          onPressed: () async {
            Navigator.pop(context);
            final res = await _typePlcController.deletePlc(plc.id);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(res.mensaje),
                backgroundColor: res.success ? AppColors.success : AppColors.error,
              ),
            );
          },
          color: AppColors.error,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Eliminar",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    ).show();
  }

  // ==========================================
  // WIDGET BUILDER
  // ==========================================
  @override
  Widget build(BuildContext context) {
    final user = _authController.currentUser;
    if (user == null) {
      return const Center(child: Text('Inicie sesión para gestionar tipos y PLCs.'));
    }

    final targetUser = _currentTargetUser ?? user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Título y botones principales
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GESTIÓN DE TIPOS Y PLCs',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Configuración de tipos de operación y controladores asignados a ${targetUser.fullName}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.onSurfaceVariant,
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
                    onPressed: () => _showPlcFormModal(),
                    icon: const Icon(Icons.memory_outlined, size: 18),
                    label: const Text('Crear PLC'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(130, 40),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showTipoFormModal(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Crear Tipo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size(130, 40),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Selector de usuario para Administrador (idéntico a RegistryManagementPage)
          if (user.rol == 'administrador') ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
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
                    'Gestionar unidades de:',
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
                                child: Text('${u.fullName} - ${u.cedula}'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedUserIdForAdmin = val;
                                });
                                _loadData();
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

          // Pestañas (Tipos / PLCs)
          ListenableBuilder(
            listenable: _typePlcController,
            builder: (context, _) {
              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  labelColor: AppColors.onPrimary,
                  unselectedLabelColor: AppColors.onSurfaceVariant,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.category_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text('Tipos (${_typePlcController.tipos.length})'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.memory_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text('PLCs (${_typePlcController.plcs.length})'),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          // Contenido reactivo según Tab seleccionada
          AnimatedBuilder(
            animation: Listenable.merge([_tabController, _typePlcController]),
            builder: (context, _) {
              if (_typePlcController.isLoading) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              return _tabController.index == 0
                  ? _buildTiposSection()
                  : _buildPlcsSection();
            },
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ==========================================
  // SECCIÓN: TIPOS
  // ==========================================
  Widget _buildTiposSection() {
    final tipos = _filteredTipos;
    final totalTipos = _typePlcController.tipos.length;
    final barcosCount = _typePlcController.tipos.where((t) => t.tipo == 'barco').length;
    final industriasCount = _typePlcController.tipos.where((t) => t.tipo == 'industria').length;
    final camaronerasCount = _typePlcController.tipos.where((t) => t.tipo == 'camaronera').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tarjetas Bento de Resumen
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 900;
            final isTablet = constraints.maxWidth > 600 && !isWide;

            final cards = [
              _buildStatCard(
                title: 'Total Tipos',
                value: totalTipos.toString(),
                icon: Icons.category_outlined,
                color: AppColors.primary,
              ),
              _buildStatCard(
                title: 'Barcos',
                value: barcosCount.toString(),
                icon: Icons.directions_boat_outlined,
                color: const Color(0xFF0284C7),
              ),
              _buildStatCard(
                title: 'Industrias',
                value: industriasCount.toString(),
                icon: Icons.factory_outlined,
                color: const Color(0xFFD97706),
              ),
              _buildStatCard(
                title: 'Camaroneras',
                value: camaronerasCount.toString(),
                icon: Icons.water_outlined,
                color: const Color(0xFF059669),
              ),
            ];

            if (isWide) {
              return Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[2]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[3]),
                ],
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cards[0],
                  const SizedBox(height: 12),
                  cards[1],
                  const SizedBox(height: 12),
                  cards[2],
                  const SizedBox(height: 12),
                  cards[3],
                ],
              );
            }
          },
        ),

        const SizedBox(height: 16),

        // Filtro y buscador Bento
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
                  controller: _tipoSearchController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 20),
                    hintText: 'Buscar por nombre, categoría u observación...',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _tipoCategoryFilter,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'todos', child: Text('Todas las categorías')),
                  DropdownMenuItem(value: 'barco', child: Text('Solo Barcos')),
                  DropdownMenuItem(value: 'industria', child: Text('Solo Industrias')),
                  DropdownMenuItem(value: 'camaronera', child: Text('Solo Camaroneras')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _tipoCategoryFilter = val);
                  }
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Tabla de Tipos
        if (tipos.isEmpty)
          _buildEmptyFilterState()
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: SizedBox(
              height: (_rowsPerPageTipos * 56.0 + 130).clamp(350.0, 760.0),
              child: PaginatedDataTable2(
                minWidth: 1100,
                columnSpacing: 16,
                horizontalMargin: 16,
                wrapInCard: false,
                showFirstLastButtons: true,
                rowsPerPage: _rowsPerPageTipos,
                availableRowsPerPage: const [5, 10, 20, 50],
                onRowsPerPageChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _rowsPerPageTipos = val;
                    });
                  }
                },
                headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                columns: const [
                  DataColumn2(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold)), fixedWidth: 90),
                  DataColumn2(label: Text('Categoría', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                  DataColumn2(label: Text('Nombre', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.L),
                  DataColumn2(label: Text('PLCs Asociados', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                  DataColumn2(label: Text('Observación', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.L),
                  DataColumn2(label: Text('Fecha Creación', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                ],
                source: _TiposDataTableSource(
                  tipos: tipos,
                  countPlcsForTipo: _countPlcsForTipo,
                  buildCategoryBadge: _buildCategoryBadge,
                  onEditTipo: (t) => _showTipoFormModal(editingTipo: t),
                  onDeleteTipo: _confirmDeleteTipo,
                  onSelectTipoFilter: (tipoId) {
                    setState(() {
                      _plcSelectedTipoIdFilter = tipoId;
                      _tabController.animateTo(1);
                    });
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // SECCIÓN: PLCS
  // ==========================================
  Widget _buildPlcsSection() {
    final plcs = _filteredPlcs;
    final totalPlcs = _typePlcController.plcs.length;
    final distinctUbicaciones = _typePlcController.plcs.map((p) => p.ubicacion).toSet().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filtro y buscador Bento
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
                  controller: _plcSearchController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 20),
                    hintText: 'Buscar por nombre de PLC, ubicación u observación...',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String?>(
                value: _plcSelectedTipoIdFilter,
                underline: const SizedBox(),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todos los Tipos'),
                  ),
                  ..._typePlcController.tipos.map((t) {
                    return DropdownMenuItem<String?>(
                      value: t.id,
                      child: Text('${t.nombre} (${t.displayTipo})'),
                    );
                  }),
                ],
                onChanged: (val) {
                  setState(() => _plcSelectedTipoIdFilter = val);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Tabla de PLCs
        if (plcs.isEmpty)
          _buildEmptyFilterState()
        else
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              border: Border.all(color: AppColors.outlineVariant),
            ),
            child: SizedBox(
              height: (_rowsPerPagePlcs * 56.0 + 130).clamp(350.0, 760.0),
              child: PaginatedDataTable2(
                minWidth: 1100,
                columnSpacing: 16,
                horizontalMargin: 16,
                wrapInCard: false,
                showFirstLastButtons: true,
                rowsPerPage: _rowsPerPagePlcs,
                availableRowsPerPage: const [5, 10, 20, 50],
                onRowsPerPageChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _rowsPerPagePlcs = val;
                    });
                  }
                },
                headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                columns: const [
                  DataColumn2(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold)), fixedWidth: 90),
                  DataColumn2(label: Text('ID PLC', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.S),
                  DataColumn2(label: Text('Nombre PLC', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.L),
                  DataColumn2(label: Text('Tipo Asociado', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                  DataColumn2(label: Text('Ubicación', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                  DataColumn2(label: Text('Observación', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.L),
                  DataColumn2(label: Text('Fecha Creación', style: TextStyle(fontWeight: FontWeight.bold)), size: ColumnSize.M),
                ],
                source: _PlcsDataTableSource(
                  plcs: plcs,
                  getTipoForPlc: _getTipoForPlc,
                  buildCategoryBadge: _buildCategoryBadge,
                  onEditPlc: (p) => _showPlcFormModal(editingPlc: p),
                  onDeletePlc: _confirmDeletePlc,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // HELPERS UI Y COMPONENTES
  // ==========================================
  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryOption({
    required String title,
    required IconData icon,
    required String value,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondaryContainer : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? AppColors.primary : AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBadge(String tipo, String label, IconData icon) {
    Color badgeColor;
    switch (tipo.toLowerCase()) {
      case 'barco':
        badgeColor = const Color(0xFF0284C7);
        break;
      case 'industria':
        badgeColor = const Color(0xFFD97706);
        break;
      case 'camaronera':
        badgeColor = const Color(0xFF059669);
        break;
      default:
        badgeColor = AppColors.primary;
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

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.outline),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add, size: 16),
            label: Text(buttonLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      child: const Text(
        'Ningún registro coincide con los filtros especificados.',
        style: TextStyle(color: AppColors.onSurfaceVariant),
      ),
    );
  }
}

class _TiposDataTableSource extends DataTableSource {
  final List<TipoModel> tipos;
  final int Function(String) countPlcsForTipo;
  final Widget Function(String, String, IconData) buildCategoryBadge;
  final void Function(TipoModel) onEditTipo;
  final void Function(TipoModel) onDeleteTipo;
  final void Function(String) onSelectTipoFilter;

  _TiposDataTableSource({
    required this.tipos,
    required this.countPlcsForTipo,
    required this.buildCategoryBadge,
    required this.onEditTipo,
    required this.onDeleteTipo,
    required this.onSelectTipoFilter,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= tipos.length) return null;
    final t = tipos[index];
    final plcsCount = countPlcsForTipo(t.id);

    return DataRow2.byIndex(
      index: index,
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Editar Tipo',
                onPressed: () => onEditTipo(t),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                tooltip: 'Eliminar Tipo',
                onPressed: () => onDeleteTipo(t),
              ),
            ],
          ),
        ),
        DataCell(buildCategoryBadge(t.tipo, t.displayTipo, t.icon)),
        DataCell(
          Text(
            t.nombre,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        DataCell(
          InkWell(
            onTap: () => onSelectTipoFilter(t.id),
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: plcsCount > 0
                    ? AppColors.secondaryContainer
                    : AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.memory,
                    size: 14,
                    color: plcsCount > 0 ? AppColors.primary : AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$plcsCount PLC${plcsCount == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: plcsCount > 0 ? AppColors.primary : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            t.observacion?.isNotEmpty == true ? t.observacion! : '-',
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ),
        DataCell(Text(t.formattedDate))
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => tipos.length;

  @override
  int get selectedRowCount => 0;
}

class _PlcsDataTableSource extends DataTableSource {
  final List<PLCModel> plcs;
  final TipoModel? Function(String) getTipoForPlc;
  final Widget Function(String, String, IconData) buildCategoryBadge;
  final void Function(PLCModel) onEditPlc;
  final void Function(PLCModel) onDeletePlc;

  _PlcsDataTableSource({
    required this.plcs,
    required this.getTipoForPlc,
    required this.buildCategoryBadge,
    required this.onEditPlc,
    required this.onDeletePlc,
  });

  @override
  DataRow? getRow(int index) {
    if (index >= plcs.length) return null;
    final p = plcs[index];
    final linkedTipo = getTipoForPlc(p.tipoId);

    return DataRow2.byIndex(
      index: index,
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Editar PLC',
                onPressed: () => onEditPlc(p),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                tooltip: 'Eliminar PLC',
                onPressed: () => onDeletePlc(p),
              ),
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Builder(
                builder: (cellContext) => IconButton(
                  icon: const Icon(Icons.copy_outlined, size: 14),
                  tooltip: 'Copiar ID',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  splashRadius: 16,
                  color: AppColors.onSurfaceVariant,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: p.id));
                    ScaffoldMessenger.maybeOf(cellContext)?.showSnackBar(
                      SnackBar(
                        content: Text('ID copiado: ${p.id}'),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              Text(
                p.id.length > 8 ? '${p.id.substring(0, 8)}...' :p.id,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            p.nombre,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        DataCell(
          linkedTipo != null
              ? buildCategoryBadge(linkedTipo.tipo, linkedTipo.nombre, linkedTipo.icon)
              : const Text('Sin tipo', style: TextStyle(color: AppColors.onSurfaceVariant)),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(p.ubicacion.length > 15 ? '${p.ubicacion.substring(0, 15)}...' : p.ubicacion),
            ],
          ),
        ),
        DataCell(
          Text(
            p.observacion?.isNotEmpty == true ? p.observacion! : '-',
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ),
        DataCell(Text(p.formattedDate)),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => plcs.length;

  @override
  int get selectedRowCount => 0;
}
