import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';

class UserRegistrationScreen extends StatefulWidget {
  const UserRegistrationScreen({super.key});

  @override
  State<UserRegistrationScreen> createState() => _UserRegistrationScreenState();
}

class _LoginFieldLabel extends StatelessWidget {
  final String label;
  const _LoginFieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -2,
      left: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        color: AppColors.surfaceContainerLowest,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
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
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pop(context);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.marginMobile,
            vertical: AppConstants.spacingLg,
          ),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600),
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Cabecera de la Tarjeta
                    Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person_add_outlined,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Nuevo Usuario',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Creación de nuevos usuarios y asignación de rol/tipo',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.surfaceContainerHigh),

                    // Campos del Formulario
                    Padding(
                      padding: const EdgeInsets.all(AppConstants.spacingLg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_infoMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _isSuccess
                                    ? const Color(0xFFD1FAE5) // light success green
                                    : AppColors.errorContainer,
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _isSuccess ? Icons.check_circle_outline : Icons.error_outline,
                                    color: _isSuccess ? const Color(0xFF065F46) : AppColors.onErrorContainer,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _infoMessage!,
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
                            const SizedBox(height: 20),
                          ],

                          // Inputs Grid
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _nombresController,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) return 'El nombre es requerido';
                                  return null;
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Juan Carlos',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Nombres'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _apellidosController,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) return 'El apellido es requerido';
                                  return null;
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Pérez Gómez',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Apellidos'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _cedulaController,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) return 'La cédula es requerida';
                                  return null;
                                },
                                decoration: const InputDecoration(
                                  hintText: '001-0000000-0',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Cédula'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _correoController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  hintText: 'ejemplo@correo.com',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Correo'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _direccionController,
                                decoration: const InputDecoration(
                                  hintText: 'Av. Juan Tanca Marengo, KM 4.5',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Dirección'),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              TextFormField(
                                controller: _passwordController,
                                obscureText: true,
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'La contraseña es requerida';
                                  if (value.length < 6) return 'Debe tener al menos 6 caracteres';
                                  return null;
                                },
                                decoration: const InputDecoration(
                                  hintText: '••••••••',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Contraseña'),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Dropdown de selección de Tipo de Registro
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              DropdownButtonFormField<String>(
                                value: _selectedTipo,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'auto',
                                    child: Text('Vehículos (Auto)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'barco',
                                    child: Text('Marítimo (Barco)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'empresa',
                                    child: Text('Corporativo (Empresa)'),
                                  ),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedTipo = val;
                                  });
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Seleccione un tipo de registro...',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Tipo de Registro'),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Dropdown de selección de Rol de Acceso
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              DropdownButtonFormField<String>(
                                value: _selectedRol,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'basico',
                                    child: Text('Básico'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'administrador',
                                    child: Text('Administrador'),
                                  ),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedRol = val;
                                  });
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Seleccione el rol de acceso...',
                                ),
                              ),
                              const _LoginFieldLabel(label: 'Rol de Usuario'),
                            ],
                          ),
                          const SizedBox(height: 28),

                          // Acciones del Formulario
                          Container(
                            padding: const EdgeInsets.only(top: 16),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: AppColors.surfaceContainerHigh),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: () => Navigator.pop(context),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(100, 44),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                                    ),
                                  ),
                                  child: const Text('Cancel'),
                                ),
                                const SizedBox(width: 12),
                                ListenableBuilder(
                                  listenable: AuthController(),
                                  builder: (context, _) {
                                    final loading = AuthController().isLoading;
                                    return ElevatedButton(
                                      onPressed: loading ? null : _handleRegister,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: AppColors.onPrimary,
                                        minimumSize: const Size(150, 44),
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
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.save, size: 16),
                                                SizedBox(width: 8),
                                                Text('Guardar Usuario'),
                                              ],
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
