import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/product_model.dart';
import '../common/product_image.dart';
import 'listing_product_card.dart';

/// Compact product header used by Product Reviews, Write a Review and
/// Delivery Availability (references 20–22): image, name,
/// "Men | Black | S - XXL" and price with discount.
class ProductSummaryCard extends StatelessWidget {
  final Product product;

  /// Selected colour / size (falls back to the first colour / size range).
  final String? color;
  final String? size;
  final bool filled;
  final VoidCallback? onTap;

  const ProductSummaryCard({
    super.key,
    required this.product,
    this.color,
    this.size,
    this.filled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta = [
      product.gender,
      if ((color ?? '').isNotEmpty)
        color!
      else if (product.colors.isNotEmpty)
        product.colors.first.name,
      if ((size ?? '').isNotEmpty)
        size!
      else if (product.sizeRange.isNotEmpty)
        product.sizeRange,
    ].join('  |  ');
    final content = Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 100,
            height: 80,
            child: ProductImage(assetPath: product.images.first),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              ListingPrice(product: product),
            ],
          ),
        ),
        if (onTap != null)
          const Icon(Icons.chevron_right_rounded, color: AppColors.primaryText),
      ],
    );
    return Material(
      color: filled ? AppColors.lightGrey : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(padding: EdgeInsets.all(filled ? 8 : 0), child: content),
      ),
    );
  }
}

/// A review photo: bundled asset (sample reviews) or a local file picked by
/// the customer (never uploaded).
class ReviewPhoto extends StatelessWidget {
  final String path;
  final BoxFit fit;
  const ReviewPhoto({super.key, required this.path, this.fit = BoxFit.cover});

  Widget _broken(BuildContext c, Object e, StackTrace? s) => Container(
    color: AppColors.lightGrey,
    alignment: Alignment.center,
    child: const Icon(Icons.broken_image_outlined, color: AppColors.border),
  );

  @override
  Widget build(BuildContext context) {
    // Bundled assets and remote (API) URLs; local picked files fall through.
    if (path.startsWith('assets/') ||
        RegExp(r'^https?://', caseSensitive: false).hasMatch(path)) {
      return ProductImage(assetPath: path, fit: fit);
    }
    return kIsWeb
        ? Image.network(path, fit: fit, errorBuilder: _broken)
        : Image.file(File(path), fit: fit, errorBuilder: _broken);
  }
}

/// Full-screen swipeable viewer for review photos.
Future<void> showReviewPhotos(
  BuildContext context,
  List<String> photos, {
  int initial = 0,
}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black87,
    builder: (_) => _PhotoViewer(photos: photos, initial: initial),
  );
}

class _PhotoViewer extends StatefulWidget {
  final List<String> photos;
  final int initial;
  const _PhotoViewer({required this.photos, required this.initial});

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _page = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _page,
              itemCount: widget.photos.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => InteractiveViewer(
                child: Center(
                  child: ReviewPhoto(
                    path: widget.photos[i],
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 16,
              child: Text(
                '${_index + 1} / ${widget.photos.length}',
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
            Positioned(
              top: 0,
              right: 4,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
