import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../providers/theme_provider.dart';
import '../app_theme.dart';

/// A widget that displays theme selection options
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingMedium,
                vertical: AppTheme.spacingSmall,
              ),
              child: Text(
                'App Theme',
                style: TextStyle(
                  fontSize: AppTheme.fontSizeLarge,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.getTextPrimary(context),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            ...AppThemeType.values.map(
              (theme) => _buildThemeOption(context, theme, themeProvider),
            ),
          ],
        );
      },
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    AppThemeType theme,
    ThemeProvider themeProvider,
  ) {
    final isSelected = themeProvider.colorPalette == theme;
    final palette = AppColors.getPalette(theme);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMedium,
        vertical: AppTheme.spacingXSmall,
      ),
      child: InkWell(
        onTap: () => themeProvider.setColorPalette(theme),
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          decoration: BoxDecoration(
            color:
                isSelected
                    ? palette.primary.withOpacity(0.15)
                    : AppTheme.getSurface(context),
            borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            border: Border.all(
              color: isSelected ? palette.primary : AppTheme.getBorder(context),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              // Color preview circles
              _buildColorPreview(palette),
              const SizedBox(width: AppTheme.spacingMedium),
              // Theme info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppColors.getThemeName(theme),
                      style: TextStyle(
                        fontSize: AppTheme.fontSizeBody,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _getThemeDescription(theme),
                      style: TextStyle(
                        fontSize: AppTheme.fontSizeSmall,
                        color: AppTheme.getTextSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              // Selected indicator
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: palette.primary,
                  size: AppTheme.iconSizeMedium,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColorPreview(ColorPalette palette) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildColorCircle(palette.backgroundDark),
        _buildColorCircle(palette.primary, overlap: true),
        _buildColorCircle(palette.cardDark, overlap: true),
      ],
    );
  }

  Widget _buildColorCircle(Color color, {bool overlap = false}) {
    return Container(
      width: 24,
      height: 24,
      margin: EdgeInsets.only(left: overlap ? -8 : 0),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
      ),
    );
  }

  String _getThemeDescription(AppThemeType theme) {
    switch (theme) {
      case AppThemeType.legacy:
        return 'Original dark theme with teal accents';
      case AppThemeType.ocean:
        return 'Deep blue theme with sky highlights';
      case AppThemeType.midnight:
        return 'Purple-tinted dark theme';
      case AppThemeType.forest:
        return 'Green nature-inspired theme';
    }
  }
}

/// Compact theme selector for use in dialogs or smaller spaces
class ThemeSelectorCompact extends StatelessWidget {
  const ThemeSelectorCompact({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children:
              AppThemeType.values.map((theme) {
                final isSelected = themeProvider.colorPalette == theme;
                final palette = AppColors.getPalette(theme);

                return GestureDetector(
                  onTap: () => themeProvider.setColorPalette(theme),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: palette.backgroundDark,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                isSelected
                                    ? palette.primary
                                    : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: palette.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppColors.getThemeName(theme),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          color:
                              isSelected
                                  ? palette.primary
                                  : AppTheme.getTextSecondary(context),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
        );
      },
    );
  }
}
