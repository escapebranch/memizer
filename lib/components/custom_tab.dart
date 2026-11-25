import 'package:flutter/material.dart';
import 'package:memizer/theme/app_theme.dart';

class CustomTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 13,
      child: TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppRadius.lg,
        ),
        labelPadding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        indicator: BoxDecoration(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(0),
        ),
        labelColor: AppColors.inversePrimary,
        unselectedLabelColor: AppColors.onTertiaryFixed,
        tabs: [
          CustomTABTab(label: "Tab 1"),
          CustomTABTab(label: "Tab 2"),
          CustomTABTab(label: "Tab 3"),
          CustomTABTab(label: "Tab 4"),
          CustomTABTab(label: "Tab 5"),
          CustomTABTab(label: "Tab 6"),
          CustomTABTab(label: "Tab 7"),
          CustomTABTab(label: "Tab 8"),
          CustomTABTab(label: "Tab 9"),
          CustomTABTab(label: "Tab 10"),
          CustomTABTab(label: "Tab 11"),
          CustomTABTab(label: "Tab 12"),
          CustomTABTab(label: "Tab 13"),
        ],
      ),
    );
  }
}

class CustomTABTab extends StatelessWidget {
  final String label;

  const CustomTABTab({required this.label});

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: 36,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(0),
          // border: Border.all(color: AppColors.borderHairline),
        ),
        alignment: AlignmentGeometry.center,
        child: Text(this.label),
      ),
    );
  }
}
