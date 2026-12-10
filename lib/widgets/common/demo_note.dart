import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Small muted line that labels simulated functionality ("Demo …").
class DemoNote extends StatelessWidget {
  final String text;
  final TextAlign align;
  const DemoNote(this.text, {super.key, this.align = TextAlign.start});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.4,
        color: AppColors.secondaryText,
      ),
    );
  }
}
