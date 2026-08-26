import 'package:flutter/material.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/screens/dashboard_overview_page.dart';
import 'package:frontend/views/screens/user_management_page.dart';
import 'package:frontend/views/screens/registry_management_page.dart';
import 'package:frontend/views/screens/settings_page.dart';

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
    final List<Widget> pages = [
      DashboardOverviewPage(onAddUserPressed: _navigateToAddUser),
      UserManagementPage(onAddUserPressed: _navigateToAddUser),
      const RegistryManagementPage(),
      const SettingsPage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.admin_panel_settings, color: AppColors.primary, size: 24),
            SizedBox(width: 8),
            Text('Irbis'),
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
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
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
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard, color: AppColors.secondary),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.group_outlined),
            activeIcon: Icon(Icons.group, color: AppColors.secondary),
            label: 'Usuarios',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            activeIcon: Icon(Icons.list_alt, color: AppColors.secondary),
            label: 'Registros',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings, color: AppColors.secondary),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
