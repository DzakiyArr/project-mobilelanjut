import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../main.dart';
import '../models/category_model.dart';
import '../repositories/profile_repository.dart' show TokenStorage;
import '../services/category_service.dart';

class ManageCategoriesView extends StatefulWidget {
  final TokenStorage tokenStorage;

  const ManageCategoriesView({super.key, required this.tokenStorage});

  @override
  State<ManageCategoriesView> createState() => _ManageCategoriesViewState();
}

class _ManageCategoriesViewState extends State<ManageCategoriesView> {
  static const _cacheKey = 'mola_inactive_categories_cache';

  List<CategoryModel> kategoriList = [];
  List<CategoryModel> _inactiveCache = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ambilDataKategori();
    });
  }

  CategoryService get _service {
    try {
      return CategoryService(apiClient: context.read<ApiClient>());
    } catch (_) {
      return CategoryService();
    }
  }

  String _pesanError(Object error) {
    if (error is ApiException) {
      if (error.fieldErrors.isNotEmpty) return error.fieldErrors.values.first;
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> ambilDataKategori() async {
    if (!isLoading && mounted) setState(() => isLoading = true);
    try {
      await _bacaCacheNonaktif();
      final token = await widget.tokenStorage.readToken();
      final list = await _service.getCategories(token: token);
      if (!mounted) return;

      // Hapus dari cache jika kategori sudah aktif kembali di server
      final activeIds = list.map((c) => c.id).toSet();
      _inactiveCache.removeWhere((c) => activeIds.contains(c.id));
      await _simpanCacheNonaktif();

      setState(() => kategoriList = [..._inactiveCache, ...list]);
    } catch (e) {
      tampilPesan(_pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _jalankanDenganToken(
    Future<void> Function(String token) aksi,
    String pesanSukses,
  ) async {
    final token = await widget.tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      tampilPesan('Silakan login terlebih dahulu.', error: true);
      return;
    }
    try {
      await aksi(token);
      await _simpanCacheNonaktif();
      tampilPesan(pesanSukses);
      await ambilDataKategori();
    } catch (e) {
      tampilPesan(_pesanError(e), error: true);
    }
  }

  void _updateCacheNonaktif(CategoryModel kategori) {
    _inactiveCache.removeWhere((c) => c.id == kategori.id);
    if (!kategori.isActive) _inactiveCache.insert(0, kategori);
  }

  Future<void> _bacaCacheNonaktif() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as List;
      _inactiveCache = decoded
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .where((c) => !c.isActive)
          .toList();
    } catch (_) {}
  }

  Future<void> _simpanCacheNonaktif() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = _inactiveCache.map((c) => c.toJson()).toList();
      await prefs.setString(_cacheKey, jsonEncode(data));
    } catch (_) {}
  }

  void bukaFormKategori({CategoryModel? dataLama}) {
    final isEdit = dataLama != null;
    final namaC = TextEditingController(text: dataLama?.name ?? '');
    final slugC = TextEditingController(text: dataLama?.slug ?? '');
    final deskripsiC = TextEditingController(text: dataLama?.description ?? '');
    bool isAktif = dataLama?.isActive ?? true;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          backgroundColor: AppPalette.surface,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(isEdit ? 'Edit Kategori' : 'Tambah Kategori'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: namaC,
                    decoration: const InputDecoration(labelText: 'Nama Kategori *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: slugC,
                    decoration: InputDecoration(
                      labelText: isEdit ? 'Slug *' : 'Slug (Opsional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: deskripsiC,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Deskripsi (Opsional)'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status Aktif'),
                    activeThumbColor: AppPalette.ink,
                    value: isAktif,
                    onChanged: (val) => setStateDialog(() => isAktif = val),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
              onPressed: () {
                final nama = namaC.text.trim();
                final slug = slugC.text.trim();
                if (nama.isEmpty) {
                  tampilPesan('Nama kategori wajib diisi!', error: true);
                  return;
                }
                if (isEdit && slug.isEmpty) {
                  tampilPesan('Slug wajib diisi saat edit!', error: true);
                  return;
                }

                Navigator.pop(dialogContext);
                _jalankanDenganToken(
                  (token) async {
                    final hasil = await _service.saveCategory(
                      token: token,
                      id: dataLama?.id,
                      name: nama,
                      slug: slug,
                      description: deskripsiC.text.trim(),
                      isActive: isAktif,
                    );
                    _updateCacheNonaktif(hasil);
                  },
                  isEdit
                      ? 'Kategori berhasil diperbarui'
                      : 'Kategori berhasil ditambahkan',
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void konfirmasiHapus(CategoryModel item) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.surface,
        title: const Text('Hapus Kategori'),
        content: Text(
          'Yakin ingin menghapus "${item.name}"? Kategori yang masih memiliki produk tidak dapat dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.errorInk,
              foregroundColor: Colors.white,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () {
              Navigator.pop(dialogContext);
              _jalankanDenganToken((token) async {
                await _service.deleteCategory(token: token, id: item.id);
                _inactiveCache.removeWhere((c) => c.id == item.id);
              }, 'Kategori berhasil dihapus');
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void tampilPesan(String teks, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            teks,
            style: TextStyle(color: error ? Colors.white : AppPalette.mint),
          ),
          backgroundColor: error ? AppPalette.errorInk : AppPalette.ink,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        backgroundColor: AppPalette.canvas,
        foregroundColor: AppPalette.ink,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: AppPalette.ink))
          : RefreshIndicator(
              onRefresh: ambilDataKategori,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: kategoriList.length,
                itemBuilder: (context, index) {
                  final item = kategoriList[index];
                  final desc =
                      (item.description ?? '').isEmpty ? '-' : item.description!;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppPalette.mint,
                          backgroundImage: item.imageUrl != null
                              ? NetworkImage(item.imageUrl!)
                              : null,
                          child: item.imageUrl == null
                              ? const Icon(Icons.category, color: AppPalette.ink)
                              : null,
                        ),
                        title: Text(
                          item.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '$desc\nStatus: ${item.isActive ? "Aktif" : "Nonaktif"}',
                          style: TextStyle(
                            color: item.isActive
                                ? AppPalette.inkMuted
                                : AppPalette.errorInk,
                          ),
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: AppPalette.ink),
                              onPressed: () => bukaFormKategori(dataLama: item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: AppPalette.errorInk),
                              onPressed: () => konfirmasiHapus(item),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppPalette.ink,
        foregroundColor: AppPalette.mint,
        onPressed: () => bukaFormKategori(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
