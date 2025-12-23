import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart'; // Access AppTheme, AppState, and ApiService
import 'login_screen.dart';
import 'staff_management_screen.dart';
import 'stock_management_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isAdmin = appState.isAdmin;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Profile Section
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.accentColor,
                  child: Text(
                    appState.currentUser?.fullName.substring(0, 1) ?? 'U',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  appState.currentUser?.fullName ?? '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  appState.currentUser?.username ?? '',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Chip(
                  label: Text(
                    appState.currentUser?.role.toUpperCase() ?? '',
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: AppTheme.accentColor,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Admin Only Sections
        if (isAdmin) ...[
          _buildSectionTitle('Admin Functions'),
          _buildSettingsTile(
            context,
            'Stock Management',
            Icons.inventory,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StockManagementScreen()),
              );
            },
          ),
          _buildSettingsTile(
            context,
            'Manage Staff',
            Icons.people,
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StaffManagementScreen()),
              );
            },
          ),
          const SizedBox(height: 16),
        ],

        _buildSectionTitle('General'),

        _buildSettingsTile(
          context,
          'Manage Clients',
          Icons.business,
          () {
            // TODO: Navigate to client management
          },
        ),

        _buildSettingsTile(
          context,
          'Create Backup',
          Icons.backup,
          () async {
            try {
              await ApiService.createBackup(appState.currentUser!.token);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Backup created successfully'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Backup failed: $e')),
              );
            }
          },
        ),

        const SizedBox(height: 16),

        _buildSectionTitle('Account'),

        _buildSettingsTile(
          context,
          'Logout',
          Icons.logout,
          () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Logout'),
                content: const Text('Are you sure you want to logout?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerColor,
                    ),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            );

            if (confirm == true) {
              await appState.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            }
          },
          trailing: const Icon(Icons.logout, color: AppTheme.dangerColor),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap, {
    Widget? trailing,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.accentColor),
        title: Text(title),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
