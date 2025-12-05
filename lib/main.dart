import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_theme.dart';
import 'screens/home_screen.dart';
import 'services/firebase_service.dart';
import 'providers/theme_provider.dart';
import 'providers/pro_provider.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before starting the app
  // This is required because AuthService needs Firebase to be initialized
  try {
    await FirebaseService().initialize().timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        print(
          ' Firebase initialization timed out - continuing in offline mode',
        );
      },
    );
    print(' Firebase initialized successfully');
  } catch (e) {
    print(' Firebase initialization failed: $e');
    print('App will work in offline-only mode');
    // App continues to work without Firebase
  }

  // Create and initialize ThemeProvider
  final themeProvider = ThemeProvider();
  await themeProvider.initialize();

  // Create and initialize ProProvider
  final proProvider = ProProvider();
  await proProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: proProvider),
      ],
      child: const PadelManagerApp(),
    ),
  );
}

class PadelManagerApp extends StatelessWidget {
  const PadelManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Padel Manager',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: themeProvider.flutterThemeMode,
          home: const HomeScreen(),
        );
      },
    );
  }
}
