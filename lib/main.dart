import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/playlist_provider.dart';
import 'providers/listening_progress_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const QuranExplorerApp());
}

class QuranExplorerApp extends StatelessWidget {
  const QuranExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlaylistProvider()),
        ChangeNotifierProvider(create: (_) => ListeningProgressProvider()),
      ],
      child: MaterialApp(
        title: 'Quran Explorer',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6A1B9A), // Use a deep purple as the seed color
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF1A1A2E), // Dark background color
          appBarTheme: AppBarTheme(
            backgroundColor: const Color(0xFF1A1A2E),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          cardTheme: CardThemeData(
            color: const Color(0xFF2E2E4A), // Darker card background
            elevation: 4,
            shadowColor: Colors.purple,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
