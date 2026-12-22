import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../core/utils/constants.dart';

/// Layar pengenalan fitur (onboarding) sekali tampil untuk pengguna baru,
/// menampilkan visual resmi 9:16 dari folder `aset_foto`.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PageController _controller = PageController();
  int _currentIndex = 0;

  static const _slides = [
    _OnboardingSlide(
      imageAsset: 'assets/images/onboarding_1.png',
      semanticsLabel: 'Scan Cepat, Hasil Jernih. Gratis, Tanpa Iklan, Tanpa Watermark.',
    ),
    _OnboardingSlide(
      imageAsset: 'assets/images/onboarding_2.png',
      semanticsLabel: 'Rapi dalam Satu PDF. Deteksi Tepi Otomatis dan Multi-Halaman.',
    ),
    _OnboardingSlide(
      imageAsset: 'assets/images/onboarding_3.png',
      semanticsLabel: 'Kenali Fitur Unggulan PindaiKu: OCR, Edit, Offline, Ekspor & Cetak.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingDoneProvider.notifier).markDone();
    if (!mounted) return;
    final hasSession = ref.read(authUserProvider).valueOrNull != null;
    context.go(hasSession ? '/home' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppConstants.primaryBlue,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Gambar pengenalan fitur 9:16 full-screen
          PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              final slide = _slides[index];
              return Semantics(
                label: slide.semanticsLabel,
                image: true,
                child: Image.asset(
                  slide.imageAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
              );
            },
          ),

          // Tombol Lewati di kanan atas
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Material(
                  color: AppConstants.slateDark.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: _finish,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        'Lewati',
                        style: TextStyle(
                          color: AppConstants.pureWhite,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Area bawah: indikator halaman & tombol Lanjut / Mulai Sekarang
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppConstants.slateDark.withValues(alpha: 0.72),
                  ],
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_slides.length, (i) {
                          final active = i == _currentIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: active ? 28 : 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? AppConstants.scanLineYellow
                                  : AppConstants.pureWhite.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.scanLineYellow,
                            foregroundColor: AppConstants.slateDark,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            if (isLast) {
                              _finish();
                            } else {
                              _controller.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          child: Text(
                            isLast ? 'Mulai Sekarang' : 'Lanjut',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.imageAsset,
    required this.semanticsLabel,
  });

  final String imageAsset;
  final String semanticsLabel;
}
