import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:rflutter_alert/rflutter_alert.dart';
import 'package:frontend/core/constants/app_colors.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/controllers/auth_controller.dart';
import 'package:frontend/views/dashboard_overview_page.dart';
import 'package:frontend/views/resumen_industria_page.dart';
import 'package:frontend/views/resumen_camaronera_page.dart';
import 'package:frontend/views/resumen_barco_page.dart';
import 'package:frontend/views/user_management_page.dart';
import 'package:frontend/views/type_management_page.dart';
import 'package:frontend/views/registry_management_page.dart';
import 'package:frontend/views/settings_page.dart';

class _DashboardMenuItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget? widget;
  final List<String> allowedRoles;
  final List<_DashboardMenuItem> subItems;

  const _DashboardMenuItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.widget,
    required this.allowedRoles,
    this.subItems = const [],
  });

  bool get hasSubItems => subItems.isNotEmpty;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  int? _currentSubIndex;
  final Set<int> _expandedMenuIndices = {};
  bool _isSidebarCollapsed = false;

  void _toggleMenuExpanded(int index) {
    setState(() {
      if (_expandedMenuIndices.contains(index)) {
        _expandedMenuIndices.remove(index);
      } else {
        _expandedMenuIndices.add(index);
      }
    });
  }

  void _selectMenuItem(int index) {
    setState(() {
      _currentIndex = index;
      _currentSubIndex = null;
    });
  }

  void _selectSubMenuItem(int parentIndex, int subIndex) {
    setState(() {
      _currentIndex = parentIndex;
      _currentSubIndex = subIndex;
      _expandedMenuIndices.add(parentIndex);
    });
  }

  Widget _resolveActiveWidget(List<_DashboardMenuItem> allowedItems) {
    final activeItem = allowedItems[_currentIndex];
    if (activeItem.hasSubItems) {
      final subIdx = (_currentSubIndex != null && _currentSubIndex! < activeItem.subItems.length)
          ? _currentSubIndex!
          : 0;
      return activeItem.subItems[subIdx].widget ?? const SizedBox.shrink();
    }
    return activeItem.widget ?? const SizedBox.shrink();
  }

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
          fontSize: AppConstants.fontSizeBody,
          color: AppColors.onSurfaceVariant,
          fontFamily: AppConstants.fontFamilyBody,
        ),
        titleStyle: const TextStyle(
          fontSize: AppConstants.fontSizeTitle,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
          fontFamily: AppConstants.fontFamilyHeading,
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
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.w600,
              fontFamily: AppConstants.fontFamilyBody,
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
              fontSize: AppConstants.fontSizeBody,
              fontWeight: FontWeight.bold,
              fontFamily: AppConstants.fontFamilyBody,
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
        allowedRoles: const ['administrador'],
      ),
      _DashboardMenuItem(
        label: 'Resúmen',
        icon: Icons.insert_chart_outlined,
        activeIcon: Icons.insert_chart,
        allowedRoles: const ['basico', 'administrador'],
        subItems: [
          _DashboardMenuItem(
            label: 'Barco',
            icon: Icons.directions_boat_outlined,
            activeIcon: Icons.directions_boat,
            widget: ResumenBarcoPage(
              onAddUserPressed: _navigateToAddUser,
              selectedCategory: 'barco',
            ),
            allowedRoles: const ['basico', 'administrador'],
          ),
          _DashboardMenuItem(
            label: 'Industria',
            icon: Icons.factory_outlined,
            activeIcon: Icons.factory,
            widget: ResumenIndustriaPage(
              onAddUserPressed: _navigateToAddUser,
              selectedCategory: 'industria',
            ),
            allowedRoles: const ['basico', 'administrador'],
          ),
          _DashboardMenuItem(
            label: 'Camaronera',
            icon: Icons.water_outlined,
            activeIcon: Icons.water,
            widget: ResumenCamaroneraPage(
              onAddUserPressed: _navigateToAddUser,
              selectedCategory: 'camaronera',
            ),
            allowedRoles: const ['basico', 'administrador'],
          ),
        ],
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
        subItems: const [
          _DashboardMenuItem(
            label: 'Barco',
            icon: Icons.directions_boat_outlined,
            activeIcon: Icons.directions_boat,
            widget: TypeManagementPage(selectedCategory: 'barco'),
            allowedRoles: ['administrador'],
          ),
          _DashboardMenuItem(
            label: 'Industria',
            icon: Icons.factory_outlined,
            activeIcon: Icons.factory,
            widget: TypeManagementPage(selectedCategory: 'industria'),
            allowedRoles: ['administrador'],
          ),
          _DashboardMenuItem(
            label: 'Camaronera',
            icon: Icons.water_outlined,
            activeIcon: Icons.water,
            widget: TypeManagementPage(selectedCategory: 'camaronera'),
            allowedRoles: ['administrador'],
          ),
        ],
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

    // Filtrar los elementos del menú (y submenús) según el rol del usuario actual
    final allowedItems = menuItems
        .where((item) => item.allowedRoles.contains(userRole))
        .map((item) {
          if (!item.hasSubItems) return item;
          final allowedSubItems = item.subItems
              .where((sub) => sub.allowedRoles.contains(userRole))
              .toList();
          return _DashboardMenuItem(
            label: item.label,
            icon: item.icon,
            activeIcon: item.activeIcon,
            widget: item.widget,
            allowedRoles: item.allowedRoles,
            subItems: allowedSubItems,
          );
        })
        .toList();

    // Validar los índices actuales
    if (_currentIndex >= allowedItems.length) {
      _currentIndex = 0;
      _currentSubIndex = null;
    } else if (allowedItems.isNotEmpty) {
      final activeItem = allowedItems[_currentIndex];
      if (activeItem.hasSubItems) {
        if (_currentSubIndex == null || _currentSubIndex! >= activeItem.subItems.length) {
          _currentSubIndex = 0;
        }
      } else {
        _currentSubIndex = null;
      }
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
                fontSize: AppConstants.fontSizeTitle,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
                fontFamily: AppConstants.fontFamilyHeading,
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
              ? _resolveActiveWidget(allowedItems)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildResponsiveSidebar(allowedItems, isCollapsed),
                    Expanded(
                      child: _resolveActiveWidget(allowedItems),
                    ),
                  ],
                ),
      bottomNavigationBar: (kIsWeb)
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                final item = allowedItems[index];
                if (item.hasSubItems) {
                  _showSubMenuBottomSheet(index, item);
                } else {
                  _selectMenuItem(index);
                }
              },
              type: BottomNavigationBarType.fixed,
              backgroundColor: AppColors.surfaceContainerLowest,
              selectedItemColor: AppColors.secondary,
              unselectedItemColor: AppColors.onSurfaceVariant,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppConstants.fontSizeSmall, fontFamily: AppConstants.fontFamilyBody),
              unselectedLabelStyle: const TextStyle(fontSize: AppConstants.fontSizeSmall, fontFamily: AppConstants.fontFamilyBody),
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
                final isExpanded = _expandedMenuIndices.contains(index);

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
                                  fontSize: AppConstants.fontSizeBody,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                  fontFamily: AppConstants.fontFamilyBody,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (item.hasSubItems)
                              AnimatedRotation(
                                turns: isExpanded ? 0.5 : 0.0,
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 18,
                                  color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                ),
                              )
                            else if (isSelected)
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

                // Si el sidebar está colapsado y el ítem tiene submenú, mostrar PopupMenuButton
                if (isCollapsed && item.hasSubItems) {
                  return PopupMenuButton<int>(
                    tooltip: item.label,
                    offset: const Offset(64, 0),
                    color: AppColors.surfaceContainerLowest,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                      side: const BorderSide(color: AppColors.outlineVariant),
                    ),
                    onSelected: (subIndex) => _selectSubMenuItem(index, subIndex),
                    itemBuilder: (context) {
                      return [
                        PopupMenuItem<int>(
                          enabled: false,
                          height: 32,
                          child: Text(
                            item.label.toUpperCase(),
                            style: const TextStyle(
                              fontSize: AppConstants.fontSizeSmall,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onSurfaceVariant,
                              fontFamily: AppConstants.fontFamilyBody,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const PopupMenuDivider(height: 1),
                        ...List.generate(item.subItems.length, (subIndex) {
                          final subItem = item.subItems[subIndex];
                          final isSubSelected = isSelected && _currentSubIndex == subIndex;
                          return PopupMenuItem<int>(
                            value: subIndex,
                            height: 40,
                            child: Row(
                              children: [
                                Icon(
                                  isSubSelected ? subItem.activeIcon : subItem.icon,
                                  color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    subItem.label,
                                    style: TextStyle(
                                      fontSize: AppConstants.fontSizeBody,
                                      fontWeight: isSubSelected ? FontWeight.bold : FontWeight.w500,
                                      color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                      fontFamily: AppConstants.fontFamilyBody,
                                    ),
                                  ),
                                ),
                                if (isSubSelected)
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
                        }),
                      ];
                    },
                    child: content,
                  );
                }

                final menuTile = InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  onTap: () {
                    if (item.hasSubItems) {
                      _toggleMenuExpanded(index);
                    } else {
                      _selectMenuItem(index);
                    }
                  },
                  child: isCollapsed
                      ? Tooltip(
                          message: item.label,
                          waitDuration: const Duration(milliseconds: 300),
                          child: content,
                        )
                      : content,
                );

                if (isCollapsed || !item.hasSubItems) {
                  return menuTile;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    menuTile,
                    _buildSubMenuList(
                      parentIndex: index,
                      subItems: item.subItems,
                      isExpanded: isExpanded,
                    ),
                  ],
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
                        fontSize: AppConstants.fontSizeBody,
                        color: AppColors.onSurfaceVariant,
                        fontFamily: AppConstants.fontFamilyBody,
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
                            fontSize: AppConstants.fontSizeTitle,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontFamily: AppConstants.fontFamilyHeading,
                          ),
                        ),
                        if (email != null && email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: AppConstants.fontSizeSmall,
                              color: AppColors.onSurfaceVariant,
                              fontFamily: AppConstants.fontFamilyBody,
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
                              fontSize: AppConstants.fontSizeSmall,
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
                  final isExpanded = _expandedMenuIndices.contains(index);

                  final drawerTile = InkWell(
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    onTap: () {
                      if (item.hasSubItems) {
                        _toggleMenuExpanded(index);
                      } else {
                        Navigator.pop(context); // Cerrar drawer
                        _selectMenuItem(index);
                      }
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
                                fontSize: AppConstants.fontSizeBody,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                fontFamily: AppConstants.fontFamilyBody,
                              ),
                            ),
                          ),
                          if (item.hasSubItems)
                            AnimatedRotation(
                              turns: isExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 200),
                              child: Icon(
                                Icons.keyboard_arrow_down,
                                size: 18,
                                color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                              ),
                            )
                          else if (isSelected)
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

                  if (!item.hasSubItems) {
                    return drawerTile;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      drawerTile,
                      _buildSubMenuList(
                        parentIndex: index,
                        subItems: item.subItems,
                        isExpanded: isExpanded,
                        closeDrawerOnSelect: true,
                      ),
                    ],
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
                  fontSize: AppConstants.fontSizeBody,
                  fontFamily: AppConstants.fontFamilyBody,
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

  // Lista desplegable de submenú (compartida entre Sidebar expandido y Drawer)
  Widget _buildSubMenuList({
    required int parentIndex,
    required List<_DashboardMenuItem> subItems,
    required bool isExpanded,
    bool closeDrawerOnSelect = false,
  }) {
    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 200),
      sizeCurve: Curves.easeInOut,
      crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
      firstChild: const SizedBox.shrink(),
      secondChild: Padding(
        padding: const EdgeInsets.only(left: 16, top: 4),
        child: Container(
          padding: const EdgeInsets.only(left: 10),
          decoration: const BoxDecoration(
            border: Border(
              left: BorderSide(color: AppColors.outlineVariant, width: 1.5),
            ),
          ),
          child: Column(
            children: List.generate(subItems.length, (subIndex) {
              final subItem = subItems[subIndex];
              final isSubSelected = _currentIndex == parentIndex && _currentSubIndex == subIndex;

              return Padding(
                padding: EdgeInsets.only(bottom: subIndex == subItems.length - 1 ? 0 : 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  onTap: () {
                    if (closeDrawerOnSelect) {
                      Navigator.pop(context);
                    }
                    _selectSubMenuItem(parentIndex, subIndex);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSubSelected
                          ? AppColors.secondaryContainer.withValues(alpha: 0.7)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      border: isSubSelected
                          ? Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 1)
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSubSelected ? subItem.activeIcon : subItem.icon,
                          color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                          size: 17,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            subItem.label,
                            style: TextStyle(
                              fontSize: AppConstants.fontSizeBody,
                              fontWeight: isSubSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                              fontFamily: AppConstants.fontFamilyBody,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isSubSelected)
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
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // Selector de submenú para BottomNavigationBar en móvil nativo
  void _showSubMenuBottomSheet(int parentIndex, _DashboardMenuItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppConstants.radiusLg)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(AppConstants.radiusFull),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Icon(item.activeIcon, color: AppColors.primary, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: AppConstants.fontSizeTitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontFamily: AppConstants.fontFamilyHeading,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.outlineVariant),
                const SizedBox(height: 8),
                ...List.generate(item.subItems.length, (subIndex) {
                  final subItem = item.subItems[subIndex];
                  final isSubSelected = _currentIndex == parentIndex && _currentSubIndex == subIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _selectSubMenuItem(parentIndex, subIndex);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSubSelected ? AppColors.secondaryContainer : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          border: isSubSelected
                              ? Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1)
                              : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSubSelected ? subItem.activeIcon : subItem.icon,
                              color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                subItem.label,
                                style: TextStyle(
                                  fontSize: AppConstants.fontSizeBody,
                                  fontWeight: isSubSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSubSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                                  fontFamily: AppConstants.fontFamilyBody,
                                ),
                              ),
                            ),
                            if (isSubSelected)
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
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
