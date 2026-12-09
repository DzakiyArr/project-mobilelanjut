import 'dart:async';

import 'package:flutter/material.dart';

import '../main.dart';
import '../models/product.dart';
import '../view_models/product_view_model.dart';
import 'widgets/product_card.dart';

/// Main product catalog dashboard (`GET /products`) with search, category &
/// price filters, and infinite-scroll pagination (10 products per page).
class HomeDashboardView extends StatefulWidget {
  const HomeDashboardView({
    super.key,
    required this.productViewModel,
    required this.isAuthenticated,
    this.onLoginTap,
    this.onCartTap,
    this.onProductTap,
  });

  final ProductViewModel productViewModel;
  final bool isAuthenticated;
  final VoidCallback? onLoginTap;
  final VoidCallback? onCartTap;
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
    _searchController.text = widget.productViewModel.filter.search;
    if (!widget.productViewModel.hasLoadedOnce &&
        !widget.productViewModel.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.productViewModel.loadProducts();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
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

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        widget.productViewModel.applySearch(value);
      }
    });
  }

  void _submitSearch(String value) {
    _searchDebounce?.cancel();
    widget.productViewModel.applySearch(value);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    widget.productViewModel.applySearch('');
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
    widget.onProductTap?.call(product);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.productViewModel,
      builder: (context, _) {
        final vm = widget.productViewModel;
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
                          onSubmitted: _submitSearch,
                          onClear: _clearSearch,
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
                          selectedCategoryId: vm.filter.categoryId,
                          onCategoryTap: (id) {
                            if (id == null) {
                              vm.applyFilters(
                                categoryId: null,
                                updateCategory: true,
                              );
                            } else {
                              vm.applyCategory(id);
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
                            const Spacer(),
                            if (vm.filter.hasActiveFilters)
                              TextButton(
                                onPressed: () {
                                  _searchDebounce?.cancel();
                                  _searchController.clear();
                                  vm.clearFilters();
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Reset Filter',
                                  style: TextStyle(
                                    color: AppPalette.inkMuted,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (vm.filter.hasActiveFilters) ...[
                          const SizedBox(height: 8),
                          _ActiveFilterChips(
                            filter: vm.filter,
                            onClearSearch: _clearSearch,
                            onClearCategory: () => vm.applyFilters(
                              categoryId: null,
                              updateCategory: true,
                            ),
                            onClearPrice: () => vm.applyFilters(
                              minPrice: null,
                              maxPrice: null,
                              updatePrice: true,
                            ),
                          ),
                        ],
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
                    child: _EmptyProductsState(
                      hasFilters: vm.filter.hasActiveFilters,
                      onReset: () {
                        _searchDebounce?.cancel();
                        _searchController.clear();
                        vm.clearFilters();
                      },
                    ),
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
  });

  final bool isAuthenticated;
  final VoidCallback? onLoginTap;
  final VoidCallback onCartTap;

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
          child: IconButton(
            onPressed: onCartTap,
            tooltip: 'Keranjang',
            icon: const Icon(
              Icons.shopping_cart_outlined,
              color: AppPalette.ink,
              size: 21,
            ),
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
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        hintText: 'Cari produk...',
        hintStyle: const TextStyle(color: AppPalette.inkMuted),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppPalette.inkMuted,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                onPressed: onClear,
                tooltip: 'Hapus pencarian',
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppPalette.inkMuted,
                ),
              )
            : null,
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
          borderSide: const BorderSide(color: AppPalette.ink, width: 1.4),
        ),
      ),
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
    required this.selectedCategoryId,
    required this.onCategoryTap,
  });

  final int? selectedCategoryId;
  final ValueChanged<int?> onCategoryTap;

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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kDashboardCategories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = kDashboardCategories[index];
          final selected = selectedCategoryId == item.id;
          return GestureDetector(
            onTap: () => onCategoryTap(item.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 78,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppPalette.ink : AppPalette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? AppPalette.ink : AppPalette.border,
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
                      color: selected ? AppPalette.mint : AppPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? AppPalette.mint : AppPalette.ink,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActiveFilterChips extends StatelessWidget {
  const _ActiveFilterChips({
    required this.filter,
    required this.onClearSearch,
    required this.onClearCategory,
    required this.onClearPrice,
  });

  final ProductFilter filter;
  final VoidCallback onClearSearch;
  final VoidCallback onClearCategory;
  final VoidCallback onClearPrice;

  String _categoryLabel(int id) {
    for (final item in kDashboardCategories) {
      if (item.id == id) return item.label;
    }
    return 'Kategori $id';
  }

  String _priceLabel() {
    final min = filter.minPrice;
    final max = filter.maxPrice;
    if (min != null && max != null) {
      return '${Product.formatRupiah(min)} - ${Product.formatRupiah(max)}';
    }
    if (min != null) return 'Min ${Product.formatRupiah(min)}';
    if (max != null) return 'Max ${Product.formatRupiah(max)}';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (filter.search.trim().isNotEmpty)
          InputChip(
            label: Text('Cari: "${filter.search.trim()}"'),
            onDeleted: onClearSearch,
            backgroundColor: AppPalette.mint.withValues(alpha: 0.45),
            side: const BorderSide(color: AppPalette.border),
          ),
        if (filter.categoryId != null)
          InputChip(
            label: Text(_categoryLabel(filter.categoryId!)),
            onDeleted: onClearCategory,
            backgroundColor: AppPalette.mint.withValues(alpha: 0.45),
            side: const BorderSide(color: AppPalette.border),
          ),
        if (filter.hasPriceFilter)
          InputChip(
            label: Text(_priceLabel()),
            onDeleted: onClearPrice,
            backgroundColor: AppPalette.mint.withValues(alpha: 0.45),
            side: const BorderSide(color: AppPalette.border),
          ),
      ],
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
  const _EmptyProductsState({
    required this.hasFilters,
    required this.onReset,
  });

  final bool hasFilters;
  final VoidCallback onReset;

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
              hasFilters
                  ? 'Tidak ada produk yang cocok dengan filter.'
                  : 'Belum ada produk tersedia.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppPalette.inkMuted,
                  ),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onReset,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(150, 42),
                ),
                child: const Text('Reset Filter'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
