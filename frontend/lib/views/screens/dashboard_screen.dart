import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:rflutter_alert/rflutter_alert.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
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

  void _confirmLogout() {
    Alert(
      context: context,
      type: AlertType.warning,
      title: "Cerrar Sesión",
      desc: "¿Estás seguro de que deseas cerrar tu sesión?",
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
            await AuthController().logout();
            if (mounted) {
              Navigator.pushReplacementNamed(context, '/login');
            }
          },
          color: AppColors.primary,
          radius: BorderRadius.circular(AppConstants.radiusSm),
          child: const Text(
            "Cerrar Sesión",
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    ).show();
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

    // En web o pantallas amplias se despliega el menú lateral izquierdo
    final bool isSidebar = kIsWeb || MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.admin_panel_settings, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            Text('${AppConstants.appName} - ${userRole.toUpperCase()}'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.onSurfaceVariant),
            tooltip: 'Cerrar Sesión',
            onPressed: _confirmLogout,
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
          : isSidebar
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSidebar(allowedItems),
                    Expanded(
                      child: allowedItems[_currentIndex].widget,
                    ),
                  ],
                )
              : allowedItems[_currentIndex].widget,
      bottomNavigationBar: (allowedItems.isEmpty || isSidebar)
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

  // Menú lateral izquierdo para versión Web
  Widget _buildSidebar(List<_DashboardMenuItem> items) {
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          right: BorderSide(color: AppColors.outlineVariant, width: 1.0),
        ),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = _currentIndex == index;
          return InkWell(
            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            onTap: () {
              setState(() {
                _currentIndex = index;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                border: isSelected
                    ? Border.all(color: AppColors.primary.withOpacity(0.3), width: 1)
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected ? item.activeIcon : item.icon,
                    color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  if (isSelected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
