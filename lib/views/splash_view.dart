import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

import '../main.dart';
import 'widgets/login_background.dart';

class SplashView extends StatefulWidget {
  const SplashView({
    super.key,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 2800),
  });

  final VoidCallback onCompleted;
  final Duration duration;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lottieController;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
    _timer = Timer(widget.duration, () {
      if (mounted) widget.onCompleted();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lottieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        const Positioned.fill(child: LoginBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 220,
                    height: 220,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppPalette.surface.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppPalette.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.ink.withValues(alpha: 0.08),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Lottie.asset(
                      'assets/animations/splashscreen.json',
                      controller: _lottieController,
                      fit: BoxFit.contain,
                      onLoaded: (composition) {
                        _lottieController
                          ..duration = composition.duration
                          ..forward();
                      },
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.shopping_cart_outlined,
                        size: 84,
                        color: AppPalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Mola',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppPalette.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
