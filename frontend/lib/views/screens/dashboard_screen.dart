import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/screens/dashboard_overview_page.dart';
import 'package:frontend/views/screens/user_management_page.dart';
import 'package:frontend/views/screens/registry_management_page.dart';
import 'package:frontend/views/screens/settings_page.dart';

class _DashboardMenuItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget widget;
  final List<String> allowedRoles;

  const _DashboardMenuItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.widget,
    required this.allowedRoles,
  });
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  void _navigateToAddUser() {
    Navigator.pushNamed(context, '/register').then((_) {
      // Recargar estados al volver del formulario de registro
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final authController = AuthController();
    final currentUser = authController.currentUser;
    final userRole = currentUser?.rol ?? 'basico';

    // Centralización del menú de la aplicación
    final List<_DashboardMenuItem> menuItems = [
      _DashboardMenuItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        widget: DashboardOverviewPage(onAddUserPressed: _navigateToAddUser),
        allowedRoles: const ['basico', 'administrador'],
      ),
      _DashboardMenuItem(
        label: 'Usuarios',
        icon: Icons.group_outlined,
        activeIcon: Icons.group,
        widget: UserManagementPage(onAddUserPressed: _navigateToAddUser),
        allowedRoles: const ['administrador'], // Solo el rol administrador
      ),
      _DashboardMenuItem(
        label: 'Registros',
        icon: Icons.list_alt_outlined,
        activeIcon: Icons.list_alt,
        widget: const RegistryManagementPage(),
        allowedRoles: const ['basico', 'administrador'],
      ),
      _DashboardMenuItem(
        label: 'Ajustes',
        icon: Icons.settings_outlined,
        activeIcon: Icons.settings,
        widget: const SettingsPage(),
        allowedRoles: const ['basico', 'administrador'],
      ),
    ];

    // Filtrar los elementos del menú según el rol del usuario actual
    final allowedItems = menuItems.where((item) => item.allowedRoles.contains(userRole)).toList();

    // Validar el índice actual
    if (_currentIndex >= allowedItems.length) {
      _currentIndex = 0;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.admin_panel_settings, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            Text('Irbis - ${userRole.toUpperCase()}'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.onSurfaceVariant),
            tooltip: 'Cerrar Sesión',
            onPressed: () async {
              await AuthController().logout();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: AppColors.outlineVariant,
            height: 1.0,
          ),
        ),
      ),
      body: allowedItems.isEmpty
          ? const Center(child: Text('Sin permisos para visualizar contenido.'))
          : allowedItems[_currentIndex].widget,
      bottomNavigationBar: allowedItems.isEmpty
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.surfaceContainerLowest,
              selectedItemColor: AppColors.secondary,
              unselectedItemColor: AppColors.onSurfaceVariant,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, fontFamily: 'Inter'),
              unselectedLabelStyle: const TextStyle(fontSize: 11, fontFamily: 'Inter'),
              items: allowedItems.map((item) {
                return BottomNavigationBarItem(
                  icon: Icon(item.icon),
                  activeIcon: Icon(item.activeIcon, color: AppColors.secondary),
                  label: item.label,
                );
              }).toList(),
            ),
    );
  }
}
