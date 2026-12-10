import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/utils/media_upload_rules.dart';
import 'package:nexstylo/core/utils/media_url.dart';
import 'package:nexstylo/models/api/media_dtos.dart';
import 'package:nexstylo/widgets/common/app_media.dart';
import 'package:nexstylo/widgets/common/product_image.dart';

const base = 'https://cdn.test';

void main() {
  group('buildImageUrl', () {
    test('null / empty / non-string -> empty', () {
      expect(buildImageUrl(null, baseUrl: base), '');
      expect(buildImageUrl('', baseUrl: base), '');
      expect(buildImageUrl('   ', baseUrl: base), '');
      expect(buildImageUrl(42, baseUrl: base), '');
      expect(buildImageUrl({'a': 1}, baseUrl: base), '');
      expect(buildImageUrl('null', baseUrl: base), '');
    });

    test('bare key and relative path get the base once', () {
      expect(buildImageUrl('p/a.jpg', baseUrl: base), '$base/p/a.jpg');
      expect(buildImageUrl('  /p/a.jpg ', baseUrl: base), '$base/p/a.jpg');
      expect(buildImageUrl('///p/a.jpg', baseUrl: '$base/'), '$base/p/a.jpg');
    });

    test('absolute URLs preserved', () {
      expect(
        buildImageUrl('http://other.com/x.png', baseUrl: base),
        'http://other.com/x.png',
      );
      expect(buildImageUrl('$base/p/a.jpg', baseUrl: base), '$base/p/a.jpg');
    });

    test('protocol-relative needs a dotted host', () {
      expect(
        buildImageUrl('//img.other.com/a.jpg', baseUrl: base),
        'https://img.other.com/a.jpg',
      );
      expect(buildImageUrl('//p/a.jpg', baseUrl: base), '$base/p/a.jpg');
    });

    test('duplicated base collapsed', () {
      expect(buildImageUrl('$base/$base/k.jpg', baseUrl: base), '$base/k.jpg');
      expect(
        buildImageUrl('$base/$base/$base/k.jpg', baseUrl: base),
        '$base/k.jpg',
      );
    });

    test('bare key without configured base -> empty (no invalid URL)', () {
      expect(buildImageUrl('p/a.jpg', baseUrl: ''), '');
      expect(
        buildImageUrl('https://x.com/a.jpg', baseUrl: ''),
        'https://x.com/a.jpg',
      );
    });
  });

  group('media kind', () {
    test('videos by extension, gif is image', () {
      for (final e in ['mp4', 'webm', 'ogg', 'mov', 'M4V']) {
        expect(isVideoMedia('a/b.$e?x=1'), isTrue, reason: e);
      }
      expect(isVideoMedia('a.gif'), isFalse);
      expect(mediaKindOf('a.gif'), MediaKind.image);
      expect(mediaKindOf('a.mp4'), MediaKind.video);
      expect(mediaKindOf(null), MediaKind.none);
      expect(mediaKindOf(''), MediaKind.none);
      expect(mediaKindOf('noext'), MediaKind.image);
    });
  });

  group('DTO parsing', () {
    test('banner mobile-first with web fallback', () {
      final b = BannerMedia.fromJson({
        'webBanner': 'w.jpg',
        'mobileBanner': '',
      });
      expect(b.mobileFirst, 'w.jpg');
      final c = BannerMedia.fromJson({
        'webBanner': 'w.jpg',
        'mobileBanner': 'm.jpg',
      });
      expect(c.mobileFirst, 'm.jpg');
      final home = homeBannersFromResponse({
        'success': true,
        'data': {
          'timelineBanners': [
            {'webBanner': 't.mp4'},
          ],
        },
      });
      expect(home.timelineBanners.single.webKind, MediaKind.video);
      expect(home.heroBanners, isEmpty);
    });

    test('hero / login envelopes', () {
      expect(
        heroBannerFromResponse({
          'data': [
            {'webBanner': 'w', 'mobileBanner': 'm'},
          ],
        })!.mobileFirst,
        'm',
      );
      expect(heroBannerFromResponse({'data': []}), isNull);
      expect(
        loginBannerFromResponse({
          'data': {'webBanner': 'l.png'},
        })!.webBanner,
        'l.png',
      );
      expect(loginBannerFromResponse(null), isNull);
      expect(loginBannerFromResponse({'success': true, 'data': null}), isNull);
      expect(homeBannersFromResponse(null).heroBanners, isEmpty);
    });

    test('product summary ids, image and in_stock default', () {
      final p = productsFromResponse({
        'data': [
          {
            '_id': 'db1',
            'product_id': 'P1',
            'mainimage': 'a.jpg',
            'sale_price': '499',
          },
          'garbage',
        ],
      }).single;
      expect(p.dbId, 'db1');
      expect(p.productId, 'P1');
      expect(p.mainimage, 'a.jpg');
      expect(p.salePrice, 499);
      expect(p.inStock, isTrue);
    });

    test('product detail media', () {
      final d = ApiProductDetailMedia.fromJson({
        'mainimage': 'm.jpg',
        'images': ['m.jpg', 'b.jpg', null, ''],
        'product_video_url': 'v.mp4',
        'ColorProducts': [
          {'product_id': 'C1', 'mainimage': 'c.jpg'},
        ],
        'size_chart': 's.png',
      });
      expect(d.gallery, ['m.jpg', 'b.jpg']);
      expect(d.hasVideo, isTrue);
      expect(d.colorProducts.single.mainimage, 'c.jpg');
      expect(d.relatedProducts, isEmpty);
      expect(d.sizeChart, 's.png');
      expect(ApiProductDetailMedia.fromJson({}).gallery, isEmpty);
    });

    test('orders, trending, support thread, reviews', () {
      final lines = orderLinesFromJson({
        'product_details': [
          {'line_item_id': 'L1', 'mainimage': 'o.jpg'},
          {'line_item_id': 'L2'},
        ],
      });
      expect(lines.map((l) => l.lineItemId), ['L1', 'L2']);
      expect(lines[1].mainimage, '');

      final t = trendingVideosFromResponse({
        'data': [
          {
            'videoKey': 'v.mp4',
            'linkedProduct': {'product_id': 'P9'},
          },
          {'videoKey': 'w.mp4', 'linkedProduct': 'abc'},
        ],
      });
      expect(t[0].linkedProduct!.productId, 'P9');
      expect(t[1].linkedProductRef, 'abc');

      expect(
        supportThreadImagesFromResponse({
          'data': {
            'thread': [
              {
                'imageKeys': ['a.jpg'],
              },
              {},
            ],
          },
        }),
        [
          ['a.jpg'],
          <String>[],
        ],
      );
      expect(
        reviewerProfilesFromResponse({
          'data': [
            {'profile': 'p.jpg'},
            {},
          ],
        }),
        ['p.jpg', null],
      );
    });
  });

  test('upload rules', () {
    expect(MediaUploadRules.validateProfileImage('a.WEBP', 1000), isNull);
    expect(MediaUploadRules.validateProfileImage('a.gif', 1000), isNotNull);
    expect(
      MediaUploadRules.validateProfileImage('a.jpg', 1024 * 1024 + 1),
      isNotNull,
    );
    expect(MediaUploadRules.validateSupportImageCount(3), isNull);
    expect(MediaUploadRules.validateSupportImageCount(4), isNotNull);
  });

  test('default image base resolves live-style keys', () {
    expect(
      buildImageUrl('products/a.webp'),
      'https://nexstylonew.s3.us-east-1.amazonaws.com/products/a.webp',
    );
  });

  testWidgets('ProductImage / AppMedia never throw on bad values', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SizedBox(height: 50, child: ProductImage(assetPath: '')),
            SizedBox(height: 50, child: ProductImage(assetPath: '   ')),
            SizedBox(height: 50, child: AppMedia(value: null)),
            SizedBox(height: 50, child: AppMedia(value: 123)),
          ],
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.byIcon(Icons.checkroom_rounded), findsNWidgets(4));
  });
}
