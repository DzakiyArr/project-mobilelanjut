import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../main.dart';
import '../models/product.dart';
import '../view_models/product_view_model.dart';
import 'widgets/cart_badge_icon.dart';
import 'widgets/product_card.dart';
import 'product_detail_view.dart';

class HomeDashboardView extends StatefulWidget {
  const HomeDashboardView({
    super.key,
    required this.productViewModel,
    required this.isAuthenticated,
    this.onLoginTap,
    this.onCartTap,
    this.onAddToCart,
    this.cartCount = 0,
    this.cartListenable,
    this.cartCountBuilder,
    this.onProductTap,
  });

  final ProductViewModel productViewModel;
  final bool isAuthenticated;
  final VoidCallback? onLoginTap;
  final VoidCallback? onCartTap;
  final void Function(Product product, int quantity)? onAddToCart;
  final int cartCount;
  final Listenable? cartListenable;
  final int Function()? cartCountBuilder;
  final ValueChanged<Product>? onProductTap;

  @override
  State<HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<HomeDashboardView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _allProductsKey = GlobalKey();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.productViewModel.loadCategories();
      if (!widget.productViewModel.hasLoadedOnce &&
          !widget.productViewModel.isLoading) {
        widget.productViewModel.loadProducts();
      }
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 500),
      () => _performSearch(value),
    );
  }

  void _submitSearch() {
    _searchDebounce?.cancel();
    FocusScope.of(context).unfocus();
    _performSearch(_searchController.text);
  }

  void _performSearch(String value) {
    if (!mounted) return;
    widget.productViewModel.loadProducts(search: value);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels > 0 &&
        position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - 16) {
      widget.productViewModel.loadMore();
    }
  }

  void _scrollToAllProducts() {
    final targetContext = _allProductsKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _handleProductTap(Product product) {
    if (widget.onProductTap != null) {
      widget.onProductTap!(product);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailView(
          product: product,
          onFetchDetail: widget.productViewModel.getProductDetail,
          onAddToCart: widget.onAddToCart,
          onCartTap: widget.onCartTap,
          cartListenable: widget.cartListenable,
          cartCountBuilder: widget.cartCountBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.productViewModel,
      builder: (context, _) {
        final vm = widget.productViewModel;
        final categoryOptions = <DashboardCategoryOption>[
          const DashboardCategoryOption(id: null, label: 'Semua'),
          ...vm.categories.map(
            (category) => DashboardCategoryOption(
              id: category.id,
              label: category.name,
            ),
          ),
        ];
        final width = MediaQuery.sizeOf(context).width;
        final crossAxisCount = width >= 600 ? 3 : 2;
        final aspectRatio = width >= 600 ? 0.72 : 0.68;

        return SafeArea(
          child: RefreshIndicator(
            color: AppPalette.ink,
            backgroundColor: AppPalette.mint,
            onRefresh: () => vm.loadProducts(showLoading: false),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TopHeader(
                          isAuthenticated: widget.isAuthenticated,
                          onLoginTap: widget.onLoginTap,
                          cartCount: widget.cartCount,
                          onCartTap: widget.onCartTap ??
                              () {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Fitur keranjang segera hadir.',
                                      ),
                                    ),
                                  );
                              },
                        ),
                        const SizedBox(height: 14),
                        _SearchBar(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          onSearch: _submitSearch,
                        ),
                        const SizedBox(height: 16),
                        _PromoBanner(onShopNowTap: _scrollToAllProducts),
                        const SizedBox(height: 20),
                        Text(
                          'Categories',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppPalette.ink,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _CategoriesStrip(
                          categories: categoryOptions,
                          selectedCategoryId: vm.selectedCategoryId,
                          onSelected: (categoryId) {
                            vm.selectCategory(categoryId);
                            if (_scrollController.hasClients) {
                              _scrollController.jumpTo(0);
                            }
                          },
                        ),
                        const SizedBox(height: 22),
                        Row(
                          key: _allProductsKey,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'All Produk',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (vm.hasLoadedOnce)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppPalette.mint.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${vm.products.length} / ${vm.totalProducts} produk',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppPalette.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (vm.isLoading && vm.products.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(color: AppPalette.ink),
                      ),
                    ),
                  )
                else if (vm.errorMessage != null && vm.products.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _ErrorState(
                      message: vm.errorMessage!,
                      onRetry: () => vm.loadProducts(),
                    ),
                  )
                else if (vm.products.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyProductsState(query: vm.searchQuery),
                  )
                else ...[
                  if (vm.isLoading)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(18, 0, 18, 10),
                      sliver: SliverToBoxAdapter(
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          color: AppPalette.ink,
                          backgroundColor: AppPalette.mint,
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: aspectRatio,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = vm.products[index];
                          return ProductCard(
                            product: product,
                            onTap: () => _handleProductTap(product),
                          );
                        },
                        childCount: vm.products.length,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _PaginationFooter(
                      isLoadingMore: vm.isLoadingMore,
                      hasMore: vm.hasMore,
                      error: vm.loadMoreError,
                      totalDisplayed: vm.products.length,
                      totalProducts: vm.totalProducts,
                      currentPage: vm.pagination?.currentPage ?? 1,
                      lastPage: vm.pagination?.lastPage ?? 1,
                      onLoadMore: vm.loadMore,
                      onRetry: vm.loadMore,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({
    required this.isAuthenticated,
    this.onLoginTap,
    required this.onCartTap,
    this.cartCount = 0,
  });

  final bool isAuthenticated;
  final VoidCallback? onLoginTap;
  final VoidCallback onCartTap;
  final int cartCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Text(
          'Mola Mart',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppPalette.ink,
            letterSpacing: -0.4,
          ),
        ),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppPalette.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppPalette.border),
          ),
          child: CartBadgeIcon(
            onPressed: onCartTap,
            count: cartCount,
            size: 21,
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onSearch,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            onSubmitted: (_) => onSearch(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari produk...',
              hintStyle: const TextStyle(color: AppPalette.inkMuted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppPalette.inkMuted,
              ),
              filled: true,
              fillColor: AppPalette.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: AppPalette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: AppPalette.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(color: AppPalette.border),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: onSearch,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(72, 52),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: const Text('Cari'),
        ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onShopNowTap});

  final VoidCallback onShopNowTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Color(0xFF0D7D99),
            Color(0xFF28B0BF),
            Color(0xFF72EFE4),
          ],
          stops: [0.0, 0.58, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D7D99).withValues(alpha: 0.2),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Promo Mola Mart',
                  style: textTheme.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '30% OFF',
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Pilihan produk terbaik setiap hari',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: onShopNowTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppPalette.ink,
                    foregroundColor: AppPalette.mint,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Belanja Sekarang',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
        ],
      ),
    );
  }
}


