import 'package:flutter/material.dart';
import 'package:memizer/theme/app_theme.dart';

class MenuItem {
  final String name;
  IconData? iconName;

  MenuItem({required this.name, this.iconName});
}

class BottomNavigation extends StatefulWidget {
  const BottomNavigation({super.key});

  @override
  State<BottomNavigation> createState() => _BottomNavigation();
}

class _BottomNavigation extends State<BottomNavigation> {
  int _selectedIndex = 0;

  final List<MenuItem> menuItems = [
    MenuItem(name: "Vault", iconName: Icons.grid_view_rounded),
    MenuItem(name: "Search", iconName: Icons.search),
    MenuItem(name: "Share", iconName: Icons.flash_on_rounded),
    MenuItem(name: "Boards", iconName: Icons.folder_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.colorTokens;

    return SafeArea(
      child: Container(
        alignment: Alignment.centerLeft,
        height: 64,
        decoration: BoxDecoration(
          color: t.canvasWhite,
          borderRadius: AppRadius.rSm,
          border: Border(
            top: BorderSide(color: AppColors.borderHairline, width: 1),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(menuItems.length, (index) {
            final isSelected = _selectedIndex == index;

            return GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    menuItems[index].iconName,
                    color: isSelected
                        ? AppColors.tertiary
                        : AppColors.primaryFixedDim,
                    size: 20,
                  ),
                  Text(
                    menuItems[index].name.toUpperCase(),
                    style: AppTypography.headlineSm.copyWith(
                      fontSize: 12,
                      color: isSelected
                          ? AppColors.tertiary
                          : AppColors.primaryFixedDim,
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    width: isSelected ? 12 : 0,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.tertiary
                          : Colors.transparent,
                      borderRadius: AppRadius.rSm,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
