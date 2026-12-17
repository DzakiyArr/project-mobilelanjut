import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'models/product.dart';
import 'repositories/auth_repository.dart';
import 'repositories/cart_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/profile_repository.dart';
import 'services/auth_service.dart';
import 'services/cart_service.dart';
import 'services/product_service.dart';
import 'services/profile_service.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/cart_view_model.dart';
import 'view_models/product_view_model.dart';
import 'view_models/profile_view_model.dart';
import 'views/cart_view.dart';
import 'views/login_view.dart';
import 'views/main_shell_view.dart';
import 'views/admin_shell_view.dart';
import 'views/profile_view.dart';
import 'views/register_view.dart';
import 'views/splash_view.dart';

class AppPalette {
  const AppPalette._();

  static const Color mint = Color(0xFFA9FFF7);
  static const Color canvas = Color(0xFFF3F7F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF0E2F33);
  static const Color inkMuted = Color(0xFF4D6B68);
  static const Color border = Color(0xFFD5E3DA);
  static const Color price = Color(0xFF087A55);
  static const Color errorBg = Color(0xFFFEE2E2);
  static const Color errorInk = Color(0xFFDC2626);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MolaStoreApp());
}

class MolaStoreApp extends StatelessWidget {
  const MolaStoreApp({
    super.key,
    this.apiClient,
    this.tokenStorage,
    this.onPickAvatar,
    this.onLoggedOut,
    this.onProductTap,
    this.initialRoute = '/splash',
    this.splashDuration = const Duration(milliseconds: 2800),
  });

  final ApiClient? apiClient;
  final TokenStorage? tokenStorage;
  final AvatarFilePicker? onPickAvatar;
  final VoidCallback? onLoggedOut;
  final ValueChanged<Product>? onProductTap;
  final String initialRoute;
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    final client = apiClient ?? ApiClient();
    final storage = tokenStorage ?? SharedPrefsTokenStorage();

    final profileRepository = ProfileRepository(
      service: ProfileService(client),
      tokenStorage: storage,
    );
    final authRepository = AuthRepository(
      service: AuthService(apiClient: client),
      tokenStorage: storage,
    );
    final productRepository = ProductRepository(
      service: ProductService(apiClient: client),
      tokenStorage: storage,
    );
    final cartRepository = CartRepository(
      service: CartService(apiClient: client),
      tokenStorage: storage,
    );

    final fontFamily = GoogleFonts.outfit().fontFamily;
    final textTheme = ThemeData.light().textTheme.apply(
      fontFamily: fontFamily,
      bodyColor: AppPalette.ink,
      displayColor: AppPalette.ink,
    );

