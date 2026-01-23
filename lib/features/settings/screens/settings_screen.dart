import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/stats_provider.dart';
import '../../../core/providers/purchase_provider.dart';
import '../../../core/theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Appearance section
          _SectionHeader(title: 'Appearance'),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return _SettingsTile(
                icon: Icons.brightness_6_outlined,
                title: 'Dark Mode',
                trailing: Switch(
                  value: themeProvider.themeMode == ThemeMode.dark,
                  onChanged: (value) {
                    themeProvider.setThemeMode(
                      value ? ThemeMode.dark : ThemeMode.light,
                    );
                  },
                  activeTrackColor: AppColors.primary.withOpacity(0.5),
                  activeColor: Colors.white,
                ),
              );
            },
          ),
          const Divider(height: 1),

          // Premium section
          const SizedBox(height: 24),
          _SectionHeader(title: 'Premium'),
          
          Consumer<PurchaseProvider>(
            builder: (context, purchaseProvider, child) {
              return _SettingsTile(
                icon: purchaseProvider.hasRemovedAds 
                    ? Icons.check_circle 
                    : Icons.block,
                title: purchaseProvider.hasRemovedAds 
                    ? 'Ads Removed ✓' 
                    : 'Remove Ads',
                subtitle: purchaseProvider.hasRemovedAds 
                    ? 'Thank you for your support!' 
                    : 'Enjoy ad-free experience for \$1.99',
                iconColor: purchaseProvider.hasRemovedAds 
                    ? AppColors.success 
                    : AppColors.primary,
                onTap: () => context.push('/remove-ads'),
              );
            },
          ),
          const Divider(height: 1),

          // Data section
          const SizedBox(height: 24),
          _SectionHeader(title: 'Data'),
          
          Consumer<StatsProvider>(
            builder: (context, statsProvider, child) {
              return _SettingsTile(
                icon: Icons.delete_sweep_outlined,
                title: 'Clear Statistics',
                subtitle: 'Reset all your stats',
                onTap: () => _showClearStatsDialog(context, statsProvider),
              );
            },
          ),
          const Divider(height: 1),

          Consumer<OnboardingProvider>(
            builder: (context, onboardingProvider, child) {
              return _SettingsTile(
                icon: Icons.replay_outlined,
                title: 'Reset Onboarding',
                subtitle: 'Show onboarding screens again',
                onTap: () => _showResetOnboardingDialog(context, onboardingProvider),
              );
            },
          ),
          const Divider(height: 1),

          // About section
          const SizedBox(height: 24),
          _SectionHeader(title: 'About'),
          
          _SettingsTile(
            icon: Icons.info_outline,
            title: 'About DeClutr',
            subtitle: 'Version 1.0.0',
            onTap: () => _showAboutDialog(context),
          ),
          const Divider(height: 1),

          _SettingsTile(
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            subtitle: 'Your data stays on your device',
            onTap: () => _showPrivacyDialog(context),
          ),
          const Divider(height: 1),

          const SizedBox(height: 32),

          // View stats button
          Center(
            child: ElevatedButton.icon(
              onPressed: () => context.push('/stats'),
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('View Stats'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showClearStatsDialog(BuildContext context, StatsProvider statsProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Stats?'),
        content: const Text(
          'This will permanently delete all your statistics. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await statsProvider.clearAllStats();
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Stats cleared successfully')),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showResetOnboardingDialog(BuildContext context, OnboardingProvider onboardingProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Onboarding?'),
        content: const Text(
          'The onboarding screens will be shown again the next time you open the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await onboardingProvider.resetOnboarding();
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Onboarding reset successfully')),
                );
              }
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About DeClutr'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DeClutr',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('Version 1.0.0'),
            SizedBox(height: 16),
            Text(
              'Swipe through your photos to declutter - keep, delete, or favorite with simple gestures.',
            ),
            SizedBox(height: 16),
            Text(
              'Made with ❤️ using Flutter',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Privacy Matters',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text(
                '• All data stays on your device\n'
                '• No cloud storage or backup\n'
                '• No tracking or analytics\n'
                '• No account required\n'
                '• Photo access is only used to show and delete photos\n'
                '• Statistics are stored locally\n'
                '• Deleted photos are permanently removed from your device',
              ),
              SizedBox(height: 16),
              Text(
                'DeClutr only accesses your photos to help you declutter. We never send your photos or data anywhere.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8, top: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppColors.primary;
    
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: effectiveIconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: effectiveIconColor),
      ),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: trailing ?? 
          (onTap != null 
              ? const Icon(Icons.chevron_right) 
              : null),
      onTap: onTap,
    );
  }
}
