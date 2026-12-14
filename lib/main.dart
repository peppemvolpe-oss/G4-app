import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/chat_screens.dart';
import 'screens/community_screens.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'services/auth_service.dart';
import 'services/data_service.dart';
import 'services/update_service.dart';
import 'theme.dart';
import 'widgets/g4_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppFirebaseOptions.configured) {
    try {
      await Firebase.initializeApp(
        options: AppFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') AuthService.initErrorCode = e.code;
    } catch (_) {
      AuthService.initErrorCode = 'init-failed';
    }
  } else {
    AuthService.initErrorCode = 'not-configured';
  }
  await AuthService.instance.init();
  runApp(const G4App());
}

class G4App extends StatelessWidget {
  const G4App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'G4',
      debugShowCheckedModeBanner: false,
      theme: g4Theme(),
      home: const _Root(),
    );
  }
}

/// Porta dell'app: dentro solo soci approvati.
/// Chi non e' approvato vede presentazione minima e accesso.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateService.checkForUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AuthService.instance,
      builder: (context, _) {
        final auth = AuthService.instance;
        if (auth.isLoggedIn && !auth.profileLoaded) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!auth.isApproved) return const GateScreen();
        return const _Shell();
      },
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  static const _pages = [
    HomeScreen(),
    AreasScreen(),
    IdeasScreen(),
    MembershipScreen(),
    FundEventsScreen(),
    ChatsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            G4Logo(size: 38),
            SizedBox(width: 12),
            Text('G4 — Giochi, amici e idee',
                style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
        actions: [
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.instance
                .notifications(AuthService.instance.uid),
            builder: (context, snap) {
              final unread = (snap.data ?? const [])
                  .where((n) => n['read'] != true)
                  .length;
              return IconButton(
                tooltip: 'Notifiche',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const NotificationsScreen()),
                ),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Casa'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Aree'),
          NavigationDestination(icon: Icon(Icons.lightbulb), label: 'Idee'),
          NavigationDestination(
              icon: Icon(Icons.card_membership), label: 'Tessere'),
          NavigationDestination(icon: Icon(Icons.celebration), label: 'Fondi'),
          NavigationDestination(icon: Icon(Icons.chat), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profilo'),
        ],
      ),
    );
  }
}
