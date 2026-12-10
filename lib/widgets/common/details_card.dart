import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// White card with a subtle border — the standard section container used on
/// order / exchange screens.
class DetailsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  const DetailsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.white,
    this.borderColor = AppColors.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

/// Large page title + grey subtitle used at the top of each screen.
class ScreenHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;

  const ScreenHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.15,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.secondaryText,
            ),
          ),
        ],
        ?subtitleWidget,
      ],
    );
  }
}

/// Copy icon that puts [value] on the clipboard and confirms with a SnackBar.
class CopyIdButton extends StatelessWidget {
  final String value;
  final String label;
  final double size;

  const CopyIdButton({
    super.key,
    required this.value,
    this.label = 'ID',
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy $label',
      child: InkResponse(
        radius: 20,
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: value));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('$label copied: $value')));
        },
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(Icons.copy_rounded, size: size),
        ),
      ),
    );
  }
}

/// Small grey label above a bold value.
class LabeledValue extends StatelessWidget {
  final String label;
  final String value;
  final CrossAxisAlignment alignment;
  final Widget? trailing;
  final double valueSize;

  const LabeledValue({
    super.key,
    required this.label,
    required this.value,
    this.alignment = CrossAxisAlignment.start,
    this.trailing,
    this.valueSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: valueSize,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 4), trailing!],
          ],
        ),
      ],
    );
  }
}

/// Underlined text action, e.g. "Edit" / "View Size Guide".
class TextLinkAction extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const TextLinkAction({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            color: enabled ? AppColors.primaryText : AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}

/// "Need Help?" row with headset icon and chevron — opens the local support
/// dialog.
class NeedHelpRow extends StatelessWidget {
  final VoidCallback onTap;
  const NeedHelpRow({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: const DetailsCard(
        child: Row(
          children: [
            Icon(Icons.headset_mic_outlined, size: 24),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Need Help?',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Chat with our support team',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.secondaryText),
          ],
        ),
      ),
    );
  }
}
