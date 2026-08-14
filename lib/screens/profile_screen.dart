import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../services/document_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentProvider>();
    final user = provider.currentUser;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: Column(
                children: [
                  if (user != null) ...[
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                      backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                      child: user.photoUrl == null ? const Icon(LucideIcons.user, size: 40) : null,
                    ),
                    const SizedBox(height: 16),
                    Text(user.displayName ?? 'Account Holder', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(user.email, style: TextStyle(color: Colors.blueGrey[400], fontSize: 14)),
                  ] else ...[
                    const Icon(LucideIcons.circle_user, size: 80, color: Colors.blueGrey),
                    const SizedBox(height: 16),
                    const Text('Not Signed In', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => provider.loginAndFetch(),
                      icon: const Icon(LucideIcons.log_in),
                      label: const Text('Connect Account'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 30),
            _buildSection(context, 'Settings', [
              _buildTile(LucideIcons.shield_check, 'Security & Privacy', 'Manage encryption'),
              _buildTile(LucideIcons.cloud_lightning, 'Backup Sync', 'Auto-upload settings'),
              _buildTile(LucideIcons.settings, 'Preferences', 'Theme and notifications'),
            ]),
            const SizedBox(height: 20),
            _buildSection(context, 'Support', [
              _buildTile(LucideIcons.life_buoy, 'Help Center', 'FAQs and guides'),
              _buildTile(LucideIcons.info, 'About SmartArchive', 'Version 2.0.0 Premium'),
            ]),
            if (user != null) ...[
              const SizedBox(height: 30),
              TextButton.icon(
                onPressed: () => provider.signOut(),
                icon: const Icon(LucideIcons.log_out, size: 18),
                label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, bottom: 10),
          child: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.blueGrey[400], letterSpacing: 1)),
        ),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildTile(IconData icon, String title, String subtitle) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.blueGrey[50], borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 20, color: Colors.blueGrey[700])),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(LucideIcons.chevron_right, size: 16, color: Colors.blueGrey),
      onTap: () {},
    );
  }
}
