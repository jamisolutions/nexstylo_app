import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../widgets/checkout/checkout_stepper.dart';
import '../../../widgets/common/nexstylo_app_bar.dart';

/// Shared chrome for the three checkout steps: Secure Checkout header, the
/// step indicator and a scrollable body. No bottom navigation is shown.
class CheckoutScaffold extends StatelessWidget {
  final int step;
  final Widget body;
  final Widget? bottomBar;

  const CheckoutScaffold({
    super.key,
    required this.step,
    required this.body,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NexstyloAppBar(
        showBack: true,
        centerLogo: false,
        showSecureCheckout: true,
      ),
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                16,
                AppSizes.screenPadding,
                8,
              ),
              child: CheckoutStepper(currentStep: step),
            ),
            const Divider(height: 1),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A titled white card container used throughout checkout.
class CheckoutCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const CheckoutCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
