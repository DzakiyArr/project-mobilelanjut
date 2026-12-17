import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/product.dart';
import '../repositories/profile_repository.dart' show TokenStorage;
import '../view_models/auth_view_model.dart';
import '../view_models/cart_view_model.dart';
import '../view_models/product_view_model.dart';
import '../view_models/profile_view_model.dart';
import 'home_dashboard_view.dart';
import 'manage_categories_view.dart';
import 'manage_products_view.dart';
import 'profile_view.dart';
import 'register_view.dart';
import 'widgets/login_background.dart';

class MainShellView extends StatefulWidget {
  const MainShellView({
    super.key,
    required this.tokenStorage,
    this.initialTab = 0,
    this.onPickAvatar,
    this.onLoggedOut,
    this.onProductTap,
  });

  final TokenStorage tokenStorage;
  final int initialTab;
  final AvatarFilePicker? onPickAvatar;
  final VoidCallback? onLoggedOut;
  final ValueChanged<Product>? onProductTap;

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  late int _currentIndex;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, 1);
    _refreshAuthStatus();
  }

  Future<void> _refreshAuthStatus() async {
    final token = await widget.tokenStorage.readToken();
    final authed = token != null && token.trim().isNotEmpty;
    if (!mounted) return;
    if (authed != _isAuthenticated) {
      setState(() {
        _isAuthenticated = authed;
        if (!authed && _currentIndex > 1) {
          _currentIndex = 1;
        }
      });
    }
    if (authed) {
      final profileVm = context.read<ProfileViewModel>();
      if (profileVm.profile == null && !profileVm.isLoading) {
        profileVm.loadProfile();
      }
      final cartVm = context.read<CartViewModel>();
      if (!cartVm.isLoading) {
        cartVm.loadCart();
      }
    }
  }

  Future<void> _openLogin() async {
    context.read<AuthViewModel>().clearFeedback(notify: false);
    final loggedIn = await Navigator.of(context).pushNamed('/login');
    await _refreshAuthStatus();
    if (!mounted) return;
    if (loggedIn == true || _isAuthenticated) {
      context.read<ProfileViewModel>().loadProfile();
      context.read<CartViewModel>().loadCart();
      setState(() {
        _currentIndex = context.read<AuthViewModel>().isAdmin ? 1 : 0;
      });
    }
  }

  Future<void> _openRegister() async {
    context.read<AuthViewModel>().clearFeedback(notify: false);
    final messenger = ScaffoldMessenger.of(context);
    final nextAction = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (routeContext) => RegisterView(
          onRegisterSuccess: (response) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(response.message)));
            Navigator.of(routeContext).pop('login');
          },
          onLoginTap: () {
            Navigator.of(routeContext).pop('login');
          },
        ),
      ),
    );
    if (!mounted) return;
    if (nextAction == 'login') {
      await _openLogin();
      return;
    }
    await _refreshAuthStatus();
    if (!mounted) return;
    if (_isAuthenticated) {
      context.read<ProfileViewModel>().loadProfile();
      context.read<CartViewModel>().loadCart();
      setState(() => _currentIndex = 1);
    }
  }

  void _handleLoggedOut() {
    context.read<AuthViewModel>().clearUser();
    context.read<CartViewModel>().clearLocalCart();
    setState(() {
      _isAuthenticated = false;
      if (_currentIndex > 1) {
        _currentIndex = 1;
      }
    });
    widget.onLoggedOut?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Berhasil keluar dari akun.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final productVm = context.watch<ProductViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final cartVm = context.watch<CartViewModel>();
    final isAdmin =
        _isAuthenticated &&
        (profileVm.profile != null ? profileVm.isAdmin : authVm.isAdmin);
    final profileIndex = isAdmin ? 3 : 1;
    final safeIndex = (!isAdmin && _currentIndex > 1) ? 1 : _currentIndex;

    void openCart() {
      Navigator.of(context).pushNamed('/cart');
    }

    void addToCart(Product product, int quantity) {
      cartVm.addProduct(product, quantity: quantity);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            persist: false,
            duration: const Duration(seconds: 3),
            content: Text(
              '$quantity x ${product.name} ditambahkan ke keranjang.',
            ),
            action: SnackBarAction(
              label: 'Lihat',
              textColor: AppPalette.mint,
              onPressed: openCart,
            ),
          ),
        );
    }

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: IndexedStack(
        index: safeIndex,
        children: [
          HomeDashboardView(
            productViewModel: productVm,
            isAuthenticated: _isAuthenticated,
            onLoginTap: () => _openLogin(),
            onCartTap: openCart,
            onAddToCart: addToCart,
            cartCount: cartVm.totalQuantity,
            cartListenable: cartVm,
            cartCountBuilder: () => cartVm.totalQuantity,
            onProductTap: widget.onProductTap,
          ),
          if (isAdmin)
            ManageProductsView(
              productViewModel: productVm,
              profileViewModel: profileVm,
              authViewModel: authVm,
              isAuthenticated: _isAuthenticated,
              onBackTap: () => setState(() => _currentIndex = 0),
            ),
          if (isAdmin) ManageCategoriesView(tokenStorage: widget.tokenStorage),
          _isAuthenticated
              ? ProfileView(
                  profileViewModel: profileVm,
                  onPickAvatar: widget.onPickAvatar,
                  onLoggedOut: _handleLoggedOut,
                  onManageProductsTap: isAdmin
                      ? () => setState(() => _currentIndex = 1)
                      : null,
                  onManageCategoriesTap: isAdmin
                      ? () => setState(() => _currentIndex = 2)
                      : null,
                )
              : _GuestProfileView(
                  onLoginTap: () => _openLogin(),
                  onRegisterTap: _openRegister,
                ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppPalette.surface,
          border: Border(top: BorderSide(color: AppPalette.border)),
        ),
        child: NavigationBar(
          height: 66,
          backgroundColor: AppPalette.surface,
          indicatorColor: AppPalette.mint.withValues(alpha: 0.65),
          selectedIndex: safeIndex,
          onDestinationSelected: (index) async {
            setState(() => _currentIndex = index);
            if (index == profileIndex) {
              await _refreshAuthStatus();
              if (!mounted) return;
              if (_isAuthenticated &&
                  profileVm.profile == null &&
                  !profileVm.isLoading) {
                profileVm.loadProfile();
              }
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined, color: AppPalette.inkMuted),
              selectedIcon: Icon(Icons.home_rounded, color: AppPalette.ink),
              label: 'Home',
            ),
            if (isAdmin)
              const NavigationDestination(
                icon: Icon(
                  Icons.inventory_2_outlined,
                  color: AppPalette.inkMuted,
                ),
                selectedIcon: Icon(
                  Icons.inventory_2_rounded,
                  color: AppPalette.ink,
                ),
                label: 'Produk',
              ),
            if (isAdmin)
              const NavigationDestination(
                icon: Icon(Icons.category_outlined, color: AppPalette.inkMuted),
                selectedIcon: Icon(
                  Icons.category_rounded,
                  color: AppPalette.ink,
                ),
                label: 'Kategori',
              ),
            NavigationDestination(
              icon: const Icon(
                Icons.person_outline_rounded,
                color: AppPalette.inkMuted,
              ),
              selectedIcon: const Icon(
                Icons.person_rounded,
                color: AppPalette.ink,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestProfileView extends StatelessWidget {
  const _GuestProfileView({
    required this.onLoginTap,
    required this.onRegisterTap,
  });

  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        const Positioned.fill(child: LoginBackground()),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppPalette.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: AppPalette.mint.withValues(alpha: 0.65),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppPalette.border),
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 38,
                            color: AppPalette.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Masuk ke Akun Mola',
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppPalette.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Masuk untuk mengakses profil, memperbarui data diri, dan mengatur foto profilmu.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppPalette.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: onLoginTap,
                        child: const Text('Masuk'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: onRegisterTap,
                        child: const Text('Daftar Sekarang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
