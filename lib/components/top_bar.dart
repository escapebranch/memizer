import 'package:flutter/material.dart';
import 'package:memizer/theme/app_theme.dart';

class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({ super.key });

  @override
  Size get preferredSize => Size.fromHeight(80);

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.canvasWhite,
          border: Border(
            bottom: BorderSide(
              color: AppColors.borderHairline,
              width: 1
            )
          )
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              "MEMIZER",
              style: AppTypography.headlineSm,
            ),
          ],
        ),
      ),
    );
  }
}