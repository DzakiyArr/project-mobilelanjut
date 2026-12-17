import 'package:material_ui/material_ui.dart';
import '../main.dart';

class ProductDescriptionView extends StatelessWidget {
  const ProductDescriptionView({super.key, required this.productName, required this.description});

  final String productName;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppPalette.canvas,

      appBar: AppBar(
        backgroundColor: AppPalette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
          icon: const Icon(
            Icons.arrow_back_rounded, 
            color: AppPalette.ink,
          ),
        ),
        title: Text(
          'Deskripsi Produk',
          style: textTheme.titleMedium?.copyWith(
            color: AppPalette.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 600,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  productName,
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16.0),
                Text(
                  'Deskripsi:',
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppPalette.inkMuted,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8.0),

                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: Text(
                    description,
                    textAlign: TextAlign.justify,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppPalette.ink,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            )
          ),
        ),
      ),
    );
  }
}