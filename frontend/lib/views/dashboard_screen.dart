import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:rflutter_alert/rflutter_alert.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/dashboard_overview_page.dart';
import 'package:frontend/views/resumen_page.dart';
import 'package:frontend/views/user_management_page.dart';
import 'package:frontend/views/type_management_page.dart';
import 'package:frontend/views/registry_management_page.dart';
import 'package:frontend/views/settings_page.dart';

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
  bool _isSidebarCollapsed = false;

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
    final email = currentUser?.correo ?? '';

    // Centralización del menú de la aplicación
    final List<_DashboardMenuItem> menuItems = [
      _DashboardMenuItem(
        label: 'Escritorio',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard,
        widget: DashboardOverviewPage(onAddUserPressed: _navigateToAddUser),
        allowedRoles: const ['basico', 'administrador'],
      ),
      _DashboardMenuItem(
        label: 'Resúmen',
        icon: Icons.insert_chart_outlined,
        activeIcon: Icons.insert_chart,
        widget: ResumenPage(onAddUserPressed: _navigateToAddUser),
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
        label: 'Tipos',
        icon: Icons.category_outlined,
        activeIcon: Icons.category,
        widget: const TypeManagementPage(),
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

    // Puntos de ruptura responsivos
    final screenWidth = MediaQuery.of(context).size.width;
    final bool isMobile = screenWidth < 768;
    final bool isTablet = screenWidth >= 768 && screenWidth < 1024;
    final bool isCollapsed = isTablet ? true : _isSidebarCollapsed;

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: isMobile ? _buildDrawer(allowedItems, userRole, email) : null,
      appBar: AppBar(
        leading: !isMobile
            ? IconButton(
                icon: Icon(isCollapsed ? Icons.menu : Icons.menu_open, color: AppColors.primary),
                tooltip: isCollapsed ? 'Expandir menú' : 'Contraer menú',
                onPressed: () {
                  setState(() {
                    _isSidebarCollapsed = !isCollapsed;
                  });
                },
              )
            : null,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(6)),
              child: Image(image: AssetImage('assets/images/logo.jpg'), width: 24, height: 24, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            Text(
              '${AppConstants.appName} - ${userRole.toUpperCase()}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontFamily: 'Inter',
              ),
            ),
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
          : isMobile
              ? allowedItems[_currentIndex].widget
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildResponsiveSidebar(allowedItems, isCollapsed),
                    Expanded(
                      child: allowedItems[_currentIndex].widget,
                    ),
                  ],
                ),
      bottomNavigationBar: (kIsWeb)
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

  // Menú lateral responsivo (expandible / colapsable) para Tablet y Escritorio
  Widget _buildResponsiveSidebar(List<_DashboardMenuItem> items, bool isCollapsed) {
    final width = isCollapsed ? 72.0 : 240.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          right: BorderSide(color: AppColors.outlineVariant, width: 1.0),
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = _currentIndex == index;

                final content = Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCollapsed ? 0 : 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.secondaryContainer : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    border: isSelected
                        ? Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1)
                        : null,
                  ),
                  child: isCollapsed
                      ? Center(
                          child: Icon(
                            isSelected ? item.activeIcon : item.icon,
                            color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                            size: 22,
                          ),
                        )
                      : Row(
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                  fontFamily: 'Inter',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                );

                return InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  onTap: () {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  child: isCollapsed
                      ? Tooltip(
                          message: item.label,
                          waitDuration: const Duration(milliseconds: 300),
                          child: content,
                        )
                      : content,
                );
              },
            ),
          ),
          // Botón inferior para contraer / expandir
          const Divider(height: 1, color: AppColors.outlineVariant),
          InkWell(
            onTap: () {
              setState(() {
                _isSidebarCollapsed = !isCollapsed;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Icon(
                    isCollapsed ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left,
                    size: 20,
                    color: AppColors.onSurfaceVariant,
                  ),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 10),
                    const Text(
                      'Contraer',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Menú Drawer para vista Móvil (< 768px)
  Widget _buildDrawer(List<_DashboardMenuItem> items, String userRole, String? email) {
    return Drawer(
      backgroundColor: AppColors.surfaceContainerLowest,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Encabezado del Drawer con logo e info del usuario
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer.withValues(alpha: 0.3),
                border: const Border(
                  bottom: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  const ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                    child: Image(image: AssetImage('assets/images/logo.jpg'), width: 44, height: 44, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          AppConstants.appName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontFamily: 'Inter',
                          ),
                        ),
                        if (email != null && email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.onSurfaceVariant,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                          ),
                          child: Text(
                            userRole.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Items de navegación
            Expanded(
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
                      Navigator.pop(context); // Cerrar drawer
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
                            ? Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1)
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
            ),
            // Botón de cerrar sesión en la parte inferior del Drawer
            const Divider(height: 1, color: AppColors.outlineVariant),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error, size: 20),
              title: const Text(
                'Cerrar Sesión',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  fontFamily: 'Inter',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _confirmLogout();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
