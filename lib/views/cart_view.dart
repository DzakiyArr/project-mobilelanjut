import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../main.dart';
import '../models/cart_item.dart';
import '../view_models/cart_view_model.dart';
import 'widgets/product_card.dart';

class CartView extends StatelessWidget {
  const CartView({
    super.key,
    this.cartViewModel,
    this.onCheckout,
    this.onShopTap,
  });

  final CartViewModel? cartViewModel;
  final void Function(List<CartItem> selectedItems, double totalPrice)?
      onCheckout;
  final VoidCallback? onShopTap;

  void _showUndoSnackBar(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: const Duration(seconds: 4),
          content: Text(message),
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: AppPalette.mint,
            onPressed: onUndo,
          ),
        ),
      );
  }

  void _handleIncrement(BuildContext context, CartViewModel vm, CartItem item) {
    final ok = vm.incrementQuantity(item.id);
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Maksimal stok tersedia ${item.product.stock}.'),
          ),
        );
    }
  }

  void _handleDecrement(BuildContext context, CartViewModel vm, CartItem item) {
    final index = vm.items.indexWhere((e) => e.id == item.id);
    final removed = vm.decrementQuantity(item.id);
    if (removed != null && index != -1) {
      _showUndoSnackBar(
        context,
        message: '${removed.product.name} dihapus dari keranjang.',
        onUndo: () => vm.restoreItem(index, removed),
      );
    }
  }

  void _handleDelete(BuildContext context, CartViewModel vm, CartItem item) {
    final removed = vm.removeItem(item.id);
    if (removed == null) return;
    _showUndoSnackBar(
      context,
      message: '${removed.item.product.name} dihapus dari keranjang.',
      onUndo: () => vm.restoreItem(removed.index, removed.item),
    );
  }

  void _handleDeleteSelected(BuildContext context, CartViewModel vm) {
    final count = vm.selectedItems.length;
    if (count == 0) return;
    final snapshot = vm.removeSelected();
    _showUndoSnackBar(
      context,
      message: '$count produk dihapus dari keranjang.',
      onUndo: () => vm.restoreAll(snapshot),
    );
  }

  void _handleCheckout(BuildContext context, CartViewModel vm) {
    final selected = vm.selectedItems;
    if (selected.isEmpty) return;

    final total = vm.selectedTotalPrice;
    if (onCheckout != null) {
      onCheckout!(selected, total);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Checkout ${vm.selectedQuantity} barang (${vm.formattedSelectedTotal}) — segera hadir.',
          ),
        ),
      );
  }

  void _handleShopTap(BuildContext context) {
    if (onShopTap != null) {
      onShopTap!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = cartViewModel ?? context.read<CartViewModel>();
    final canPop = Navigator.of(context).canPop();

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final items = vm.items;

        return Scaffold(
          backgroundColor: AppPalette.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _CartHeader(
                  itemCount: items.length,
                  canPop: canPop,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                if (vm.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Material(
                      color: AppPalette.errorBg,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 18,
                              color: AppPalette.errorInk,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                vm.errorMessage!,
                                style: const TextStyle(
                                  color: AppPalette.errorInk,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: vm.clearError,
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: AppPalette.errorInk,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: vm.isLoading && items.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : items.isEmpty
                          ? _EmptyCartView(
                              onShopTap: () => _handleShopTap(context),
                            )
                          : Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 480),
                                child: RefreshIndicator(
                                  onRefresh: vm.loadCart,
                                  child: ListView(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      4,
                                      20,
                                      24,
                                    ),
                                    children: [
                                      _SelectAllBar(
                                        allSelected: vm.allSelected,
                                        selectedCount: vm.selectedItems.length,
                                        totalItems: items.length,
                                        onToggleAll: (val) =>
                                            vm.toggleAll(val ?? false),
                                        onRemoveSelected: () =>
                                            _handleDeleteSelected(context, vm),
                                      ),
                                      const SizedBox(height: 14),
                                for (var i = 0; i < items.length; i++) ...[
                                  _CartItemCard(
                                    item: items[i],
                                    onToggle: (val) => vm.toggleItem(
                                      items[i].id,
                                      val ?? false,
                                    ),
                                    onIncrement: () =>
                                        _handleIncrement(context, vm, items[i]),
                                    onDecrement: () =>
                                        _handleDecrement(context, vm, items[i]),
                                    onDelete: () =>
                                        _handleDelete(context, vm, items[i]),
                                  ),
                                  if (i < items.length - 1)
                                    const SizedBox(height: 12),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                ),
                if (items.isNotEmpty)
                  _CheckoutBar(
                    selectedQuantity: vm.selectedQuantity,
                    formattedTotal: vm.formattedSelectedTotal,
                    onCheckout: vm.selectedItems.isEmpty
                        ? null
                        : () => _handleCheckout(context, vm),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CartHeader extends StatelessWidget {
  const _CartHeader({
    required this.itemCount,
    required this.canPop,
    required this.onBack,
  });

  final int itemCount;
  final bool canPop;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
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
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  'Keranjang Saya',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppPalette.ink,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.mint.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Text(
                  '$itemCount produk',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectAllBar extends StatelessWidget {
  const _SelectAllBar({
    required this.allSelected,
    required this.selectedCount,
    required this.totalItems,
    required this.onToggleAll,
    required this.onRemoveSelected,
  });

  final bool allSelected;
  final int selectedCount;
  final int totalItems;
  final ValueChanged<bool?> onToggleAll;
  final VoidCallback onRemoveSelected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          Checkbox(
            value: allSelected,
            onChanged: onToggleAll,
            activeColor: AppPalette.ink,
            checkColor: AppPalette.mint,
            side: const BorderSide(color: AppPalette.inkMuted, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onToggleAll(!allSelected),
              child: Text(
                'Pilih Semua ($selectedCount/$totalItems)',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (selectedCount > 0)
            TextButton(
              onPressed: onRemoveSelected,
              style: TextButton.styleFrom(
                foregroundColor: AppPalette.errorInk,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Hapus',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onToggle,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
  });

  final CartItem item;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryName = item.product.category?.name.trim() ?? '';

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isSelected ? AppPalette.ink : AppPalette.border,
          width: item.isSelected ? 1.2 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: item.isSelected,
            onChanged: onToggle,
            activeColor: AppPalette.ink,
            checkColor: AppPalette.mint,
            side: const BorderSide(color: AppPalette.inkMuted, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          SizedBox(
            width: 76,
            height: 76,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ProductThumbnail(
                product: item.product,
                iconCircleSize: 38,
                iconSize: 20,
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
                        item.product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Hapus item',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: AppPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
                if (categoryName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.canvas,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      categoryName,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppPalette.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        item.formattedSubtotal,
                        style: textTheme.titleSmall?.copyWith(
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _QuantityStepper(
                      quantity: item.quantity,
                      canIncrement: item.quantity < item.product.stock,
                      onDecrement: onDecrement,
                      onIncrement: onIncrement,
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

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove_rounded,
            tooltip: 'Kurangi jumlah',
            onTap: onDecrement,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$quantity',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            tooltip: 'Tambah jumlah',
            onTap: canIncrement ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            icon,
            size: 16,
            color: onTap != null
                ? AppPalette.ink
                : AppPalette.inkMuted.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({
    required this.selectedQuantity,
    required this.formattedTotal,
    this.onCheckout,
  });

  final int selectedQuantity;
  final String formattedTotal;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        border: const Border(top: BorderSide(color: AppPalette.border)),
        boxShadow: [
          BoxShadow(
            color: AppPalette.ink.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Total ($selectedQuantity barang)',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppPalette.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedTotal,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 158,
                  child: ElevatedButton(
                    onPressed: onCheckout,
                    child: Text(
                      selectedQuantity > 0
                          ? 'Checkout ($selectedQuantity)'
                          : 'Checkout',
                    ),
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

class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView({required this.onShopTap});

  final VoidCallback onShopTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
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
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppPalette.mint.withValues(alpha: 0.5),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: const Icon(
                    Icons.shopping_cart_outlined,
                    size: 36,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Keranjang Masih Kosong',
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tambahkan produk pilihanmu ke keranjang untuk mulai berbelanja.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppPalette.inkMuted,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onShopTap,
                  child: const Text('Mulai Belanja'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
