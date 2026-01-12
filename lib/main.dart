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
          title: 'Padel Flow',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: themeProvider.flutterThemeMode,
          home: const BackNavigationWrapper(child: HomeScreen()),
        );
      },
    );
  }
}

class BackNavigationWrapper extends StatefulWidget {
  final Widget child;

  const BackNavigationWrapper({super.key, required this.child});

  @override
  State<BackNavigationWrapper> createState() => _BackNavigationWrapperState();
}

class _BackNavigationWrapperState extends State<BackNavigationWrapper> {
  DateTime? _lastBackPress;

  Future<bool> _onWillPop() async {
    final now = DateTime.now();

    // If last back press was within 2 seconds, allow exit
    if (_lastBackPress != null &&
        now.difference(_lastBackPress!) < const Duration(seconds: 2)) {
      return true;
    }

    // Otherwise, show message and record time
    _lastBackPress = now;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Press back again to exit'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppTheme.primaryTeal,
        ),
      );
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (bool didPop) async {
        if (didPop) return;

        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: widget.child,
    );
  }
}
