import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../models/request_status_model.dart';

/// Validation rules for attached photos (kept pure for unit tests).
class PhotoValidator {
  PhotoValidator._();

  /// Returns an error message, or null when the file is acceptable.
  static String? validate(String fileName, int bytes) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
    if (!ReturnPolicy.photoExtensions.contains(ext)) {
      return '$fileName is not a JPG or PNG image';
    }
    if (bytes > ReturnPolicy.maxPhotoBytes) {
      return '$fileName is larger than 5 MB';
    }
    if (bytes <= 0) return '$fileName could not be read';
    return null;
  }
}

/// "Add Photos (Optional)" section: selected thumbnails with a remove button
/// plus a dashed "Add Photo" tile. Images stay on the device — they are only
/// referenced locally and never uploaded.
class PhotoAttachmentPicker extends StatefulWidget {
  final List<String> photos;

  /// Called with validated local paths; returns how many were accepted.
  final int Function(List<String> paths) onAdd;
  final ValueChanged<String> onRemove;

  /// Injectable for tests.
  final ImagePicker? picker;

  const PhotoAttachmentPicker({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
    this.picker,
  });

  @override
  State<PhotoAttachmentPicker> createState() => _PhotoAttachmentPickerState();
}

class _PhotoAttachmentPickerState extends State<PhotoAttachmentPicker> {
  bool _picking = false;

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pick() async {
    if (_picking) return;
    final remaining = ReturnPolicy.maxPhotos - widget.photos.length;
    if (remaining <= 0) {
      _toast('You can add up to ${ReturnPolicy.maxPhotos} photos');
      return;
    }
    setState(() => _picking = true);
    try {
      final picker = widget.picker ?? ImagePicker();
      // The gallery picker needs no runtime permission on modern Android
      // (system photo picker); iOS asks via NSPhotoLibraryUsageDescription.
      final List<XFile> files;
      if (remaining == 1) {
        final one = await picker.pickImage(source: ImageSource.gallery);
        files = one == null ? const [] : [one];
      } else {
        files = await picker.pickMultiImage(limit: remaining);
      }
      if (files.isEmpty) return; // cancelled

      final accepted = <String>[];
      final errors = <String>[];
      for (final f in files) {
        final error = PhotoValidator.validate(f.name, await f.length());
        if (error != null) {
          errors.add(error);
        } else {
          accepted.add(f.path);
        }
      }
      final added = widget.onAdd(accepted);
      if (!mounted) return;
      final skipped = accepted.length - added;
      if (errors.isNotEmpty) {
        _toast(
          errors.length == 1
              ? errors.first
              : '${errors.length} photos '
                    'were skipped (JPG/PNG up to 5 MB only)',
        );
      } else if (skipped > 0) {
        _toast('Only ${ReturnPolicy.maxPhotos} photos can be attached');
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (e.code.contains('denied')) {
        _toast(
          'Photo access was denied. Allow it in Settings to attach '
          'photos.',
        );
      } else {
        _toast('Could not open your photos. Please try again.');
      }
    } catch (_) {
      if (mounted) _toast('Could not open your photos. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canAdd = widget.photos.length < ReturnPolicy.maxPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final p in widget.photos) _thumb(p),
            if (canAdd) _addTile(),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'You can add up to 5 photos (JPG, PNG – Max 5MB each)',
          style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _thumb(String path) {
    final image = kIsWeb
        ? Image.network(path, fit: BoxFit.cover, errorBuilder: _broken)
        : Image.file(File(path), fit: BoxFit.cover, errorBuilder: _broken);
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: image,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Semantics(
              button: true,
              label: 'Remove photo',
              child: GestureDetector(
                onTap: () => widget.onRemove(path),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlack,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _broken(BuildContext context, Object error, StackTrace? stack) =>
      Container(
        color: AppColors.lightGrey,
        alignment: Alignment.center,
        child: const Icon(
          Icons.broken_image_outlined,
          color: AppColors.secondaryText,
        ),
      );

  Widget _addTile() {
    return Semantics(
      button: true,
      label: 'Add photo',
      child: InkWell(
        onTap: _pick,
        borderRadius: BorderRadius.circular(8),
        child: CustomPaint(
          painter: _DashedBorderPainter(),
          child: SizedBox(
            width: 84,
            height: 84,
            child: _picking
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: AppColors.secondaryText,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Add Photo',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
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

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC4C8CE)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
