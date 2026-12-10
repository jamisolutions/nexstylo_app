import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Rounded grey search input with a search icon and a clear button
/// (references 14.png / 15.png).
class SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final bool autofocus;

  const SearchField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    required this.onClear,
    this.focusNode,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      textInputAction: TextInputAction.search,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.lightGrey,
        hintText: 'Search for products, brands, or categories...',
        hintMaxLines: 1,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 14, right: 8),
          child: Icon(Icons.search_rounded, size: 26),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 48),
        suffixIcon: IconButton(
          tooltip: 'Clear search',
          onPressed: onClear,
          icon: const Icon(
            Icons.cancel_rounded,
            size: 20,
            color: AppColors.secondaryText,
          ),
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.primaryBlack),
        ),
      ),
    );
  }
}
