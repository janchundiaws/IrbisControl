import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/models/user_model.dart';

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
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.edit_outlined, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Editar Usuario'),
                ],
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nombresController,
                        decoration: const InputDecoration(labelText: 'Nombres'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: apellidosController,
                        decoration: const InputDecoration(labelText: 'Apellidos'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: cedulaController,
                        decoration: const InputDecoration(labelText: 'Cédula'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: correoController,
                        decoration: const InputDecoration(labelText: 'Correo (Opcional)'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: direccionController,
                        decoration: const InputDecoration(labelText: 'Dirección (Opcional)'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña (Dejar vacío para no cambiar)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedTipo,
                        decoration: const InputDecoration(labelText: 'Tipo de Registro'),
                        items: const [
                          DropdownMenuItem(value: 'auto', child: Text('Vehículos (Auto)')),
                          DropdownMenuItem(value: 'barco', child: Text('Marítimo (Barco)')),
                          DropdownMenuItem(value: 'empresa', child: Text('Corporativo (Empresa)')),
                        ],
                        onChanged: (val) => setDialogState(() => selectedTipo = val),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedRol,
                        decoration: const InputDecoration(labelText: 'Rol de Sistema'),
                        items: const [
                          DropdownMenuItem(value: 'basico', child: Text('Básico')),
                          DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                        ],
                        onChanged: (val) => setDialogState(() => selectedRol = val),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('Usuario Activo'),
                        value: isActive,
                        onChanged: (val) => setDialogState(() => isActive = val),
                        contentPadding: EdgeInsets.zero,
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
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    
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
                          backgroundColor: response.success ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        ),
                      );
                      if (response.success) {
                        Navigator.pop(context);
                        _loadUsers();
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                  ),
                  child: const Text('Guardar'),
                ),
              ],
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
                  widget.onAddUserPressed();
                  // Recargar usuarios cuando regrese
                  await Future.delayed(const Duration(seconds: 1));
                  _loadUsers();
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
                          DataColumn(label: Text('Usuario', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Cédula', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Contraseña Cifrada', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Correo', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Dirección', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Tipo', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Rol', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: _authController.users.map((user) {
                          return DataRow(cells: [
                            DataCell(
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: AppColors.surfaceContainerHigh,
                                    radius: 14,
                                    child: Icon(Icons.person, size: 16, color: AppColors.primary),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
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
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => _showEditUserDialog(user),
                              ),
                            ),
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
