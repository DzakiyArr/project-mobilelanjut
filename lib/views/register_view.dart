import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/register_response.dart';
import '../view_models/auth_view_model.dart';
import 'widgets/login_background.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({
    super.key,
    required this.onRegisterSuccess,
    this.onLoginTap,
  });

  final void Function(RegisterResponse response) onRegisterSuccess;
  final VoidCallback? onLoginTap;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    context.read<AuthViewModel>().clearFeedback(notify: false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final vm = context.read<AuthViewModel>();
    final result = await vm.register(
      name: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
      passwordConfirmation: _confirmPasswordController.text,
    );
    if (result != null && mounted) {
      widget.onRegisterSuccess(result);
    }
  }

  void _handleLoginTap() {
    context.read<AuthViewModel>().clearFeedback(notify: false);
    if (widget.onLoginTap != null) {
      widget.onLoginTap!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();

    return Stack(
      children: [
        const Positioned.fill(child: LoginBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      canPop ? 64 : 24,
                      24,
                      24,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Buat Akun',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppPalette.ink,
                              ),
                            ),
                        const SizedBox(height: 8),
                        Text(
                          'Lengkapi data diri untuk mulai berbelanja',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppPalette.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Nama Lengkap',
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: AppPalette.inkMuted,
                            ),
                            errorText: vm.fieldError('name'),
                          ),
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return 'Nama wajib diisi';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            prefixIcon: const Icon(
                              Icons.email_outlined,
                              color: AppPalette.inkMuted,
                            ),
                            errorText: vm.fieldError('email'),
                          ),
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return 'Email wajib diisi';
                            if (!value.contains('@') ||
                                !value.split('@').last.contains('.')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9+]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: 'No. Telepon',
                            prefixIcon: const Icon(
                              Icons.phone_outlined,
                              color: AppPalette.inkMuted,
                            ),
                            errorText: vm.fieldError('phone'),
                          ),
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return 'No. telepon wajib diisi';
                            if (value.length < 8) {
                              return 'No. telepon minimal 8 digit';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppPalette.inkMuted,
                            ),
                            errorText: vm.fieldError('password'),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: AppPalette.inkMuted,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Password wajib diisi';
                            }
                            if (v.length < 8) {
                              return 'Password minimal 8 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Konfirmasi Password',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppPalette.inkMuted,
                            ),
                            errorText: vm.fieldError('password_confirmation'),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: AppPalette.inkMuted,
                              ),
                              onPressed: () => setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              ),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Konfirmasi password wajib diisi';
                            }
                            if (v != _passwordController.text) {
                              return 'Konfirmasi password tidak cocok';
                            }
                            return null;
                          },
                        ),
                        if (vm.errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppPalette.errorBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              vm.errorMessage!,
                              style: const TextStyle(
                                color: AppPalette.errorInk,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: vm.isLoading ? null : _submit,
                          child: vm.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppPalette.mint,
                                  ),
                                )
                              : const Text('Daftar'),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun?',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppPalette.inkMuted,
                              ),
                            ),
                            TextButton(
                              onPressed: vm.isLoading ? null : _handleLoginTap,
                              child: const Text(
                                'Masuk',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
                if (canPop)
                  Positioned(
                    top: 12,
                    left: 16,
                    child: IconButton(
                      onPressed: vm.isLoading ? null : _handleLoginTap,
                      tooltip: 'Kembali',
                      style: IconButton.styleFrom(
                        backgroundColor: AppPalette.surface,
                        foregroundColor: AppPalette.ink,
                        side: const BorderSide(color: AppPalette.border),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
