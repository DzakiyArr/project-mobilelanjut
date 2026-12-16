import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/product.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/product_view_model.dart';
import '../view_models/profile_view_model.dart';
import 'product_form_view.dart';
import 'widgets/product_card.dart';

enum _ProductFilter { all, active, inactive, outOfStock }

/// Halaman pengelolaan produk yang hanya dapat diakses oleh role `admin`.
class ManageProductsView extends StatefulWidget {
  const ManageProductsView({
    super.key,
    this.productViewModel,
    this.profileViewModel,
    this.authViewModel,
    this.isAuthenticated,
    this.onBackTap,
    this.onPickImage,
  });

  final ProductViewModel? productViewModel;
  final ProfileViewModel? profileViewModel;
  final AuthViewModel? authViewModel;
  final bool? isAuthenticated;
  final VoidCallback? onBackTap;
  final ProductImagePicker? onPickImage;

  @override
  State<ManageProductsView> createState() => _ManageProductsViewState();
}

class _ManageProductsViewState extends State<ManageProductsView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _query = '';
  _ProductFilter _filter = _ProductFilter.all;

  ProductViewModel get _productVm =>
      widget.productViewModel ?? context.read<ProductViewModel>();

  ProfileViewModel get _profileVm =>
      widget.profileViewModel ?? context.read<ProfileViewModel>();

  AuthViewModel get _authVm =>
      widget.authViewModel ?? context.read<AuthViewModel>();

  bool _isAdminUser(ProfileViewModel profileVm, AuthViewModel authVm) {
    if (widget.isAuthenticated == false) return false;
    if (profileVm.profile != null) {
      return profileVm.isAdmin;
    }
    if (widget.isAuthenticated == true) {
      return authVm.isAdmin;
    }
    // Saat dibuka langsung via route tanpa info isAuthenticated eksplisit,
    // izinkan hanya jika ProfileViewModel atau AuthViewModel terverifikasi admin.
    return authVm.isAdmin;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isAdminUser(_profileVm, _authVm)) {
        _productVm.loadCategories();
        if (!_productVm.hasLoadedOnce && !_productVm.isLoading) {
          _productVm.loadProducts();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels > 0 &&
        position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - 16) {
      _productVm.loadMore();
    }
  }

  List<Product> _applyFilters(List<Product> source) {
    final normalizedQuery = _query.trim().toLowerCase();
    return source.where((product) {
      final matchesFilter = switch (_filter) {
        _ProductFilter.all => true,
        _ProductFilter.active => product.isActive,
        _ProductFilter.inactive => !product.isActive,
        _ProductFilter.outOfStock => !product.isInStock,
      };
      if (!matchesFilter) return false;

      if (normalizedQuery.isEmpty) return true;
      final name = product.name.toLowerCase();
      final sku = (product.sku ?? '').toLowerCase();
      final category = (product.category?.name ?? '').toLowerCase();
      return name.contains(normalizedQuery) ||
          sku.contains(normalizedQuery) ||
          category.contains(normalizedQuery);
    }).toList(growable: false);
  }

  Future<void> _openForm([Product? product]) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ProductFormView(
          productViewModel: _productVm,
          initialProduct: product,
          onPickImage: widget.onPickImage,
        ),
      ),
    );
    if (!mounted || message == null || message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Hapus Produk?'),
        content: Text(
          'Produk "${product.name}" akan dihapus dari daftar katalog.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppPalette.inkMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.errorInk,
              foregroundColor: Colors.white,
              minimumSize: const Size(96, 40),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final res = await _productVm.deleteProduct(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(res.message)));
  }

  Future<void> _toggleActive(Product product) async {
    final res = await _productVm.toggleProductActive(product.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(res.message)));
  }

  @override
  Widget build(BuildContext context) {
    final profileVm = _profileVm;
    final authVm = _authVm;
    final productVm = _productVm;

    return ListenableBuilder(
      listenable: Listenable.merge([profileVm, authVm, productVm]),
      builder: (context, _) {
        if (profileVm.profile == null && profileVm.isLoading) {
          return const Scaffold(
            backgroundColor: AppPalette.canvas,
            body: Center(
              child: CircularProgressIndicator(color: AppPalette.ink),
            ),
          );
        }

        final isAdmin = _isAdminUser(profileVm, authVm);
        if (!isAdmin) {
          return _AdminAccessDeniedView(
            onBackTap: widget.onBackTap ??
                (Navigator.of(context).canPop()
                    ? () => Navigator.of(context).pop()
                    : null),
          );
        }

        final filtered = _applyFilters(productVm.products);

        return Scaffold(
          backgroundColor: AppPalette.canvas,
          body: SafeArea(
            child: RefreshIndicator(
              color: AppPalette.ink,
              backgroundColor: AppPalette.mint,
              onRefresh: () => productVm.loadProducts(showLoading: false),
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _AdminHeader(
                                canPop: Navigator.of(context).canPop(),
                                onBack: () => Navigator.of(context).maybePop(),
                                onAddTap: () => _openForm(),
                              ),
                              if (productVm.isSaving) ...[
                                const SizedBox(height: 10),
                                const LinearProgressIndicator(
                                  minHeight: 2.5,
                                  color: AppPalette.ink,
                                  backgroundColor: AppPalette.mint,
                                ),
                              ],
                              const SizedBox(height: 16),
                              _StatsRow(
                                totalCount: productVm.totalProducts,
                                activeCount: productVm.activeProductCount,
                                outOfStockCount: productVm.outOfStockCount,
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _searchController,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                                decoration: InputDecoration(
                                  hintText: 'Cari nama, SKU, atau kategori...',
                                  hintStyle: const TextStyle(
                                    color: AppPalette.inkMuted,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: AppPalette.inkMuted,
                                  ),
                                  suffixIcon: _query.isNotEmpty
                                      ? IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _query = '');
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            color: AppPalette.inkMuted,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _FilterStrip(
                                selected: _filter,
                                onSelect: (f) => setState(() => _filter = f),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (productVm.isLoading && productVm.products.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(color: AppPalette.ink),
                      ),
                    )
                  else if (productVm.errorMessage != null &&
                      productVm.products.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 28),
                        child: _ErrorCard(
                          message: productVm.errorMessage!,
                          onRetry: () => productVm.loadProducts(),
                        ),
                      ),
                    )
                  else if (filtered.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 28),
                        child: _EmptyManageState(
                          hasSearchOrFilter:
                              _query.isNotEmpty || _filter != _ProductFilter.all,
                          onAddTap: () => _openForm(),
                          onResetFilter: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                              _filter = _ProductFilter.all;
                            });
                          },
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                      sliver: SliverList.separated(
                        itemCount: filtered.length + (productVm.isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index >= filtered.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppPalette.ink,
                                ),
                              ),
                            );
                          }
                          final product = filtered[index];
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: _AdminProductCard(
                                product: product,
                                onEdit: () => _openForm(product),
                                onDelete: () => _confirmDelete(product),
                                onToggleActive: () => _toggleActive(product),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdminAccessDeniedView extends StatelessWidget {
  const _AdminAccessDeniedView({this.onBackTap});

  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppPalette.errorBg,
                        border: Border.all(
                          color: AppPalette.errorInk.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 34,
                        color: AppPalette.errorInk,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Akses Ditolak',
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Halaman pengelolaan produk hanya dapat diakses oleh pengguna dengan role Admin.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppPalette.inkMuted,
                      ),
                    ),
                    if (onBackTap != null) ...[
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: onBackTap,
                        child: const Text('Kembali'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  const _AdminHeader({
    required this.canPop,
    required this.onBack,
    required this.onAddTap,
  });

  final bool canPop;
  final VoidCallback onBack;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        if (canPop) ...[
          IconButton(
            onPressed: onBack,
            tooltip: 'Kembali',
            style: IconButton.styleFrom(
              backgroundColor: AppPalette.surface,
              foregroundColor: AppPalette.ink,
              side: const BorderSide(color: AppPalette.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Kelola Produk',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppPalette.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.mint,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Text(
                      'Admin',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppPalette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'Tambah, ubah, atau hapus katalog produk',
                style: textTheme.bodySmall?.copyWith(
                  color: AppPalette.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: onAddTap,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 42),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Tambah'),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.totalCount,
    required this.activeCount,
    required this.outOfStockCount,
  });

  final int totalCount;
  final int activeCount;
  final int outOfStockCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Total Produk',
            value: '$totalCount',
            highlightColor: AppPalette.mint.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Aktif',
            value: '$activeCount',
            highlightColor: AppPalette.surface,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Stok Habis',
            value: '$outOfStockCount',
            highlightColor: outOfStockCount > 0
                ? AppPalette.errorBg
                : AppPalette.surface,
            valueColor:
                outOfStockCount > 0 ? AppPalette.errorInk : AppPalette.ink,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.highlightColor,
    this.valueColor = AppPalette.ink,
  });

  final String label;
  final String value;
  final Color highlightColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: highlightColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.selected,
    required this.onSelect,
  });

  final _ProductFilter selected;
  final ValueChanged<_ProductFilter> onSelect;

  static const _options = <(_ProductFilter, String)>[
    (_ProductFilter.all, 'Semua'),
    (_ProductFilter.active, 'Aktif'),
    (_ProductFilter.inactive, 'Nonaktif'),
    (_ProductFilter.outOfStock, 'Stok Habis'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (filter, label) = _options[index];
          final isSelected = selected == filter;
          return GestureDetector(
            onTap: () => onSelect(filter),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppPalette.ink : AppPalette.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppPalette.ink : AppPalette.border,
                ),
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected ? AppPalette.mint : AppPalette.ink,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdminProductCard extends StatelessWidget {
  const _AdminProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleActive,
  });

  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryName = product.category?.name.trim() ?? '';
    final sku = product.sku?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            height: 72,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ProductThumbnail(
                product: product,
                iconCircleSize: 36,
                iconSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: onToggleActive,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: product.isActive
                              ? AppPalette.mint.withValues(alpha: 0.7)
                              : AppPalette.canvas,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Text(
                          product.isActive ? 'Aktif' : 'Nonaktif',
                          style: textTheme.labelSmall?.copyWith(
                            color: product.isActive
                                ? AppPalette.ink
                                : AppPalette.inkMuted,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (categoryName.isNotEmpty || sku.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (categoryName.isNotEmpty) categoryName,
                      if (sku.isNotEmpty) 'SKU: $sku',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppPalette.inkMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.formattedPrice,
                            style: textTheme.titleSmall?.copyWith(
                              color: AppPalette.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.isInStock
                                ? 'Stok ${product.stock}'
                                : 'Stok habis',
                            style: textTheme.labelSmall?.copyWith(
                              color: product.isInStock
                                  ? AppPalette.inkMuted
                                  : AppPalette.errorInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onEdit,
                      tooltip: 'Edit produk',
                      style: IconButton.styleFrom(
                        backgroundColor: AppPalette.canvas,
                        foregroundColor: AppPalette.ink,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Hapus produk',
                      style: IconButton.styleFrom(
                        backgroundColor: AppPalette.errorBg,
                        foregroundColor: AppPalette.errorInk,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppPalette.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyManageState extends StatelessWidget {
  const _EmptyManageState({
    required this.hasSearchOrFilter,
    required this.onAddTap,
    required this.onResetFilter,
  });

  final bool hasSearchOrFilter;
  final VoidCallback onAddTap;
  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: AppPalette.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppPalette.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppPalette.mint.withValues(alpha: 0.5),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    size: 32,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  hasSearchOrFilter
                      ? 'Produk Tidak Ditemukan'
                      : 'Belum Ada Produk',
                  style: textTheme.titleMedium?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasSearchOrFilter
                      ? 'Coba ubah kata kunci pencarian atau filter status.'
                      : 'Tambahkan produk pertama untuk mulai mengelola katalog.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppPalette.inkMuted,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: hasSearchOrFilter ? onResetFilter : onAddTap,
                  child: Text(
                    hasSearchOrFilter ? 'Reset Filter' : 'Tambah Produk',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
