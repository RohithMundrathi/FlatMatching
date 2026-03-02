import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'domain/providers/auth_provider.dart';
import 'presentation/routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://dnokmbhbrozqxizszxdc.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRub2ttYmhicm96cXhpenN6eGRjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI3ODQ2ODgsImV4cCI6MjA3ODM2MDY4OH0.T6PduoBDOMtTyyZdNix2pfpcwpRfKAagqqYoDv5cyKs',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: Builder(
        builder: (context) {
          final router = AppRouter.router(context);
          return MaterialApp.router(
            title: 'Flatmatching',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
              useMaterial3: true,
              fontFamily: 'Inter', // Uses bundled Inter font (no google_fonts download)
            ),
            routerConfig: router,
          );
        }
      ),
    );
  }
}

