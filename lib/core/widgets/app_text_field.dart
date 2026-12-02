import 'package:flutter/material.dart';
import 'package:ecommerce/core/constants/app_colors.dart';
import 'package:ecommerce/core/utils/responsive_utils.dart';
import 'package:ecommerce/core/theme/text_theme_extension.dart';

class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? labelText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final Color? bkgColor;
  final Color? borderColor;
  final bool enabled;
  final int? maxLength;
  final FormFieldValidator? validator;

  const AppTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.hintText,
    this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.bkgColor,
    this.borderColor,
    this.enabled = true,
    this.maxLength,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBorderColor =
        borderColor ?? (isDark ? Colors.grey.shade800 : Colors.grey.shade300);
    final borderRadius = BorderRadius.circular(16.w(context));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText != null) ...[
          Text(labelText!, style: context.textTheme.fieldLabel),
          SizedBox(height: 6.h(context)),
        ],

        Opacity(
          opacity: enabled ? 1.0 : 0.6,
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            maxLength: maxLength,
            obscureText: obscureText,
            keyboardType: keyboardType,
            maxLines: maxLines,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            textInputAction: textInputAction,
            style: context.textTheme.field,
            validator: validator,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: context.textTheme.secondaryHint,
              filled: true,
              fillColor:
                  bkgColor ??
                  (isDark
                      ? AppColors.darkBackground
                      : AppColors.lightBackground),
              prefixIcon: prefixIcon != null
                  ? Icon(
                      prefixIcon,
                      color: AppColors.lightTextSecondary,
                      size: 20.sp(context),
                    )
                  : null,
              suffixIcon: suffixIcon,
              border: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: BorderSide(color: effectiveBorderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: BorderSide(color: effectiveBorderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(
                  color: AppColors.peach,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(color: AppColors.badgeRed),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(
                  color: AppColors.badgeRed,
                  width: 1.5,
                ),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w(context),
                vertical: maxLines > 1 ? 14.h(context) : 12.h(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
