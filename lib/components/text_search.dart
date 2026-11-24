import 'package:flutter/material.dart';
import 'package:memizer/theme/app_theme.dart';

class TextSearch extends StatefulWidget {
  const TextSearch({super.key});

  @override
  State<StatefulWidget> createState() => _TextSearch();
}

class _TextSearch extends State<TextSearch> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.rSm,
                  borderSide: BorderSide(
                    color: AppColors.borderHairline
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.rSm,
                  borderSide: BorderSide(color: AppColors.borderStrong),
                ),
                hintText: "Testing this out",
              ),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.onSecondaryContainer,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.secondaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(0)
              )
            ),
          ),
        ],
      ),
    );
  }
}
