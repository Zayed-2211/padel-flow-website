import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'providers/theme_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingLarge),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppTheme.primaryTeal,
                  AppTheme.primaryTealDark,
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
            ),
            child: const Row(
              children: [
                Icon(Icons.settings, size: 32, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'App Settings',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Customize your experience',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.spacingLarge),

          // Appearance Section
          _buildSectionHeader('Appearance'),
          const SizedBox(height: AppTheme.spacingSmall),
          
          _buildThemeTile(context, themeProvider, isDark),

          const SizedBox(height: AppTheme.spacingLarge),

          // About Section
          _buildSectionHeader('About'),
          const SizedBox(height: AppTheme.spacingSmall),
          
          _buildInfoCard(
            context: context,
            icon: Icons.info_outline,
            title: 'Version',
            value: '1.0.0',
          ),

          _buildInfoCard(
            context: context,
            icon: Icons.sports_tennis,
            title: 'App',
            value: 'Padel Tournament Manager',
          ),
        ],
      ),
    );
  }

  Widget _buildThemeTile(BuildContext context, ThemeProvider themeProvider, bool isDark) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: BorderSide(
          color: isDark ? AppTheme.borderGray : AppTheme.borderLight, 
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingSmall),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                    borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                  ),
                  child: Icon(
                    themeProvider.themeMode.icon,
                    color: AppTheme.primaryTeal,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMedium),
                Expanded(
                  child: Text(
                    'Theme',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    ),
                  ),
                ),
                Text(
                  themeProvider.themeMode.displayName,
                  style: TextStyle(
                    color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMedium),
            // Theme mode buttons
            Row(
              children: AppThemeMode.values.map((mode) {
                final isSelected = themeProvider.themeMode == mode;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: mode != AppThemeMode.values.last ? 8 : 0,
                    ),
                    child: InkWell(
                      onTap: () => themeProvider.setThemeMode(mode),
                      borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected 
                              ? AppTheme.primaryTeal 
                              : (isDark ? AppTheme.cardDark : AppTheme.cardLight),
                          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
                          border: Border.all(
                            color: isSelected 
                                ? AppTheme.primaryTeal 
                                : (isDark ? AppTheme.borderGray : AppTheme.borderLight),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              mode.icon,
                              color: isSelected 
                                  ? Colors.white 
                                  : (isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                              size: 20,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mode.displayName,
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected 
                                    ? Colors.white 
                                    : (isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: AppTheme.spacingSmall),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryTeal,
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
  }) {
    final isDark = context.watch<ThemeProvider>().isDarkMode(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        side: BorderSide(
          color: isDark ? AppTheme.borderGray : AppTheme.borderLight, 
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMedium),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingSmall),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
                borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
              ),
              child: Icon(
                icon,
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                size: 24,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
