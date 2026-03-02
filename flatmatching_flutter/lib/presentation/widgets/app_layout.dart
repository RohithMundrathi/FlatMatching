import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'sidebar.dart';
import 'header.dart';
import '../../domain/providers/auth_provider.dart';

class AppLayout extends StatelessWidget {
  final Widget child;
  final String title;

  const AppLayout({super.key, required this.child, this.title = ''});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    
    // Auth guard is handled by GoRouter but we can show loading here if needed
    if (authProvider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isDesktop = MediaQuery.of(context).size.width >= 1024;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // slate-100
      drawer: isDesktop ? null : const AppSidebar(),
      body: Row(
        children: [
          if (isDesktop) const AppSidebar(),
          Expanded(
            child: Column(
              children: [
                AppHeader(title: title),
                Expanded(
                  child: ClipRect(
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
