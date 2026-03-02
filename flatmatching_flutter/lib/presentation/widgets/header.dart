import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_icons.dart';
import 'package:go_router/go_router.dart';

import '../../domain/providers/auth_provider.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const AppHeader({super.key, required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  String _getInitials(String name) {
    if (name.isEmpty) return 'U';
    final parts = name.split(' ');
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, 1).toUpperCase();
  }

  void _showProfileMenu(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    showMenu(
      context: context,
      position: const RelativeRect.fromLTRB(1, 64, 0, 0),
      items: <PopupMenuEntry<dynamic>>[
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(authProvider.agentName, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(authProvider.agentEmail, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          onTap: () => context.go('/settings'),
          child: const Row(
            children: [
              Icon(AppIcons.user, size: 18),
              SizedBox(width: 8),
              Text("Profile"),
            ],
          ),
        ),
        PopupMenuItem(
          onTap: () => context.go('/settings'),
          child: const Row(
            children: [
              Icon(AppIcons.settings, size: 18),
              SizedBox(width: 8),
              Text("Settings"),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          onTap: () => authProvider.signOut(),
          child: const Row(
            children: [
              Icon(AppIcons.logOut, size: 18, color: Colors.red),
              SizedBox(width: 8),
              Text("Logout", style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final initials = _getInitials(authProvider.agentName);
    
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SafeArea(
        child: Row(
          children: [
            // Mobile Menu Button is handled by Scaffold AppBar automatically but we can customize
            if (MediaQuery.of(context).size.width < 1024)
              IconButton(
                icon: const Icon(AppIcons.menu, color: Colors.black87),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            if (MediaQuery.of(context).size.width < 1024)
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (MediaQuery.of(context).size.width >= 1024)
              const Spacer(),
              
            // Right Section
            IconButton(
              icon: const Icon(AppIcons.bell, color: Colors.black54),
              onPressed: () {},
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _showProfileMenu(context),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.indigo[500],
                      radius: 16,
                      child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    if (MediaQuery.of(context).size.width >= 600) ...[
                      const SizedBox(width: 8),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(authProvider.agentName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          Text(authProvider.agentEmail, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        ],
                      ),
                      const SizedBox(width: 4),
                      const Icon(AppIcons.chevronDown, size: 16, color: Colors.black54),
                    ]
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
