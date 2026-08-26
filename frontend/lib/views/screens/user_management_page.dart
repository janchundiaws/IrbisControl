import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';

class UserManagementPage extends StatelessWidget {
  final VoidCallback onAddUserPressed;

  const UserManagementPage({
    super.key,
    required this.onAddUserPressed,
  });

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final currentUser = authController.currentUser;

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
                onPressed: onAddUserPressed,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text('Add User'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(120, 40),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Tabla de Usuarios
          Container(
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
                    headingRowColor: MaterialStateProperty.all(AppColors.surfaceContainerLow),
                    columns: const [
                      DataColumn(label: Text('Usuario', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Tipo / Rol', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Cédula', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Estado', style: TextStyle(fontWeight: FontWeight.bold))),
                      DataColumn(label: Text('Acciones', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                    rows: [
                      // Fila con el usuario actual logueado
                      if (currentUser != null)
                        DataRow(cells: [
                          DataCell(
                            Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: AppColors.surfaceContainerHigh,
                                  radius: 14,
                                  child: Icon(Icons.person, size: 16, color: AppColors.primary),
                                ),
                                const SizedBox(width: 8),
                                Text(currentUser.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          DataCell(Text(currentUser.tipo.toUpperCase())),
                          DataCell(Text(currentUser.cedula)),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: currentUser.activo ? const Color(0xFFDCFCE7) : AppColors.errorContainer,
                              borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                            ),
                            child: Text(
                              currentUser.activo ? 'Activo' : 'Inactivo',
                              style: TextStyle(
                                color: currentUser.activo ? const Color(0xFF166534) : AppColors.onErrorContainer,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () {},
                            ),
                          ),
                        ]),
                      
                      // Usuario mock 2
                      DataRow(cells: [
                        const DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.surfaceContainerHigh,
                                radius: 14,
                                child: Icon(Icons.person, size: 16, color: AppColors.primary),
                              ),
                              SizedBox(width: 8),
                              Text('Alexander Torres', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const DataCell(Text('AUTO')),
                        const DataCell(Text('002-129481-2')),
                        DataCell(Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          ),
                          child: const Text(
                            'Activo',
                            style: TextStyle(
                              color: Color(0xFF166534),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )),
                        DataCell(
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () {},
                          ),
                        ),
                      ]),

                      // Usuario mock 3
                      DataRow(cells: [
                        const DataCell(
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.surfaceContainerHigh,
                                radius: 14,
                                child: Icon(Icons.person, size: 16, color: AppColors.primary),
                              ),
                              SizedBox(width: 8),
                              Text('Maria Gomez', style: TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        const DataCell(Text('BARCO')),
                        const DataCell(Text('081-192837-1')),
                        DataCell(Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          ),
                          child: const Text(
                            'Activo',
                            style: TextStyle(
                              color: Color(0xFF166534),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )),
                        DataCell(
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: () {},
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
