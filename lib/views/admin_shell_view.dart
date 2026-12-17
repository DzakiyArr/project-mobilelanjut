
import 'package:material_ui/material_ui.dart';
import '../repositories/profile_repository.dart';
import '../view_models/profile_view_model.dart';
import '../main.dart';
import 'manage_products_view.dart';
import 'manage_categories_view.dart';
import 'profile_view.dart';

class AdminShellView extends StatefulWidget {
  const AdminShellView({
    super.key,
    required this.tokenStorage,
    required this.profileViewModel,
    this.onPickAvatar,
    this.onLoggedOut,
  });

  final TokenStorage tokenStorage;
  final ProfileViewModel profileViewModel;
  final AvatarFilePicker? onPickAvatar;
  final VoidCallback? onLoggedOut;

  @override
  State<AdminShellView> createState() => _AdminShellViewState();
}

class _AdminShellViewState extends State<AdminShellView> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const ManageProductsView(),

      ManageCategoriesView(
        tokenStorage: widget.tokenStorage,
      ),

      ProfileView(
        profileViewModel: widget.profileViewModel,
        onPickAvatar: widget.onPickAvatar,
        onLoggedOut: widget.onLoggedOut,
      ),
    ];

    return Scaffold(
      backgroundColor: AppPalette.canvas,

      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: AppPalette.surface,
        indicatorColor: AppPalette.mint,

        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Produk',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category_rounded),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
