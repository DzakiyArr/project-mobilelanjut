import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../models/user_profile.dart';
import '../view_models/profile_view_model.dart';

/// Modern, minimalist Edit Profile screen executing `PUT /profile`.
class EditProfileView extends StatefulWidget {
  const EditProfileView({
    super.key,
    required this.viewModel,
    required this.initialProfile,
  });

  final ProfileViewModel viewModel;
  final UserProfile initialProfile;

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _birthDateCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _provinceCtrl;
  late final TextEditingController _postalCodeCtrl;
  String? _gender;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _nameCtrl = TextEditingController(text: p.name);
    _phoneCtrl = TextEditingController(text: p.phone ?? '');
    _fullNameCtrl = TextEditingController(text: p.fullName ?? '');
    _birthDateCtrl = TextEditingController(text: p.birthDate ?? '');
    _addressCtrl = TextEditingController(text: p.address ?? '');
    _cityCtrl = TextEditingController(text: p.city ?? '');
    _provinceCtrl = TextEditingController(text: p.province ?? '');
    _postalCodeCtrl = TextEditingController(text: p.postalCode ?? '');
    _gender = p.gender;
    widget.viewModel.clearFeedback(notify: false);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _fullNameCtrl.dispose();
    _birthDateCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _postalCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final initial = DateTime.tryParse(_birthDateCtrl.text.trim()) ??
        DateTime(1998, 5, 20);
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      _birthDateCtrl.text = '${picked.year}-$m-$d';
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final req = widget.viewModel.buildPartialRequest(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      fullName: _fullNameCtrl.text,
      gender: _gender,
      birthDate: _birthDateCtrl.text,
      address: _addressCtrl.text,
      city: _cityCtrl.text,
      province: _provinceCtrl.text,
      postalCode: _postalCodeCtrl.text,
    );

    final ok = await widget.viewModel.updateProfile(req);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(
        widget.viewModel.successMessage ?? 'Profil berhasil diperbarui.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Edit Profil',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                                letterSpacing: -0.3,
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text(
                                'Batal',
                                style: TextStyle(
                                  color: AppPalette.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (vm.errorMessage != null) ...[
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
                        const SizedBox(height: 14),
                      ],
                      _SectionHeader('Akun & Data Pribadi'),
                      _FormCard(
                        children: [
                          _MinimalInput(
                            label: 'Nama Akun',
                            controller: _nameCtrl,
                            errorText: vm.fieldError('name'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Nama akun wajib diisi'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          _MinimalInput(
                            label: 'No. Telepon',
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9+]'),
                              ),
                            ],
                            errorText: vm.fieldError('phone'),
                          ),
                          const SizedBox(height: 14),
                          _MinimalInput(
                            label: 'Nama Lengkap',
                            controller: _fullNameCtrl,
                            errorText: vm.fieldError('full_name'),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Jenis Kelamin',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppPalette.inkMuted,
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: _GenderPill(
                                  label: 'Laki-laki',
                                  selected: _gender == 'male',
                                  onTap: () => setState(() => _gender = 'male'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _GenderPill(
                                  label: 'Perempuan',
                                  selected: _gender == 'female',
                                  onTap: () =>
                                      setState(() => _gender = 'female'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _MinimalInput(
                            label: 'Tanggal Lahir',
                            controller: _birthDateCtrl,
                            readOnly: true,
                            onTap: _pickBirthDate,
                            errorText: vm.fieldError('birth_date'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _SectionHeader('Alamat'),
                      _FormCard(
                        children: [
                          _MinimalInput(
                            label: 'Alamat Lengkap',
                            controller: _addressCtrl,
                            maxLines: 2,
                            errorText: vm.fieldError('address'),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _MinimalInput(
                                  label: 'Kota',
                                  controller: _cityCtrl,
                                  errorText: vm.fieldError('city'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _MinimalInput(
                                  label: 'Provinsi',
                                  controller: _provinceCtrl,
                                  errorText: vm.fieldError('province'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _MinimalInput(
                            label: 'Kode Pos',
                            controller: _postalCodeCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            errorText: vm.fieldError('postal_code'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: vm.isSaving ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppPalette.ink,
                          foregroundColor: AppPalette.mint,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: vm.isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppPalette.mint,
                                ),
                              )
                            : const Text('Simpan Perubahan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppPalette.inkMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _MinimalInput extends StatelessWidget {
  const _MinimalInput({
    required this.label,
    required this.controller,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.readOnly = false,
    this.maxLines = 1,
    this.onTap,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final bool readOnly;
  final int maxLines;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: AppPalette.inkMuted,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          readOnly: readOnly,
          maxLines: maxLines,
          onTap: onTap,
          style: textTheme.bodyMedium?.copyWith(
            color: AppPalette.ink,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppPalette.canvas,
            errorText: errorText,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppPalette.ink, width: 1.3),
            ),
          ),
        ),
      ],
    );
  }
}

class _GenderPill extends StatelessWidget {
  const _GenderPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppPalette.mint : AppPalette.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppPalette.ink : Colors.transparent,
            width: 1.3,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}
