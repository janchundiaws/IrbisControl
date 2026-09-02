import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';

class UserRegistrationScreen extends StatefulWidget {
  final bool isDialog;
  const UserRegistrationScreen({super.key, this.isDialog = false});

  @override
  State<UserRegistrationScreen> createState() => _UserRegistrationScreenState();
}

class _UserRegistrationScreenState extends State<UserRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombresController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _cedulaController = TextEditingController();
  final _correoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _passwordController = TextEditingController();
  
  String? _selectedTipo;
  String? _selectedRol;
  String? _infoMessage;
  bool _isSuccess = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nombresController.dispose();
    _apellidosController.dispose();
    _cedulaController.dispose();
    _correoController.dispose();
    _direccionController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() {
      _infoMessage = null;
      _isSuccess = false;
    });

    if (!_formKey.currentState!.validate()) return;
    if (_selectedTipo == null) {
      setState(() {
        _infoMessage = 'Por favor seleccione un Tipo de Registro';
      });
      return;
    }
    if (_selectedRol == null) {
      setState(() {
        _infoMessage = 'Por favor seleccione un Rol de Acceso';
      });
      return;
    }

    final authController = AuthController();
    final response = await authController.register(
      _nombresController.text.trim(),
      _apellidosController.text.trim(),
      _cedulaController.text.trim(),
      _selectedTipo!,
      _passwordController.text,
      correo: _correoController.text.trim().isEmpty ? null : _correoController.text.trim(),
      direccion: _direccionController.text.trim().isEmpty ? null : _direccionController.text.trim(),
      rol: _selectedRol,
    );

    setState(() {
      _isSuccess = response.success;
      _infoMessage = response.mensaje;
    });

    if (response.success) {
      // Limpiar formulario tras registro exitoso
      _nombresController.clear();
      _apellidosController.clear();
      _cedulaController.clear();
      _correoController.clear();
      _direccionController.clear();
      _passwordController.clear();
      _selectedTipo = null;
      _selectedRol = null;
      
      // Regresar después de un breve delay
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) {
          Navigator.pop(context, true);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 640;

    final content = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Línea superior decorativa
          Container(
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppConstants.radiusLg),
              ),
            ),
          ),
          // Encabezado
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
                  child: const Icon(Icons.person_add_outlined, color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nuevo Usuario',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurface,
                          fontFamily: 'Inter',
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Creación de nuevos usuarios y asignación de rol/tipo',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isDialog)
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(context),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          // Campos scrollables
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_infoMessage != null) ...[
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
                              _infoMessage!,
                              style: TextStyle(
                                color: _isSuccess ? AppColors.primary : AppColors.onErrorContainer,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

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
                            controller: _nombresController,
                            validator: (value) => (value == null || value.trim().isEmpty) ? 'El nombre es requerido' : null,
                            decoration: const InputDecoration(
                              labelText: 'Nombres *',
                              hintText: 'Juan Carlos',
                              prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextFormField(
                            controller: _apellidosController,
                            validator: (value) => (value == null || value.trim().isEmpty) ? 'El apellido es requerido' : null,
                            decoration: const InputDecoration(
                              labelText: 'Apellidos *',
                              hintText: 'Pérez Gómez',
                              prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    TextFormField(
                      controller: _nombresController,
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'El nombre es requerido' : null,
                      decoration: const InputDecoration(
                        labelText: 'Nombres *',
                        hintText: 'Juan Carlos',
                        prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _apellidosController,
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'El apellido es requerido' : null,
                      decoration: const InputDecoration(
                        labelText: 'Apellidos *',
                        hintText: 'Pérez Gómez',
                        prefixIcon: Icon(Icons.person_outline, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (isWide)
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cedulaController,
                            validator: (value) => (value == null || value.trim().isEmpty) ? 'La cédula es requerida' : null,
                            decoration: const InputDecoration(
                              labelText: 'Cédula / Identificación *',
                              hintText: '000000000',
                              prefixIcon: Icon(Icons.badge_outlined, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextFormField(
                            controller: _correoController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Correo Electrónico (Opcional)',
                              hintText: 'ejemplo@correo.com',
                              prefixIcon: Icon(Icons.email_outlined, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    TextFormField(
                      controller: _cedulaController,
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'La cédula es requerida' : null,
                      decoration: const InputDecoration(
                        labelText: 'Cédula / Identificación *',
                        hintText: '000000000',
                        prefixIcon: Icon(Icons.badge_outlined, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _correoController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo Electrónico (Opcional)',
                        hintText: 'ejemplo@correo.com',
                        prefixIcon: Icon(Icons.email_outlined, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _direccionController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección Domiciliaria (Opcional)',
                      hintText: 'Av. Principal, Edificio...',
                      prefixIcon: Icon(Icons.location_on_outlined, size: 20, color: AppColors.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Sección 2: Seguridad y Roles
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
                            value: _selectedRol,
                            items: const [
                              DropdownMenuItem(value: 'basico', child: Text('Básico')),
                              DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                            ],
                            onChanged: (val) => setState(() => _selectedRol = val),
                            decoration: const InputDecoration(
                              labelText: 'Rol de Usuario *',
                              prefixIcon: Icon(Icons.admin_panel_settings_outlined, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedTipo,
                            items: const [
                              DropdownMenuItem(value: 'auto', child: Text('Vehículos (Auto)')),
                              DropdownMenuItem(value: 'barco', child: Text('Marítimo (Barco)')),
                              DropdownMenuItem(value: 'empresa', child: Text('Corporativo (Empresa)')),
                            ],
                            onChanged: (val) => setState(() => _selectedTipo = val),
                            decoration: const InputDecoration(
                              labelText: 'Tipo de Registro *',
                              prefixIcon: Icon(Icons.category_outlined, size: 20, color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    DropdownButtonFormField<String>(
                      value: _selectedRol,
                      items: const [
                        DropdownMenuItem(value: 'basico', child: Text('Básico')),
                        DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                      ],
                      onChanged: (val) => setState(() => _selectedRol = val),
                      decoration: const InputDecoration(
                        labelText: 'Rol de Usuario *',
                        prefixIcon: Icon(Icons.admin_panel_settings_outlined, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedTipo,
                      items: const [
                        DropdownMenuItem(value: 'auto', child: Text('Vehículos (Auto)')),
                        DropdownMenuItem(value: 'barco', child: Text('Marítimo (Barco)')),
                        DropdownMenuItem(value: 'empresa', child: Text('Corporativo (Empresa)')),
                      ],
                      onChanged: (val) => setState(() => _selectedTipo = val),
                      decoration: const InputDecoration(
                        labelText: 'Tipo de Registro *',
                        prefixIcon: Icon(Icons.category_outlined, size: 20, color: AppColors.onSurfaceVariant),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    validator: (value) {
                      if (value == null || value.isEmpty) return 'La contraseña es requerida';
                      if (value.length < 6) return 'Debe tener al menos 6 caracteres';
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Contraseña *',
                      hintText: '••••••••',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20, color: AppColors.onSurfaceVariant),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          size: 18,
                          color: AppColors.onSurfaceVariant,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.outlineVariant),
          // Botones de acción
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
                  listenable: AuthController(),
                  builder: (context, _) {
                    final loading = AuthController().isLoading;
                    return ElevatedButton.icon(
                      onPressed: loading ? null : _handleRegister,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        minimumSize: const Size(160, 40),
                      ),
                      icon: loading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.person_add_alt_1, size: 18),
                      label: Text(loading ? 'Guardando...' : 'Crear Usuario'),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.isDialog) {
      return Dialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: content,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurfaceVariant),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.admin_panel_settings, color: AppColors.primary, size: 24),
            SizedBox(width: 8),
            Text('Irbis'),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: AppColors.outlineVariant,
            height: 1.0,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.marginMobile,
              vertical: AppConstants.spacingLg,
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 680),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                border: Border.all(color: AppColors.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}
