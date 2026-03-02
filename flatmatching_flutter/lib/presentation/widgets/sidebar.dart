import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'app_icons.dart';

import '../../domain/providers/auth_provider.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isAdmin = authProvider.isAdmin;
    final currentPath = GoRouterState.of(context).uri.toString();

    final menuItems = [
      {'icon': AppIcons.layoutDashboard, 'label': 'Dashboard', 'href': '/dashboard', 'adminOnly': false},
      {'icon': AppIcons.building, 'label': 'Properties', 'href': '/properties', 'adminOnly': false},
      {'icon': AppIcons.users, 'label': 'Leads', 'href': '/leads', 'adminOnly': false},
      {'icon': AppIcons.sparkles, 'label': 'Matching', 'href': '/matching', 'adminOnly': false},
      {'icon': AppIcons.pieChart, 'label': 'Analytics', 'href': '/analytics', 'adminOnly': false},
      {'icon': AppIcons.fileText, 'label': 'Deals Closed', 'href': '/deals', 'adminOnly': false},
      {'icon': AppIcons.userCog, 'label': 'Agents', 'href': '/agents', 'adminOnly': true},
      {'icon': AppIcons.settings, 'label': 'Settings', 'href': '/settings', 'adminOnly': false},
    ];

    final visibleItems = menuItems.where((item) => !(item['adminOnly'] as bool) || isAdmin).toList();

    return Container(
      width: 250,
      color: const Color(0xFF1A1A2E), // Dark theme from React
      child: Column(
        children: [
          // Logo Area
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isAdmin ? Colors.amber[500] : Colors.indigo[600],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isAdmin ? AppIcons.shieldCheck : AppIcons.building,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ProAgent', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    Row(
                      children: [
                        const Text('Real Estate', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        if (isAdmin) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber[500]!.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('ADMIN', style: TextStyle(color: Colors.amber[400], fontSize: 9, fontWeight: FontWeight.bold)),
                          )
                        ]
                      ],
                    )
                  ],
                ),
              ],
            ),
          ),
          // Navigation
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: visibleItems.length,
              itemBuilder: (context, index) {
                final item = visibleItems[index];
                final href = item['href'] as String;
                final isActive = currentPath.startsWith(href);
                final adminOnly = item['adminOnly'] as bool;
                
                final bgColor = isActive 
                    ? (adminOnly && isAdmin ? Colors.amber[500] : Colors.indigo[600])
                    : Colors.transparent;
                final textColor = isActive ? Colors.white : Colors.white70;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        context.go(href);
                        if (Scaffold.of(context).isDrawerOpen) {
                          Scaffold.of(context).closeDrawer();
                        }
                      },
                      hoverColor: Colors.white10,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Icon(item['icon'] as IconData, color: textColor, size: 20),
                            const SizedBox(width: 12),
                            Text(item['label'] as String, style: TextStyle(color: textColor, fontWeight: FontWeight.w500, fontSize: 14)),
                            if (adminOnly) ...[
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber[500]!.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text('ADMIN', style: TextStyle(color: Colors.amber[400], fontSize: 9, fontWeight: FontWeight.bold)),
                              )
                            ]
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          // Logout
          Padding(
            padding: const EdgeInsets.all(16),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                hoverColor: Colors.white10,
                onTap: () {
                  authProvider.signOut();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(AppIcons.logOut, color: Colors.white70, size: 20),
                      const SizedBox(width: 12),
                      const Text('Logout', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w500, fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
