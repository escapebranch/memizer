import 'package:flutter/material.dart';
import 'package:memizer/theme/app_theme.dart';

class CustomFABAdd extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primaryContainer,
        ),
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Icon(
          Icons.add_rounded,
          size: 24,
          color: AppColors.onPrimaryContainer,
        ),
      ),
    );
  }
}
