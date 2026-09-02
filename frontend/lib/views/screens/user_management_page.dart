import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/models/user_model.dart';
import 'package:frontend/views/screens/user_registration_screen.dart';

class UserManagementPage extends StatefulWidget {
  final VoidCallback onAddUserPressed;

  const UserManagementPage({
    super.key,
    required this.onAddUserPressed,
  });

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final _authController = AuthController();

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    await _authController.getAllUsers();
    if (mounted) {
      setState(() {});
    }
  }

  void _showEditUserDialog(UserModel user) {
    final formKey = GlobalKey<FormState>();
    final nombresController = TextEditingController(text: user.nombre);
    final apellidosController = TextEditingController(text: user.apellido);
    final cedulaController = TextEditingController(text: user.cedula);
    final correoController = TextEditingController(text: user.correo ?? '');
    final direccionController = TextEditingController(text: user.direccion ?? '');
    final passwordController = TextEditingController();
    String? selectedTipo = user.tipo;
    String? selectedRol = user.rol;
    bool isActive = user.activo;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool obscurePassword = true;
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final isWide = MediaQuery.of(context).size.width > 640;

            return Dialog(
              backgroundColor: AppColors.surfaceContainerLowest,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Línea decorativa superior
                    Container(
                      height: 4,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppConstants.radiusLg),
                        ),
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
                            child: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Editar Usuario',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onSurface,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                                Text(
                                  '${user.nombre} ${user.apellido} • ID: ${user.cedula}',
                                  style: const TextStyle(
                                    fontSize: 12,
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
                    // Contenido del formulario
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Sección 1: Datos Personales
                              const Row(
                                children: [
                                  Icon(Icons.badge_outlined, size: 18, color: AppColors.primary),
                                  SizedBox(width: 8),
                                  Text(
                                    'Datos Personales',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (isWide)
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: nombresController,
                                        decoration: const InputDecoration(
                                          labelText: 'Nombres *',
                                          prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: TextFormField(
                                        controller: apellidosController,
                                        decoration: const InputDecoration(
                                          labelText: 'Apellidos *',
                                          prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                TextFormField(
                                  controller: nombresController,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombres *',
                                    prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                  validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: apellidosController,
                                  decoration: const InputDecoration(
                                    labelText: 'Apellidos *',
                                    prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                  validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                ),
                              ],
                              const SizedBox(height: 12),
                              if (isWide)
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: cedulaController,
                                        decoration: const InputDecoration(
                                          labelText: 'Cédula / Identificación *',
                                          prefixIcon: Icon(Icons.badge_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: TextFormField(
                                        controller: correoController,
                                        decoration: const InputDecoration(
                                          labelText: 'Correo Electrónico (Opcional)',
                                          prefixIcon: Icon(Icons.email_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                TextFormField(
                                  controller: cedulaController,
                                  decoration: const InputDecoration(
                                    labelText: 'Cédula / Identificación *',
                                    prefixIcon: Icon(Icons.badge_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                  validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: correoController,
                                  decoration: const InputDecoration(
                                    labelText: 'Correo Electrónico (Opcional)',
                                    prefixIcon: Icon(Icons.email_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: direccionController,
                                decoration: const InputDecoration(
                                  labelText: 'Dirección Domiciliaria (Opcional)',
                                  prefixIcon: Icon(Icons.location_on_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                ),
                              ),
                              const SizedBox(height: 22),

                              // Sección 2: Seguridad y Permisos
                              const Row(
                                children: [
                                  Icon(Icons.shield_outlined, size: 18, color: AppColors.primary),
                                  SizedBox(width: 8),
                                  Text(
                                    'Seguridad y Permisos',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (isWide)
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        value: selectedRol,
                                        decoration: const InputDecoration(
                                          labelText: 'Rol de Sistema',
                                          prefixIcon: Icon(Icons.admin_panel_settings_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                        items: const [
                                          DropdownMenuItem(value: 'basico', child: Text('Básico')),
                                          DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                                        ],
                                        onChanged: (val) => setDialogState(() => selectedRol = val),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: DropdownButtonFormField<String>(
                                        value: selectedTipo,
                                        decoration: const InputDecoration(
                                          labelText: 'Tipo de Registro',
                                          prefixIcon: Icon(Icons.category_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                        ),
                                        items: const [
                                          DropdownMenuItem(value: 'auto', child: Text('Vehículos (Auto)')),
                                          DropdownMenuItem(value: 'barco', child: Text('Marítimo (Barco)')),
                                          DropdownMenuItem(value: 'empresa', child: Text('Corporativo (Empresa)')),
                                        ],
                                        onChanged: (val) => setDialogState(() => selectedTipo = val),
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                DropdownButtonFormField<String>(
                                  value: selectedRol,
                                  decoration: const InputDecoration(
                                    labelText: 'Rol de Sistema',
                                    prefixIcon: Icon(Icons.admin_panel_settings_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'basico', child: Text('Básico')),
                                    DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                                  ],
                                  onChanged: (val) => setDialogState(() => selectedRol = val),
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  value: selectedTipo,
                                  decoration: const InputDecoration(
                                    labelText: 'Tipo de Registro',
                                    prefixIcon: Icon(Icons.category_outlined, size: 20, color: AppColors.onSurfaceVariant),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'auto', child: Text('Vehículos (Auto)')),
                                    DropdownMenuItem(value: 'barco', child: Text('Marítimo (Barco)')),
                                    DropdownMenuItem(value: 'empresa', child: Text('Corporativo (Empresa)')),
                                  ],
                                  onChanged: (val) => setDialogState(() => selectedTipo = val),
                                ),
                              ],
                              const SizedBox(height: 12),
                              if (isWide)
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: passwordController,
                                        obscureText: obscurePassword,
                                        decoration: InputDecoration(
                                          labelText: 'Nueva Contraseña',
                                          hintText: 'Dejar vacío para no cambiar',
                                          prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.onSurfaceVariant),
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                              size: 18,
                                              color: AppColors.onSurfaceVariant,
                                            ),
                                            onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                          border: Border.all(color: AppColors.outlineVariant),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const Text(
                                                    'Estado del Usuario',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppColors.onSurface,
                                                    ),
                                                  ),
                                                  Text(
                                                    isActive ? 'Activo y habilitado' : 'Inactivo / bloqueado',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: isActive ? AppColors.success : AppColors.onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Switch(
                                              value: isActive,
                                              activeColor: AppColors.primary,
                                              onChanged: (val) => setDialogState(() => isActive = val),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                TextFormField(
                                  controller: passwordController,
                                  obscureText: obscurePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Nueva Contraseña',
                                    hintText: 'Dejar vacío para no cambiar',
                                    prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.onSurfaceVariant),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                        size: 18,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                      onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                    border: Border.all(color: AppColors.outlineVariant),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Estado del Usuario',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.onSurface,
                                              ),
                                            ),
                                            Text(
                                              isActive ? 'Activo y habilitado' : 'Inactivo / bloqueado',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isActive ? AppColors.success : AppColors.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: isActive,
                                        activeColor: AppColors.primary,
                                        onChanged: (val) => setDialogState(() => isActive = val),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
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
                            onPressed: isSaving ? null : () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(110, 40),
                            ),
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    if (!formKey.currentState!.validate()) return;
                                    setDialogState(() => isSaving = true);

                                    final data = {
                                      'nombre': nombresController.text.trim(),
                                      'apellido': apellidosController.text.trim(),
                                      'cedula': cedulaController.text.trim(),
                                      'tipo': selectedTipo,
                                      'rol': selectedRol,
                                      'activo': isActive,
                                      'correo': correoController.text.trim().isEmpty ? null : correoController.text.trim(),
                                      'direccion': direccionController.text.trim().isEmpty ? null : direccionController.text.trim(),
                                      if (passwordController.text.isNotEmpty) 'password': passwordController.text,
                                    };

                                    final response = await _authController.updateUser(user.id, data);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(response.mensaje),
                                          backgroundColor: response.success ? AppColors.success : AppColors.error,
                                        ),
                                      );
                                      if (response.success) {
                                        Navigator.pop(context);
                                        _loadUsers();
                                      } else {
                                        setDialogState(() => isSaving = false);
                                      }
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              minimumSize: const Size(160, 40),
                            ),
                            icon: isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.check, size: 18),
                            label: Text(isSaving ? 'Guardando...' : 'Guardar Cambios'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.marginMobile),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gestión de Usuarios',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Visualice y administre los usuarios registrados en el sistema.',
                      style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const UserRegistrationScreen(isDialog: true),
                  );
                  if (result == true || mounted) {
                    _loadUsers();
                  }
                },
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('Agregar Usuario'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, 40),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tabla de Usuarios
          ListenableBuilder(
            listenable: _authController,
            builder: (context, _) {
              if (_authController.isLoading && _authController.users.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (_authController.users.isEmpty) {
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
                      Icon(Icons.people_outline, size: 48, color: AppColors.outline),
                      SizedBox(height: 12),
                      Text('No hay usuarios registrados.', style: TextStyle(color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                );
              }

              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(AppColors.surfaceContainerLow),
                        columns: const [
                          DataColumn(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold))),                          
                          DataColumn(label: Text('Usuario', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Cédula', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Contraseña Cifrada', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Correo', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Dirección', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Tipo', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Rol', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: _authController.users.map((user) {
                          return DataRow(cells: [
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => _showEditUserDialog(user),
                              ),
                            ),
                            DataCell(
                              Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            DataCell(Text(user.cedula)),
                            DataCell(_PasswordCell(password: user.passwordHash)),
                            DataCell(Text(user.correo ?? 'N/A')),
                            DataCell(Text(user.direccion ?? 'N/A')),
                            DataCell(Text(user.tipo.toUpperCase())),
                            DataCell(Text(user.rol.toUpperCase())),
                            DataCell(Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: user.activo ? const Color(0xFFDCFCE7) : AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                              ),
                              child: Text(
                                user.activo ? 'Activo' : 'Inactivo',
                                style: TextStyle(
                                  color: user.activo ? const Color(0xFF166534) : AppColors.onErrorContainer,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )),
                          ]);
                        }).toList(),
                      ),
                    ),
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
}

class _PasswordCell extends StatefulWidget {
  final String? password;
  const _PasswordCell({required this.password});

  @override
  State<_PasswordCell> createState() => _PasswordCellState();
}

class _PasswordCellState extends State<_PasswordCell> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final pwd = widget.password ?? 'N/A';
    if (pwd.isEmpty || pwd == 'N/A') return const Text('N/A');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 140,
          child: Text(
            _obscured ? '••••••••••••••••' : pwd,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: Icon(
            _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 16,
            color: AppColors.onSurfaceVariant,
          ),
          onPressed: () {
            setState(() {
              _obscured = !_obscured;
            });
          },
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}
