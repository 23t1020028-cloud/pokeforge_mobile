import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/pokedex_provider.dart';
import 'providers/team_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/pokeforge_api_service.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  final authService = AuthService(storage);
  final serverApi = PokeforgeApiService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(storage)),
        ChangeNotifierProvider(create: (_) => AuthProvider(authService)),
        ChangeNotifierProvider(
          create: (_) => PokedexProvider(storage, serverApi: serverApi),
        ),
        ChangeNotifierProvider(create: (_) => TeamProvider(storage)),
      ],
      child: const PokeForgeApp(),
    ),
  );
}

class PokeForgeApp extends StatelessWidget {
  const PokeForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'PokéForge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeProv.themeMode,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final width = MediaQuery.sizeOf(context).width;
        if (width <= 900) return child;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return ColoredBox(
          color: isDark ? const Color(0xFF060911) : const Color(0xFFE6EBF5),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: child,
            ),
          ),
        );
      },
      home: const _AuthTeamSyncGate(child: MainShell()),
    );
  }
}

/// Đồng bộ danh sách đội hình theo đúng user mỗi khi khôi phục session lúc khởi động.
class _AuthTeamSyncGate extends StatefulWidget {
  final Widget child;
  const _AuthTeamSyncGate({required this.child});

  @override
  State<_AuthTeamSyncGate> createState() => _AuthTeamSyncGateState();
}

class _AuthTeamSyncGateState extends State<_AuthTeamSyncGate> {
  String? _lastKey;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.initialized && auth.storageUserKey != _lastKey) {
      _lastKey = auth.storageUserKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<TeamProvider>().loadForUser(auth.storageUserKey);
        }
      });
    }
    return widget.child;
  }
}
