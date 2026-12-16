import 'package:material_ui/material_ui.dart';

import 'routes.dart';
import 'theme/app_theme.dart';
import '../core/session/session_store.dart';

class NoStretchScrollBehavior extends MaterialScrollBehavior {
  const NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}

class _TopRouteObserver extends NavigatorObserver {
  String? namaAtas;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    namaAtas = route.settings.name ?? namaAtas;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    namaAtas = previousRoute?.settings.name ?? namaAtas;
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name == namaAtas) {
      namaAtas = previousRoute?.settings.name;
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    namaAtas = newRoute?.settings.name ?? namaAtas;
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final _TopRouteObserver _routeObserver = _TopRouteObserver();

  String get _initialRoute {
    // restore() sudah dijalankan di main(); sesi diketahui saat build pertama.
    if (SessionStore.isWarga) return AppRoutes.whatsappGate;
    if (SessionStore.isPengurus) return AppRoutes.verifikasiPengurus;
    if (SessionStore.isUbs) return AppRoutes.profilUbs;
    return AppRoutes.login;
  }

  @override
  void initState() {
    super.initState();
    SessionStore.unauthorized.addListener(_kembaliKeLogin);
  }

  @override
  void dispose() {
    SessionStore.unauthorized.removeListener(_kembaliKeLogin);
    super.dispose();
  }

  void _kembaliKeLogin() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    // Satu 401 sering muncul dari beberapa request sekaligus; cukup sekali.
    if (_routeObserver.namaAtas == AppRoutes.login) return;

    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Sesi berakhir. Silakan masuk kembali.')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TRIM',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      navigatorObservers: [_routeObserver],
      scrollBehavior: const NoStretchScrollBehavior(),
      theme: AppTheme.light,
      initialRoute: _initialRoute,
      routes: AppRoutes.table,
    );
  }
}
