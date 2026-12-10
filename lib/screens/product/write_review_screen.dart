import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_user.dart';
import '../../models/product_model.dart';
import '../../providers/profile_provider.dart';
import '../../providers/review_provider.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/exchanges_returns/photo_attachment_picker.dart'
    show PhotoValidator;
import '../../widgets/product/product_summary_card.dart';

const _ratingLabels = ['Terrible', 'Poor', 'Average', 'Good', 'Excellent'];
const _fits = ['Runs Small', 'True to Size', 'Runs Large'];

/// Screen 21 — Write a Review (reference 21.png). Pops `true` once the
/// review is saved to [ReviewProvider]; submitting again edits it.
class WriteReviewScreen extends StatefulWidget {
  final Product product;

  /// Injectable for tests.
  final ImagePicker? picker;

  /// Simulated "posting" delay (zero in tests).
  static Duration submitDelay = const Duration(milliseconds: 600);

  const WriteReviewScreen({super.key, required this.product, this.picker});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _title = TextEditingController();
  final _text = TextEditingController();
  int _rating = 0;
  final List<String> _photos = [];
  bool? _recommend;
  String? _fit;
  Map<String, String> _errors = const {};
  bool _submitting = false;
  bool _picking = false;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    final existing = context.read<ReviewProvider>().myReviewFor(widget.product);
    if (existing != null) {
      _editing = true;
      _rating = existing.rating;
      _title.text = existing.title;
      _text.text = existing.text;
      _photos.addAll(existing.photos);
      _recommend = existing.recommend;
      _fit = existing.fit;
    }
    _title.addListener(() => setState(() {}));
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickPhotos() async {
    if (_picking) return;
    final remaining = ReviewProvider.maxPhotos - _photos.length;
    if (remaining <= 0) {
      _toast('You can add up to ${ReviewProvider.maxPhotos} photos');
      return;
    }
    setState(() => _picking = true);
    try {
      final picker = widget.picker ?? ImagePicker();
      final List<XFile> files = remaining == 1
          ? [?await picker.pickImage(source: ImageSource.gallery)]
          : await picker.pickMultiImage(limit: remaining);
      if (files.isEmpty || !mounted) return;
      var skipped = 0;
      String? error;
      for (final f in files) {
        final e = PhotoValidator.validate(f.name, await f.length());
        if (e != null) {
          error ??= e;
          skipped++;
        } else if (_photos.length < ReviewProvider.maxPhotos) {
          _photos.add(f.path);
        } else {
          skipped++;
        }
      }
      if (!mounted) return;
      setState(() => _errors = {..._errors}..remove('photos'));
      if (error != null) {
        _toast(skipped == 1 ? error : '$skipped photos were skipped');
      } else if (skipped > 0) {
        _toast('Only ${ReviewProvider.maxPhotos} photos can be added');
      }
    } on PlatformException catch (e) {
      if (mounted) {
        _toast(
          e.code.contains('denied')
              ? 'Photo access was denied. Allow it in Settings to add photos.'
              : 'Could not open your photos. Please try again.',
        );
      }
    } catch (_) {
      if (mounted) _toast('Could not open your photos. Please try again.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return; // no duplicate submissions
    FocusScope.of(context).unfocus();
    final errors = ReviewProvider.validate(
      rating: _rating,
      title: _title.text,
      text: _text.text,
      photoCount: _photos.length,
    );
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      _toast('Please complete the highlighted fields');
      return;
    }
    setState(() {
      _errors = const {};
      _submitting = true;
    });
    final reviews = context.read<ReviewProvider>();
    if (reviews.remote) {
      final result = await reviews.submitRemote(
        product: widget.product,
        rating: _rating,
        title: _title.text,
        text: _text.text,
      );
      if (!mounted) return;
      if (result.isNotEmpty) {
        setState(() {
          _errors = result;
          _submitting = false;
        });
        final form = result['form'];
        if (form != null) _toast(form);
        return;
      }
      Navigator.pop(context, true);
      return;
    }
    await Future<void>.delayed(WriteReviewScreen.submitDelay);
    if (!mounted) return;
    final profile = Provider.of<ProfileProvider?>(context, listen: false);
    final result = reviews.submit(
      product: widget.product,
      author: profile?.profile.name ?? kDemoUser.name,
      rating: _rating,
      title: _title.text,
      text: _text.text,
      photos: List.of(_photos),
      recommend: _recommend,
      fit: _fit,
    );
    if (result.isNotEmpty) {
      setState(() {
        _errors = result;
        _submitting = false;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final remote = context.read<ReviewProvider>().remote;
    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          18,
          AppSizes.screenPadding,
          24,
        ),
        children: [
          Text(
            _editing ? 'Edit Your Review' : 'Write a Review',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Share your experience and help others make the right choice.',
            style: TextStyle(fontSize: 14.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          ProductSummaryCard(product: widget.product),
          const SizedBox(height: 20),
          _label('Overall Rating', trailing: 'Tap to rate'),
          const SizedBox(height: 6),
          _stars(),
          Center(
            child: Text(
              _rating == 0 ? ' ' : _ratingLabels[_rating - 1],
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          _error('rating', center: true),
          const SizedBox(height: 18),
          _label(
            'Review Title',
            trailing: '${_title.text.length}/${ReviewProvider.maxTitle}',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _title,
            maxLength: ReviewProvider.maxTitle,
            textCapitalization: TextCapitalization.sentences,
            decoration: _input(
              'Summarize your experience (e.g. Great quality!)',
              'title',
            ),
          ),
          const SizedBox(height: 16),
          _label('Your Review'),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            maxLength: ReviewProvider.maxText,
            minLines: 4,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: _input(
              'Tell us more about the product, fit, quality, comfort, etc.',
              'text',
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${_text.text.length}/${ReviewProvider.maxText}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
          // The backend stores only stars, title and text, so photos, fit and
          // recommendation are offered in demo mode only.
          if (!remote) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Text.rich(
                  TextSpan(
                    text: 'Add Photos ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    children: [
                      TextSpan(
                        text: '(Optional)',
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '${_photos.length}/${ReviewProvider.maxPhotos} · Add up to '
                  '${ReviewProvider.maxPhotos} photos',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _photoRow(),
            _error('photos'),
            const SizedBox(height: 20),
            _label('Would you recommend this product?'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _Toggle(
                    icon: Icons.thumb_up_alt_outlined,
                    label: 'Yes, I recommend',
                    selected: _recommend == true,
                    onTap: () => setState(
                      () => _recommend = _recommend == true ? null : true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Toggle(
                    icon: Icons.thumb_down_alt_outlined,
                    label: 'No, I don\'t recommend',
                    selected: _recommend == false,
                    onTap: () => setState(
                      () => _recommend = _recommend == false ? null : false,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _label('Fit & Comfort'),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final f in _fits) ...[
                  if (f != _fits.first) const SizedBox(width: 8),
                  Expanded(
                    child: _Toggle(
                      label: f,
                      selected: _fit == f,
                      onTap: () => setState(() => _fit = _fit == f ? null : f),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            label: _editing ? 'Update Review' : 'Submit Review',
            loading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
          const SizedBox(height: 10),
          const Text(
            'Reviews are saved on this device only (demo).',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _label(String text, {String? trailing}) => Row(
    children: [
      Expanded(
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      if (trailing != null)
        Text(
          trailing,
          style: const TextStyle(fontSize: 13, color: AppColors.secondaryText),
        ),
    ],
  );

  InputDecoration _input(String hint, String field) => InputDecoration(
    hintText: hint,
    hintMaxLines: 2,
    counterText: '',
    errorText: _errors[field],
  );

  Widget _error(String field, {bool center = false}) {
    final e = _errors[field];
    if (e == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        e,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: const TextStyle(color: AppColors.discountRed, fontSize: 12.5),
      ),
    );
  }

  Widget _stars() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            button: true,
            selected: i <= _rating,
            label: '$i star${i == 1 ? '' : 's'}',
            child: IconButton(
              iconSize: 44,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              tooltip: _ratingLabels[i - 1],
              onPressed: () => setState(() {
                _rating = i;
                _errors = {..._errors}..remove('rating');
              }),
              icon: Icon(
                Icons.star_rounded,
                color: i <= _rating ? AppColors.ratingYellow : AppColors.border,
              ),
            ),
          ),
      ],
    );
  }

  Widget _photoRow() {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 8.0;
        final w = (box.maxWidth - gap * 4) / 5;
        final canAdd = _photos.length < ReviewProvider.maxPhotos;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            if (canAdd)
              Semantics(
                button: true,
                label: 'Add photos',
                child: GestureDetector(
                  onTap: _pickPhotos,
                  child: Container(
                    width: w,
                    height: w,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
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
                              Icon(Icons.photo_camera_outlined, size: 24),
                              SizedBox(height: 4),
                              FittedBox(
                                child: Text(
                                  'Add Photos',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            for (var i = 0; i < _photos.length; i++)
              SizedBox(
                width: w,
                height: w,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ReviewPhoto(path: _photos[i]),
                      ),
                    ),
                    Positioned(
                      top: 3,
                      right: 3,
                      child: Semantics(
                        button: true,
                        label: 'Remove photo ${i + 1}',
                        child: GestureDetector(
                          onTap: () => setState(() => _photos.removeAt(i)),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: AppColors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, size: 14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Toggle extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Toggle({
    this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.white : AppColors.primaryText;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Text(label, style: TextStyle(fontSize: 14.5, color: fg)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