    final appRoutes = <String, WidgetBuilder>{
      '/splash': (context) => SplashView(
        duration: splashDuration,
        onCompleted: () {
          handleSplashNavigation(
            context: context,
            storage: storage,
          );
        },
      ),
      '/home': (context) => MainShellView(
        tokenStorage: storage,
        onPickAvatar: onPickAvatar,
        onLoggedOut: onLoggedOut,
        onProductTap: onProductTap,
      ),
      '/login': (context) {
        final authViewModel = context.read<AuthViewModel>();
        final profileViewModel = context.read<ProfileViewModel>();
        final cartViewModel = context.read<CartViewModel>();
        final navigator = Navigator.of(context);

        return LoginView(
          onLoginSuccess: () {
            final isAdmin = authViewModel.isAdmin;

            if (!navigator.mounted) return;

            if (isAdmin) {
              navigator.pushNamedAndRemoveUntil(
                '/admin',
                (route) => false,
              );
              return;
            }

            profileViewModel.loadProfile();
            cartViewModel.loadCart();

            if (navigator.canPop()) {
              navigator.pop(true);
            } else {
              navigator.pushNamedAndRemoveUntil(
                '/home',
                (route) => false,
              );
            }
          },
          onRegisterTap: () async {
            await navigator.pushNamed('/register');

            if (!navigator.mounted) return;

            authViewModel.clearFeedback();
          },
        );
      },
       '/admin': (context) => AdminShellView(
        tokenStorage: storage,
        profileViewModel: context.read<ProfileViewModel>(),
        onPickAvatar: onPickAvatar,
        onLoggedOut: () {
          context.read<CartViewModel>().clearLocalCart();
          context.read<AuthViewModel>().clearUser();

          onLoggedOut?.call();

          Navigator.of(context).pushNamedAndRemoveUntil(
            '/login',
            (_) => false,
          );
        },
      ),
      '/register': (context) => RegisterView(
        onRegisterSuccess: (response) {
          final messenger = ScaffoldMessenger.of(context);
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).pushReplacementNamed('/login');
          }
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(response.message)));
        },
        onLoginTap: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).pushReplacementNamed('/login');
          }
        },
      ),
      '/profile': (context) {
        final profileViewModel = context.read<ProfileViewModel>();
        final cartViewModel = context.read<CartViewModel>();
        final navigator = Navigator.of(context);

        return ProfileView(
          profileViewModel: profileViewModel,
          onPickAvatar: onPickAvatar,
          onLoggedOut: () {
            cartViewModel.clearLocalCart();
            onLoggedOut?.call();

            if (!navigator.mounted) return;

            navigator.pushNamedAndRemoveUntil(
              '/login',
              (_) => false,
            );
          },
        );
      },
      '/cart': (context) =>
          CartView(cartViewModel: context.read<CartViewModel>()),
    };

    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: client),
        ChangeNotifierProvider<ProfileViewModel>(
          create: (_) => ProfileViewModel(repository: profileRepository),
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (_) => AuthViewModel(repository: authRepository),
        ),
        ChangeNotifierProvider<ProductViewModel>(
          create: (_) => ProductViewModel(repository: productRepository),
        ),
        ChangeNotifierProvider<CartViewModel>(
          create: (_) => CartViewModel(repository: cartRepository),
        ),
      ],
      child: MaterialApp(
        title: 'Mola Mart',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: AppPalette.canvas,
          fontFamily: fontFamily,
          textTheme: textTheme,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppPalette.mint,
            primary: AppPalette.ink,
            onPrimary: AppPalette.mint,
            surface: AppPalette.surface,
            onSurface: AppPalette.ink,
          ),
          cardTheme: CardThemeData(
            color: AppPalette.surface,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppPalette.border),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: AppPalette.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppPalette.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppPalette.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppPalette.ink, width: 1.5),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.ink,
              foregroundColor: AppPalette.mint,
              elevation: 0,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppPalette.ink,
              side: const BorderSide(color: AppPalette.ink),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppPalette.ink,
            contentTextStyle: GoogleFonts.outfit(
              color: AppPalette.mint,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        initialRoute: initialRoute,
        onGenerateInitialRoutes: (String requestedRoute) {
          final startRoute = initialRoute == '/splash'
              ? '/splash'
              : requestedRoute;
          final builder = appRoutes[startRoute] ?? appRoutes['/splash']!;
          return <Route<dynamic>>[
            MaterialPageRoute<void>(
              settings: RouteSettings(name: startRoute),
              builder: builder,
            ),
          ];
        },
        routes: appRoutes,
      ),
    );
  }
}

Future<bool> showSessionRetryDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Koneksi Bermasalah'),
        content: const Text(
          'Kami belum dapat memverifikasi sesi akun kamu. '
          'Periksa koneksi internet atau coba kembali. '
          'Token login kamu tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Ke Login'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Coba Lagi'),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

Future<void> handleSplashNavigation({
  required BuildContext context,
  required TokenStorage storage,
}) async {
  final token = await storage.readToken();

  if (!context.mounted) return;

  final navigator = Navigator.of(context);
  final profileViewModel = context.read<ProfileViewModel>();
  final authViewModel = context.read<AuthViewModel>();
  final cartViewModel = context.read<CartViewModel>();

  if (token == null || token.trim().isEmpty) {
    navigator.pushReplacementNamed('/home');
    return;
  }

  while (navigator.mounted) {
    await profileViewModel.loadProfile();

    if (!navigator.mounted) return;

    final profile = profileViewModel.profile;

    if (profile != null) {
     
      authViewModel.restoreUserFromProfile(profile);

      final role = profile.role.trim().toLowerCase();

      if (role == 'admin') {
        navigator.pushReplacementNamed('/admin');
        return;
      }

      if (role == 'customer') {
        cartViewModel.loadCart();

        navigator.pushReplacementNamed('/home');
        return;
      }

      authViewModel.clearUser();
      navigator.pushReplacementNamed('/login');
      return;
    }

    if (profileViewModel.isUnauthorized) {
      await storage.clearToken();

      if (!navigator.mounted) return;

      authViewModel.clearUser();

      navigator.pushReplacementNamed('/login');
      return;
    }

    final shouldRetry = await showSessionRetryDialog(
      navigator.context,
    );

    if (!navigator.mounted) return;

    if (!shouldRetry) {
      navigator.pushReplacementNamed('/login');
      return;
    }
  }
}
