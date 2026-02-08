import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),

          _tile(
            icon: Icons.notifications,
            title: 'Notifications',
            subtitle: 'On / Off, sound, vibration',
          ),
          _tile(
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English',
          ),
          _tile(
            icon: Icons.dark_mode,
            title: 'Theme',
            subtitle: 'Light / Dark / System',
          ),
          _tile(
            icon: Icons.text_fields,
            title: 'Font Size',
            subtitle: 'Adjust text scaling',
          ),
          _tile(
            icon: Icons.info_outline,
            title: 'About Us',
            subtitle: 'App information',
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {},
      ),
    );
  }
}
