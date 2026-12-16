import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart';
import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../view_models/profile_view_model.dart';
import 'edit_profile_view.dart';
import 'widgets/avatar_network_image.dart';

typedef AvatarFilePicker =
    Future<({Uint8List bytes, String filename})?> Function();

/// Modern, minimalist Profile screen built on `#F3F7F0` and `#A9FFF7`.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.profileViewModel,
    this.onPickAvatar,
    this.onLoggedOut,
    this.onManageProductsTap,
    this.onManageCategoriesTap,
  });

  final ProfileViewModel profileViewModel;
  final AvatarFilePicker? onPickAvatar;
  final VoidCallback? onLoggedOut;
  final VoidCallback? onManageProductsTap;
  final VoidCallback? onManageCategoriesTap;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.profileViewModel.loadProfile();
    });
  }

  Future<void> _openEdit(UserProfile profile) async {
    final msg = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => EditProfileView(
          viewModel: widget.profileViewModel,
          initialProfile: profile,
        ),
      ),
    );
    if (!mounted || msg == null || msg.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _logout() async {
    await widget.profileViewModel.logout();
    widget.onLoggedOut?.call();
  }

  Future<void> _showTokenDialog() async {
    var draftToken = '';
    final token = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppPalette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text('Masukkan Bearer Token'),
        content: TextField(
          maxLines: 2,
          onChanged: (value) => draftToken = value,
          decoration: const InputDecoration(
            hintText: 'Contoh: 4|UtLtxXDHskNp...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(draftToken.trim()),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 40),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (token != null && token.isNotEmpty) {
      await widget.profileViewModel.setToken(token);
    }
  }

  Future<({Uint8List bytes, String filename})?> _defaultPickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    var filename = picked.name.trim();
    if (!filename.contains('.')) {
      final ext = switch (picked.mimeType?.toLowerCase()) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/jpeg' || 'image/jpg' => 'jpg',
        _ => '',
      };
      if (ext.isNotEmpty) {
        filename = '${filename.isEmpty ? 'avatar' : filename}.$ext';
      }
    }
    return (bytes: bytes, filename: filename);
  }

  Future<void> _uploadAvatar() async {
    final picker = widget.onPickAvatar ?? _defaultPickAvatar;
    final selected = await picker();
    if (selected == null || !mounted) return;

    final confirmed = await _showAvatarPreviewDialog(
      initialSelection: selected,
      picker: picker,
    );
    if (confirmed == null || !mounted) return;

    final ok = await widget.profileViewModel.uploadAvatar(
      confirmed.bytes,
      confirmed.filename,
    );
    if (!mounted) return;

    final message = ok
        ? (widget.profileViewModel.successMessage ??
            'Foto profil berhasil diperbarui.')
        : (widget.profileViewModel.errorMessage ??
            'Gagal mengunggah foto profil.');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<({Uint8List bytes, String filename})?> _showAvatarPreviewDialog({
    required ({Uint8List bytes, String filename}) initialSelection,
    required AvatarFilePicker picker,
  }) async {
    var current = initialSelection;

    return showDialog<({Uint8List bytes, String filename})>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final textTheme = Theme.of(context).textTheme;
            final validationError = ProfileService.validateAvatarFile(
              current.bytes,
              current.filename,
            );
            final isValid = validationError == null;
            final ext = current.filename.contains('.')
                ? current.filename.split('.').last.toUpperCase()
                : '-';

            return AlertDialog(
              backgroundColor: AppPalette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
              contentPadding: const EdgeInsets.fromLTRB(22, 16, 22, 8),
              actionsPadding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              title: Text(
                'Preview Foto Profil',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppPalette.ink,
                ),
              ),
              content: SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isValid ? AppPalette.mint : AppPalette.errorBg)
                            .withValues(alpha: 0.75),
                      ),
                      child: Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppPalette.canvas,
                          border: Border.all(
                            color: AppPalette.surface,
                            width: 3,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: Image.memory(
                          current.bytes,
                          fit: BoxFit.cover,
                          width: 112,
                          height: 112,
                          errorBuilder: (_, _, _) => Text(
                            'Tidak dapat\ndipratinjau',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppPalette.inkMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      current.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppPalette.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$ext • ${_formatFileSize(current.bytes.length)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppPalette.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isValid
                            ? AppPalette.mint.withValues(alpha: 0.45)
                            : AppPalette.errorBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isValid
                              ? AppPalette.mint
                              : AppPalette.errorInk.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        isValid
                            ? 'Siap diunggah (Format & ukuran valid)'
                            : validationError,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: isValid ? AppPalette.ink : AppPalette.errorInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: isValid
                          ? () => Navigator.of(dialogContext).pop(current)
                          : null,
                      child: const Text('Upload Foto'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final next = await picker();
                              if (next == null || !dialogContext.mounted) {
                                return;
                              }
                              setDialogState(() => current = next);
                            },
                            child: const Text('Ganti Foto'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(),
                            child: const Text(
                              'Batal',
                              style: TextStyle(
                                color: AppPalette.inkMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAvatar() async {
    final ok = await widget.profileViewModel.deleteAvatar();
    if (!mounted) return;

    final message = ok
        ? (widget.profileViewModel.successMessage ??
            'Foto profil berhasil dihapus.')
        : (widget.profileViewModel.errorMessage ??
            'Gagal menghapus foto profil.');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showAvatarOptions(UserProfile profile) {
    final hasAvatar =
        profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppPalette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppPalette.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Foto Profil',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppPalette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Format JPG, JPEG, PNG, atau WEBP (maks. 2 MB)',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppPalette.inkMuted,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _uploadAvatar();
                  },
                  child: const Text('Pilih Foto'),
                ),
                if (hasAvatar) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _deleteAvatar();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppPalette.errorInk,
                      side: const BorderSide(color: AppPalette.errorInk),
                    ),
                    child: const Text('Hapus Foto'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String? _effectiveAvatarUrl(String? rawUrl, int version) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (version <= 0) return rawUrl;
    final separator = rawUrl.contains('?') ? '&' : '?';
    return '$rawUrl${separator}v=$version';
  }

  String _orDash(String? value) {
    final t = value?.trim();
    return (t == null || t.isEmpty) ? '-' : t;
  }

  String _roleLabel(String role) {
    if (role.trim().isEmpty) return 'Customer';
    final r = role.trim();
    return '${r[0].toUpperCase()}${r.substring(1).toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.profileViewModel,
      builder: (context, _) {
        final vm = widget.profileViewModel;

        return Scaffold(
          backgroundColor: AppPalette.canvas,
          body: SafeArea(
            child: _buildBody(context, textTheme, vm),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    TextTheme textTheme,
    ProfileViewModel vm,
  ) {
    if (vm.profile == null && vm.errorMessage == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppPalette.ink),
      );
    }

    if (vm.profile == null && vm.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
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
                  Text(
                    vm.errorMessage!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: vm.loadProfile,
                    child: const Text('Coba Lagi'),
                  ),
                  if (vm.isUnauthorized) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _showTokenDialog,
                      child: const Text('Masukkan Token'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    final profile = vm.profile;
    if (profile == null) return const SizedBox.shrink();

    return RefreshIndicator(
      color: AppPalette.ink,
      backgroundColor: AppPalette.mint,
      onRefresh: vm.loadProfile,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    'Profil Saya',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppPalette.ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (vm.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(
                      minHeight: 2.5,
                      color: AppPalette.ink,
                      backgroundColor: AppPalette.mint,
                    ),
                  ),

                // Profile Identity Card (Finaci-style teal-mint wave background)
                Container(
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
                      stops: [0.0, 0.55, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0D7D99).withValues(alpha: 0.22),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(
                          painter: _ProfileCardBackgroundPainter(),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              _AvatarCircle(
                                initials: profile.initials,
                                imageUrl: _effectiveAvatarUrl(
                                  profile.avatarUrl,
                                  vm.avatarVersion,
                                ),
                                isBusy: vm.isSaving,
                                onTap: vm.isSaving
                                    ? null
                                    : () => _showAvatarOptions(profile),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                profile.displayName,
                                textAlign: TextAlign.center,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.email,
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  _roleLabel(profile.role),
                                  style: textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 14,
                        right: 14,
                        child: TextButton.icon(
                          onPressed: () => _openEdit(profile),
                          style: TextButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(
                                color: Colors.black,
                              ),
                            ),
                          ),
                          icon: const Icon(
                            Icons.edit,
                            size: 10,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Edit',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w600,
                              fontSize: 8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (vm.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppPalette.errorBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      vm.errorMessage!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppPalette.errorInk,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                _MinimalInfoGroup(
                  title: 'Akun',
                  rows: [
                    ('Nama Akun', profile.name),
                    ('No. Telepon', _orDash(profile.phone)),
                  ],
                ),
                const SizedBox(height: 14),

                _MinimalInfoGroup(
                  title: 'Data Pribadi',
                  rows: [
                    ('Nama Lengkap', _orDash(profile.fullName)),
                    ('Jenis Kelamin', profile.genderLabel),
                    ('Tanggal Lahir', profile.formattedBirthDate),
                  ],
                ),
                const SizedBox(height: 14),

                _MinimalInfoGroup(
                  title: 'Alamat',
                  rows: [
                    ('Alamat', _orDash(profile.address)),
                    ('Kota', _orDash(profile.city)),
                    ('Provinsi', _orDash(profile.province)),
                    ('Kode Pos', _orDash(profile.postalCode)),
                  ],
                ),

                if (profile.role.trim().toLowerCase() == 'admin' &&
                    (widget.onManageProductsTap != null ||
                        widget.onManageCategoriesTap != null)) ...[
                  const SizedBox(height: 16),
                  _AdminManageSection(
                    onProductsTap: widget.onManageProductsTap,
                    // onCategoriesTap: widget.onManageCategoriesTap,
                  ),
                ],

                const SizedBox(height: 28),

                Center(
                  child: ElevatedButton(
                    onPressed: _logout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppPalette.errorInk,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(170, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text(
                      'Logout',
                      style: TextStyle(fontWeight: FontWeight.w600),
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

class _AdminManageSection extends StatelessWidget {
  const _AdminManageSection({
    this.onProductsTap,
    this.onCategoriesTap,
  });

  final VoidCallback? onProductsTap;
  final VoidCallback? onCategoriesTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'PANEL ADMIN',
            style: textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ),
        if (onProductsTap != null)
          _AdminMenuCard(
            icon: Icons.inventory_2_outlined,
            title: 'Kelola Produk',
            subtitle: 'Tambah, ubah, atau hapus katalog produk',
            onTap: onProductsTap!,
          ),
        if (onProductsTap != null && onCategoriesTap != null)
          const SizedBox(height: 10),
        // if (onCategoriesTap != null)
        //   _AdminMenuCard(
        //     icon: Icons.category_outlined,
        //     title: 'Kelola Kategori',
        //     subtitle: 'Tambah, ubah, atau hapus kategori produk',
        //     onTap: onCategoriesTap!,
        //   ),
      ],
    );
  }
}

class _AdminMenuCard extends StatelessWidget {
  const _AdminMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppPalette.mint.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Icon(
                  icon,
                  color: AppPalette.ink,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppPalette.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppPalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppPalette.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.initials,
    this.imageUrl,
    this.isBusy = false,
    this.onTap,
  });

  final String initials;
  final String? imageUrl;
  final bool isBusy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppPalette.mint.withValues(alpha: 0.6),
            ),
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.mint,
                border: Border.all(color: AppPalette.surface, width: 2.5),
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: isBusy
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppPalette.ink,
                      ),
                    )
                  : hasImage
                      ? buildAvatarNetworkImage(
                          url: imageUrl!,
                          size: 82,
                          fallback: Text(
                            initials,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: AppPalette.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        )
                      : Text(
                          initials,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: AppPalette.ink,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.ink,
                border: Border.all(color: AppPalette.surface, width: 2),
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                size: 13,
                color: AppPalette.mint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MinimalInfoGroup extends StatelessWidget {
  const _MinimalInfoGroup({
    required this.title,
    required this.rows,
  });

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 118,
                        child: Text(
                          rows[i].$1,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppPalette.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          rows[i].$2,
                          textAlign: TextAlign.right,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppPalette.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < rows.length - 1)
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppPalette.canvas,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileCardBackgroundPainter extends CustomPainter {
  const _ProfileCardBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final topLeftPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.33, 0)
      ..quadraticBezierTo(w * 0.22, h * 0.48, 0, h * 0.56)
      ..close();
    canvas.drawPath(
      topLeftPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppPalette.mint.withValues(alpha: 0.45),
            const Color(0xFF1494B0).withValues(alpha: 0.15),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w * 0.35, h * 0.6)),
    );

    // Sweeping middle-to-right mint wave
    final wavePath = Path()
      ..moveTo(0, h * 0.52)
      ..cubicTo(
        w * 0.28,
        h * 0.32,
        w * 0.52,
        h * 0.58,
        w * 0.78,
        h * 0.34,
      )
      ..quadraticBezierTo(w * 0.90, h * 0.24, w, h * 0.30)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wavePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1386A3).withValues(alpha: 0.45),
            AppPalette.mint.withValues(alpha: 0.38),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.2, w, h * 0.8)),
    );

    // Subtle bottom-center curved peak
    final peakPath = Path()
      ..moveTo(w * 0.30, h)
      ..quadraticBezierTo(w * 0.52, h * 0.62, w * 0.72, h)
      ..close();
    canvas.drawPath(
      peakPath,
      Paint()..color = AppPalette.mint.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
