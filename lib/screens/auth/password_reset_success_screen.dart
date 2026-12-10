import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/demo_note.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Phase 3 · Screen 13 — Password Reset Success (11.png, bottom row,
/// panel 6). Back and "Go to Login" both clear the reset state and return
/// to Login, so the reset cannot be repeated.
class PasswordResetSuccessScreen extends StatelessWidget {
  const PasswordResetSuccessScreen({super.key});

  static const _confetti = <(double, double, Color, double)>[
    (-92, -40, AppColors.ratingYellow, 0.6),
    (-70, 22, AppColors.discountRed, -0.4),
    (-60, -62, Color(0xFF2EC4B6), 0.2),
    (-104, 4, AppColors.successGreen, 1.1),
    (-84, 56, AppColors.ratingYellow, -0.9),
    (66, -54, AppColors.ratingYellow, -0.7),
    (90, 0, AppColors.discountRed, 0.5),
    (62, 46, Color(0xFF2EC4B6), -1.0),
    (104, -30, AppColors.successGreen, 0.9),
    (84, 62, AppColors.discountRed, 0.3),
  ];

  void _toLogin(BuildContext context) {
    context.read<AuthProvider>().clearReset();
    AppNav.backToLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toLogin(context);
      },
      child: NexstyloPageScaffold(
        header: HeaderIcons.bag,
        showBottomNav: false,
        onBack: () => _toLogin(context),
        children: [
          const SizedBox(height: 40),
          Center(
            child: SizedBox(
              width: 240,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  for (final c in _confetti)
                    Transform.translate(
                      offset: Offset(c.$1, c.$2),
                      child: Transform.rotate(
                        angle: c.$4,
                        child: Container(
                          width: 9,
                          height: 4,
                          decoration: BoxDecoration(
                            color: c.$3,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: AppColors.successGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 58,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Password Reset Successful!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const Text(
            'Your password has been updated\nsuccessfully.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 36),
          PrimaryButton(
            label: 'Go to Login',
            onPressed: () => _toLogin(context),
          ),
          const SizedBox(height: 14),
          const DemoNote(
            'Simulated reset — no account password was changed.',
            align: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