class _CategoriesStrip extends StatelessWidget {
  const _CategoriesStrip({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  final List<DashboardCategoryOption> categories;
  final int? selectedCategoryId;
  final ValueChanged<int?> onSelected;

  IconData _iconFor(int? id) => switch (id) {
        null => Icons.grid_view_rounded,
        1 => Icons.devices_other_rounded,
        2 => Icons.checkroom_rounded,
        3 => Icons.chair_outlined,
        4 => Icons.watch_outlined,
        5 => Icons.sports_soccer_outlined,
        6 => Icons.light_outlined,
        _ => Icons.category_outlined,
      };

  Widget _buildCategoryCard(
    BuildContext context,
    DashboardCategoryOption item,
  ) {
    final selected = item.id == selectedCategoryId;

    return Tooltip(
      message: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(item.id),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? AppPalette.ink
                  : AppPalette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? AppPalette.ink
                    : AppPalette.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppPalette.mint.withValues(alpha: 0.2)
                        : AppPalette.canvas,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _iconFor(item.id),
                    size: 20,
                    color: selected
                        ? AppPalette.mint
                        : AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.label,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: selected
                        ? AppPalette.mint
                        : AppPalette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const double cardMinWidth = 78;
    const double gap = 10;

    return LayoutBuilder(
      builder: (context, constraints) {
        final gaps = categories.isEmpty
            ? 0
            : categories.length - 1;

        final requiredWidth =
            categories.length * cardMinWidth +
            gaps * gap;

        final canExpand =
            categories.length > 1 &&
            constraints.maxWidth >= requiredWidth;

        return SizedBox(
          height: 100,
          child: canExpand

              ? Row(
                  children: [
                    for (int i = 0;
                        i < categories.length;
                        i++) ...[
                      if (i > 0)
                        const SizedBox(width: gap),

                      Expanded(
                        child: _buildCategoryCard(
                          context,
                          categories[i],
                        ),
                      ),
                    ],
                  ],
                )

              : ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: gap),
                  itemBuilder: (context, index) {
                    return SizedBox(
                      width: cardMinWidth,
                      child: _buildCategoryCard(
                        context,
                        categories[index],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.isLoadingMore,
    required this.hasMore,
    required this.error,
    required this.totalDisplayed,
    required this.totalProducts,
    required this.currentPage,
    required this.lastPage,
    required this.onLoadMore,
    required this.onRetry,
  });

  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final int totalDisplayed;
  final int totalProducts;
  final int currentPage;
  final int lastPage;
  final VoidCallback onLoadMore;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppPalette.ink,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Memuat halaman ${currentPage + 1}...',
                style: const TextStyle(
                  color: AppPalette.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Column(
          children: [
            Text(
              error!,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppPalette.errorInk),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(140, 40),
              ),
              child: const Text('Muat Lagi'),
            ),
          ],
        ),
      );
    }

    if (hasMore) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          children: [
            Text(
              'Menampilkan $totalDisplayed dari $totalProducts produk (Halaman $currentPage/$lastPage)',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: AppPalette.inkMuted),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onLoadMore,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(210, 42),
              ),
              icon: const Icon(Icons.expand_more_rounded, size: 18),
              label: const Text('Muat Produk Berikutnya'),
            ),
          ],
        ),
      );
    }

    if (totalDisplayed > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Semua $totalDisplayed produk sudah ditampilkan (Hal. $currentPage/$lastPage)',
            style: textTheme.bodySmall?.copyWith(color: AppPalette.inkMuted),
          ),
        ),
      );
    }

    return const SizedBox(height: 24);
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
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
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 36,
                color: AppPalette.inkMuted,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(150, 44),
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyProductsState extends StatelessWidget {
  const _EmptyProductsState({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 42,
              color: AppPalette.inkMuted,
            ),
            const SizedBox(height: 10),
            Text(
              query.isEmpty
                  ? 'Belum ada produk tersedia.'
                  : 'Produk "$query" tidak ditemukan.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppPalette.inkMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
