import 'package:flutter/material.dart';
import '../core/constants/app_assets.dart';
import '../models/product_model.dart';
import '../models/product_variant_model.dart';

/// Shop filter categories (order matters — drives the chip row).
const List<String> kCategories = [
  'All',
  'Women',
  'Men',
  'Topwear',
  'Bottomwear',
  'Dresses',
  kTrendyTopsCategory,
];

/// Promotional collection used by the TRENDY30 offer (Phase 3).
const String kTrendyTopsCategory = 'Trendy Tops';

// Shared colour swatches.
const _beige = ColorOption('Beige', 0xFFE4D8C4);
const _olive = ColorOption('Olive Green', 0xFF5C6650);
const _lightBlue = ColorOption('Light Blue', 0xFFA9C2DB);
const _black = ColorOption('Black', 0xFF1A1A1A);
const _pink = ColorOption('Pink', 0xFFE7B6C6);
const _navy = ColorOption('Navy Blue', 0xFF26324A);
const _white = ColorOption('White', 0xFFF3F1EC);
const _tan = ColorOption('Tan', 0xFFC9A87C);
const _denim = ColorOption('Denim Blue', 0xFF3E5C7E);
const _sage = ColorOption('Sage Green', 0xFF9DB58E);
// Search / category screens (14–17).
const _grey = ColorOption('Grey', 0xFF7B7D82);
const _lavender = ColorOption('Lavender', 0xFFCFA8EE);
const _maroon = ColorOption('Maroon', 0xFF6E1F2A);
const _oliveTee = ColorOption('Olive', 0xFF5E6E4A);
const _bottleGreen = ColorOption('Bottle Green', 0xFF1F4D36);
const _blueCheck = ColorOption('Blue Check', 0xFF5E7FB0);

const _apparelSizes = ['S', 'M', 'L', 'XL', 'XXL'];
const _womenSizes = ['XS', 'S', 'M', 'L', 'XL'];
const _kidsSizes = ['2-3Y', '4-5Y', '6-7Y', '8-9Y'];
const _bottomSizes = ['30', '32', '34', '36', '38'];
const _shoeSizes = ['6', '7', '8', '9', '10', '11'];
const _oneSize = ['One Size'];

const _careText =
    'Machine wash cold with like colours. Do not bleach. Tumble dry low. '
    'Warm iron if needed. Do not dry clean.';
const _sizeFitText =
    'Regular fit. Model is 6\'1" and wears size M. For a relaxed fit, we '
    'recommend sizing up. Refer to the size guide for exact measurements.';
const _shippingText =
    'Free delivery on orders above ₹999. Easy 7-day returns and exchanges. '
    'Cash on Delivery available. Usually ships within 24 hours.';

const _linenFeatures = [
  ProductFeature(Icons.air_rounded, 'Breathable Fabric'),
  ProductFeature(Icons.eco_outlined, 'Lightweight'),
  ProductFeature(Icons.workspace_premium_outlined, 'Premium Linen'),
  ProductFeature(Icons.spa_outlined, 'Soft & Comfortable'),
];

const _basicFeatures = [
  ProductFeature(Icons.verified_outlined, 'Premium Quality'),
  ProductFeature(Icons.eco_outlined, 'Lightweight'),
  ProductFeature(Icons.local_laundry_service_outlined, 'Easy Care'),
  ProductFeature(Icons.spa_outlined, 'Soft & Comfortable'),
];

const _linenReviews = [
  Review(
    author: 'Rohan S.',
    rating: 5,
    date: '2 weeks ago',
    text:
        'Great fit and amazing fabric quality. Perfect for both casual and '
        'office wear. Highly recommended!',
  ),
  Review(
    author: 'Aditya M.',
    rating: 4,
    date: '1 month ago',
    text:
        'Lovely linen, very breathable for Indian summers. Slightly loose '
        'around the shoulders but overall happy.',
  ),
  Review(
    author: 'Karan P.',
    rating: 5,
    date: '1 month ago',
    text: 'Premium feel at this price. Colour is exactly as shown.',
    verified: false,
  ),
];

Map<String, String> _infoSections(String details) => {
  'Product Details': details,
  'Material & Care': _careText,
  'Size & Fit': _sizeFitText,
  'Shipping & Returns': _shippingText,
};

/// Look up a product by id across the mock catalogue.
Product? productById(String id) {
  for (final p in kMockProducts) {
    if (p.id == id) return p;
  }
  return null;
}

/// The full mock catalogue. The shop toolbar count is derived from this list.
final List<Product> kMockProducts = [
  Product(
    id: 'p_linen_shirt',
    name: 'Linen Shirt',
    subtitle: "Men's Regular Fit Linen Shirt",
    categories: {'Men', 'Topwear'},
    type: 'Shirts',
    style: 'Solid',
    arrivalRank: 1,
    tags: ['linen', 'casual', 'summer'],
    priceP: 149900,
    mrpP: 199900,
    images: [
      AppAssets.linenShirtM,
      AppAssets.linenShirtW,
      AppAssets.stripedShirt,
      AppAssets.solidShirt,
      AppAssets.cottonShirt,
    ],
    colors: const [_beige, _olive, _lightBlue, _black, _pink, _navy],
    sizes: _apparelSizes,
    unavailableVariants: const {'Pink|XXL', 'Navy Blue|XXL', 'Light Blue|S'},
    rating: 4.5,
    reviewCount: 2300,
    monthlyBought: 10000,
    bestseller: true,
    description:
        'Elevate your everyday style with this premium linen shirt. Crafted '
        'from breathable fabric, it keeps you comfortable all day while giving '
        'you a sharp, modern look.',
    features: _linenFeatures,
    infoSections: _infoSections(
      'Elevate your everyday style with this premium linen shirt. Crafted '
      'from breathable fabric, it keeps you comfortable all day while giving '
      'you a sharp, modern look.',
    ),
    reviews: _linenReviews,
    ratingDistribution: const RatingDistribution(
      five: 68,
      four: 20,
      three: 8,
      two: 3,
      one: 1,
    ),
  ),
  Product(
    id: 'p_polo_tshirt',
    name: 'Polo T-Shirt',
    subtitle: "Men's Cotton Polo T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Polo',
    arrivalRank: 2,
    tags: ['polo', 'collar'],
    priceP: 129900,
    mrpP: 179900,
    images: [AppAssets.poloTshirt],
    colors: const [_olive, _black, _navy, _white],
    sizes: _apparelSizes,
    rating: 4.4,
    reviewCount: 1180,
    monthlyBought: 5000,
    description:
        'A timeless cotton polo with a soft waffle-knit texture. Smart enough '
        'for work, relaxed enough for the weekend.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A timeless cotton polo with a soft waffle-knit texture. Smart enough '
      'for work, relaxed enough for the weekend.',
    ),
    reviews: _linenReviews.sublist(0, 2),
  ),
  Product(
    id: 'p_wide_leg_trouser',
    name: 'Wide Leg Trouser',
    subtitle: "Women's High-Waist Trouser",
    categories: {'Women', 'Bottomwear'},
    type: 'Trousers',
    arrivalRank: 3,
    tags: ['pants', 'formal'],
    priceP: 179900,
    mrpP: 249900,
    images: [AppAssets.wideLegTrouser],
    colors: const [_beige, _black, _navy],
    sizes: _bottomSizes,
    rating: 4.6,
    reviewCount: 860,
    monthlyBought: 3000,
    description:
        'Flowy wide-leg trousers with a flattering high waist. Tailored drape '
        'that moves beautifully from desk to dinner.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Flowy wide-leg trousers with a flattering high waist. Tailored drape '
      'that moves beautifully from desk to dinner.',
    ),
    reviews: _linenReviews.sublist(0, 2),
  ),
  Product(
    id: 'p_classic_sneakers',
    name: 'Classic Sneakers',
    subtitle: 'Unisex Low-Top Sneakers',
    categories: {'Men', 'Women'},
    type: 'Footwear',
    arrivalRank: 4,
    tags: ['sneakers', 'shoes', 'casual'],
    priceP: 249900,
    mrpP: 349900,
    images: [AppAssets.classicSneakers],
    colors: const [_white, _black],
    sizes: _shoeSizes,
    rating: 4.7,
    reviewCount: 2040,
    monthlyBought: 8000,
    bestseller: true,
    description:
        'Minimal low-top sneakers in premium leather. A clean silhouette that '
        'pairs with everything in your wardrobe.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Minimal low-top sneakers in premium leather. A clean silhouette that '
      'pairs with everything in your wardrobe.',
    ),
    reviews: _linenReviews.sublist(0, 2),
  ),
  Product(
    id: 'p_black_dress',
    name: 'Black Dress',
    subtitle: "Women's Bodycon Dress",
    categories: {'Women', 'Dresses'},
    type: 'Dresses',
    style: 'Solid',
    arrivalRank: 5,
    tags: ['party', 'evening'],
    priceP: 189900,
    mrpP: 299900,
    images: [AppAssets.blackDress],
    colors: const [_black, _navy, _pink],
    sizes: _apparelSizes,
    rating: 4.5,
    reviewCount: 640,
    monthlyBought: 2500,
    description:
        'A sculpted bodycon dress with square neckline and puff sleeves. '
        'Effortlessly elegant for every occasion.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A sculpted bodycon dress with square neckline and puff sleeves. '
      'Effortlessly elegant for every occasion.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_striped_shirt',
    name: 'Striped Shirt',
    subtitle: "Men's Striped Casual Shirt",
    categories: {'Men', 'Topwear'},
    type: 'Shirts',
    style: 'Striped',
    arrivalRank: 6,
    tags: ['stripes', 'casual'],
    priceP: 139900,
    mrpP: 189900,
    images: [AppAssets.stripedShirt],
    colors: const [_white, _navy, _olive],
    sizes: _apparelSizes,
    rating: 4.3,
    reviewCount: 410,
    description:
        'Relaxed vertical-stripe shirt in soft cotton. A laid-back staple with '
        'a crisp, put-together finish.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Relaxed vertical-stripe shirt in soft cotton. A laid-back staple with '
      'a crisp, put-together finish.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_cotton_shirt',
    name: 'Cotton Shirt',
    subtitle: "Men's Slim Fit Shirt",
    categories: {'Men', 'Topwear'},
    type: 'Shirts',
    style: 'Solid',
    arrivalRank: 7,
    tags: ['cotton', 'casual'],
    priceP: 129900,
    mrpP: 179900,
    images: [AppAssets.cottonShirt],
    colors: const [_olive, _white, _black, _navy],
    sizes: _apparelSizes,
    rating: 4.4,
    reviewCount: 520,
    description:
        'A versatile slim-fit cotton shirt that layers effortlessly. Breathable '
        'and comfortable for all-day wear.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A versatile slim-fit cotton shirt that layers effortlessly. '
      'Breathable and comfortable for all-day wear.',
    ),
    reviews: _linenReviews.sublist(0, 2),
  ),
  Product(
    id: 'p_regular_trousers',
    name: 'Regular Fit Trousers',
    subtitle: "Men's Casual Trousers",
    categories: {'Men', 'Bottomwear'},
    type: 'Trousers',
    arrivalRank: 8,
    tags: ['pants', 'chinos', 'formal'],
    priceP: 159900,
    mrpP: 249900,
    images: [AppAssets.regularTrousers],
    colors: const [_black, _beige, _navy],
    sizes: _bottomSizes,
    rating: 4.5,
    reviewCount: 730,
    description:
        'Clean, tailored trousers with just the right amount of stretch. A '
        'wardrobe workhorse for work and weekends.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Clean, tailored trousers with just the right amount of stretch. A '
      'wardrobe workhorse for work and weekends.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_jeans',
    name: 'Slim Fit Jeans',
    subtitle: "Men's Stretch Denim Jeans",
    categories: {'Men', 'Bottomwear'},
    type: 'Jeans',
    arrivalRank: 9,
    tags: ['denim', 'pants'],
    priceP: 159900,
    mrpP: 229900,
    images: [AppAssets.jeans],
    colors: const [_denim, _black],
    sizes: _bottomSizes,
    rating: 4.4,
    reviewCount: 980,
    description:
        'Everyday slim-fit jeans in comfort-stretch denim. Holds its shape '
        'wash after wash.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Everyday slim-fit jeans in comfort-stretch denim. Holds its shape '
      'wash after wash.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_solid_shirt',
    name: 'Solid Shirt',
    subtitle: "Men's Solid Casual Shirt",
    categories: {'Men', 'Topwear'},
    type: 'Shirts',
    style: 'Solid',
    arrivalRank: 10,
    tags: ['formal', 'office'],
    priceP: 129900,
    mrpP: 179900,
    images: [AppAssets.solidShirt],
    colors: const [_white, _beige, _lightBlue],
    sizes: _apparelSizes,
    rating: 4.2,
    reviewCount: 300,
    description:
        'A clean solid shirt that goes with everything. Soft handfeel and a '
        'modern regular fit.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A clean solid shirt that goes with everything. Soft handfeel and a '
      'modern regular fit.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_oversized_shirt',
    name: 'Oversized Shirt',
    subtitle: "Men's Oversized Shirt",
    categories: {'Men', 'Topwear'},
    type: 'Shirts',
    style: 'Oversized',
    arrivalRank: 11,
    tags: ['relaxed', 'casual'],
    priceP: 169900,
    mrpP: 249900,
    images: [AppAssets.stripedShirt],
    colors: const [_black, _olive, _white],
    sizes: _apparelSizes,
    rating: 4.5,
    reviewCount: 450,
    description:
        'Drop-shoulder oversized shirt for an easy, street-ready look. Soft '
        'twill that drapes just right.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Drop-shoulder oversized shirt for an easy, street-ready look. Soft '
      'twill that drapes just right.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_pink_dress',
    name: 'Floral Maxi Dress',
    subtitle: "Women's Floral Maxi Dress",
    categories: {'Women', 'Dresses'},
    type: 'Dresses',
    style: 'Printed',
    label: ProductLabel.trending,
    arrivalRank: 12,
    tags: ['floral', 'maxi', 'summer'],
    priceP: 219900,
    mrpP: 319900,
    images: [AppAssets.pinkDress],
    colors: const [_pink, _beige],
    sizes: _apparelSizes,
    rating: 4.6,
    reviewCount: 520,
    monthlyBought: 2000,
    description:
        'A flowing floral maxi with a flattering V-neck. Light, airy and made '
        'for sunny days.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A flowing floral maxi with a flattering V-neck. Light, airy and made '
      'for sunny days.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_handbag',
    name: 'Leather Handbag',
    subtitle: "Women's Structured Tote",
    categories: {'Women'},
    type: 'Bags',
    arrivalRank: 13,
    tags: ['bag', 'purse', 'leather'],
    priceP: 299900,
    mrpP: 449900,
    images: [AppAssets.handbag],
    colors: const [_tan, _black],
    sizes: _oneSize,
    rating: 4.7,
    reviewCount: 340,
    description:
        'A structured tote in premium vegan leather. Roomy, refined and ready '
        'for everyday carry.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A structured tote in premium vegan leather. Roomy, refined and ready '
      'for everyday carry.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_black_tee',
    name: 'Cotton T-Shirt',
    subtitle: "Men's Crew Neck T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Solid',
    label: ProductLabel.limitedStock,
    arrivalRank: 14,
    tags: ['cotton', 'basic', 'crew neck'],
    priceP: 79900,
    mrpP: 119900,
    images: [AppAssets.blackTee],
    colors: const [_black, _white, _navy, _olive],
    sizes: _apparelSizes,
    rating: 4.3,
    reviewCount: 1500,
    monthlyBought: 6000,
    description:
        'The essential crew-neck tee in premium combed cotton. Soft, durable '
        'and endlessly versatile.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'The essential crew-neck tee in premium combed cotton. Soft, durable '
      'and endlessly versatile.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_cap',
    name: 'Baseball Cap',
    subtitle: 'Classic Adjustable Cap',
    categories: {'Men', 'Women'},
    type: 'Accessories',
    arrivalRank: 15,
    tags: ['cap', 'hat'],
    priceP: 69900,
    mrpP: 99900,
    images: [AppAssets.blackCap],
    colors: const [_black, _beige, _navy],
    sizes: _oneSize,
    rating: 4.2,
    reviewCount: 210,
    description:
        'A clean six-panel cap with an adjustable strap. Finishes any casual '
        'look.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'A clean six-panel cap with an adjustable strap. Finishes any casual '
      'look.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_sunglasses',
    name: 'Sunglasses',
    subtitle: 'UV-Protected Sunglasses',
    categories: {'Men', 'Women'},
    type: 'Accessories',
    arrivalRank: 16,
    tags: ['eyewear', 'shades'],
    priceP: 149900,
    mrpP: 229900,
    images: [AppAssets.sunglasses],
    colors: const [_black, _tan],
    sizes: _oneSize,
    rating: 4.5,
    reviewCount: 420,
    description:
        'Timeless frames with 100% UV protection and polarised lenses. '
        'Lightweight all-day comfort.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Timeless frames with 100% UV protection and polarised lenses. '
      'Lightweight all-day comfort.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_sandals',
    name: 'Flat Sandals',
    subtitle: "Women's Strappy Flat Sandals",
    categories: {'Women'},
    type: 'Footwear',
    arrivalRank: 17,
    tags: ['shoes', 'sandals', 'flats'],
    priceP: 129900,
    mrpP: 199900,
    images: [AppAssets.blackSandals],
    colors: const [_black, _tan],
    sizes: _shoeSizes,
    rating: 4.4,
    reviewCount: 280,
    description:
        'Minimal strappy flats with a cushioned footbed. Comfort that goes '
        'the distance.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Minimal strappy flats with a cushioned footbed. Comfort that goes '
      'the distance.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_puff_sleeve_top',
    name: 'Puff Sleeve Top',
    subtitle: "Women's Peplum Puff Sleeve Top",
    categories: {'Women', 'Topwear', kTrendyTopsCategory},
    type: 'Tops',
    arrivalRank: 18,
    tags: ['top', 'trendy'],
    priceP: 69900,
    mrpP: 99900,
    images: [AppAssets.puffSleeveTop],
    colors: const [_white],
    sizes: _apparelSizes,
    rating: 4.4,
    reviewCount: 320,
    description:
        'Airy cotton-blend top with puff sleeves and a soft peplum hem.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Airy cotton-blend top with puff sleeves and a soft peplum hem.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_square_neck_top',
    name: 'Square Neck Top',
    subtitle: "Women's Square Neck Crop Top",
    categories: {'Women', 'Topwear', kTrendyTopsCategory},
    type: 'Tops',
    arrivalRank: 19,
    tags: ['top', 'trendy'],
    priceP: 74900,
    mrpP: 109900,
    images: [AppAssets.squareNeckTop],
    colors: const [_pink],
    sizes: _apparelSizes,
    rating: 4.5,
    reviewCount: 410,
    description: 'Fitted square-neck crop top with gathered puff sleeves.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Fitted square-neck crop top with gathered puff sleeves.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_ruched_top',
    name: 'Ruched Top',
    subtitle: "Women's Ruched Front Crop Top",
    categories: {'Women', 'Topwear', kTrendyTopsCategory},
    type: 'Tops',
    arrivalRank: 20,
    tags: ['top', 'trendy', 'crop'],
    priceP: 79900,
    mrpP: 119900,
    images: [AppAssets.ruchedTop],
    colors: const [_sage],
    sizes: _apparelSizes,
    rating: 4.3,
    reviewCount: 275,
    description:
        'Ruched-front crop top with a sweetheart neckline and puff sleeves.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Ruched-front crop top with a sweetheart neckline and puff sleeves.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  // ---- Search & category screens (14–17): T-shirt range + kids -------
  Product(
    id: 'p_tee_solid_crew',
    name: 'Solid Crew Neck T-Shirt',
    subtitle: "Men's Regular Fit Crew Neck T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Solid',
    arrivalRank: 40,
    tags: ['crew neck', 'basic', 'cotton', 'casual'],
    priceP: 69900,
    mrpP: 99900,
    images: [AppAssets.teeSolidCrew],
    colors: const [_black, _white, _grey, _navy, _oliveTee, _beige, _maroon],
    sizes: _apparelSizes,
    rating: 4.5,
    reviewCount: 1200,
    monthlyBought: 9000,
    bestseller: true,
    description: 'Everyday crew neck T-shirt in soft 180 GSM combed cotton.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Everyday crew neck T-shirt in soft 180 GSM combed cotton.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_oversized_women',
    name: 'Oversized T-Shirt',
    subtitle: "Women's Oversized Drop-Shoulder T-Shirt",
    categories: {'Women', 'Topwear'},
    type: 'T-shirts',
    style: 'Oversized',
    label: ProductLabel.trending,
    arrivalRank: 38,
    tags: ['oversized', 'relaxed', 'casual'],
    priceP: 79900,
    mrpP: 119900,
    images: [AppAssets.teeOversizedWomen],
    colors: const [_white, _pink, _lavender, _sage, _black, _beige],
    sizes: _womenSizes,
    rating: 4.4,
    reviewCount: 892,
    monthlyBought: 4000,
    description:
        'Relaxed drop-shoulder oversized T-shirt in breathable cotton.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Relaxed drop-shoulder oversized T-shirt in breathable cotton.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_graphic',
    name: 'Graphic Print T-Shirt',
    subtitle: "Men's Good Things Take Time Graphic T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Graphic',
    arrivalRank: 36,
    tags: ['graphic', 'print', 'typography', 'casual'],
    priceP: 74900,
    mrpP: 99900,
    images: [AppAssets.teeGraphic],
    colors: const [_oliveTee, _black, _white, _beige, _grey, _navy],
    sizes: _apparelSizes,
    rating: 4.3,
    reviewCount: 645,
    monthlyBought: 3000,
    description:
        'Regular fit cotton T-shirt with a vintage Good Things Take Time graphic.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Regular fit cotton T-shirt with a vintage Good Things Take Time graphic.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_ribbed_crop',
    name: 'Ribbed Crop T-Shirt',
    subtitle: "Women's Ribbed Butterfly Crop T-Shirt",
    categories: {'Women', 'Topwear'},
    type: 'T-shirts',
    style: 'Printed',
    arrivalRank: 37,
    tags: ['crop', 'ribbed', 'butterfly', 'casual'],
    priceP: 69900,
    mrpP: 99900,
    images: [AppAssets.teeRibbedCrop],
    colors: const [_pink, _white, _lavender, _black, _grey, _sage],
    sizes: _womenSizes,
    rating: 4.6,
    reviewCount: 1100,
    monthlyBought: 5000,
    description: 'Fitted ribbed crop T-shirt with a delicate butterfly print.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Fitted ribbed crop T-shirt with a delicate butterfly print.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_oversized_men',
    name: 'Oversized T-Shirt',
    subtitle: "Men's Oversized Cotton T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Oversized',
    label: ProductLabel.newArrival,
    arrivalRank: 45,
    tags: ['oversized', 'relaxed', 'streetwear'],
    priceP: 79900,
    mrpP: 119900,
    images: [AppAssets.teeOversizedMen],
    colors: const [_white, _beige, _sage, _navy, _black, _grey],
    sizes: _apparelSizes,
    rating: 4.4,
    reviewCount: 780,
    monthlyBought: 3500,
    description:
        'Boxy oversized T-shirt with dropped shoulders in heavyweight cotton.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Boxy oversized T-shirt with dropped shoulders in heavyweight cotton.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_printed',
    name: 'Printed T-Shirt',
    subtitle: "Men's Chest Print Cotton T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Printed',
    label: ProductLabel.trending,
    arrivalRank: 39,
    tags: ['print', 'casual', 'summer'],
    priceP: 69900,
    mrpP: 99900,
    images: [AppAssets.teePrinted],
    colors: const [_pink, _white, _lavender, _black, _navy, _grey],
    sizes: _apparelSizes,
    rating: 4.2,
    reviewCount: 410,
    monthlyBought: 2500,
    description: 'Soft cotton T-shirt with a minimal chest print.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Soft cotton T-shirt with a minimal chest print.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_polo_pique',
    name: 'Pique Polo T-Shirt',
    subtitle: "Men's Classic Pique Polo T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Polo',
    arrivalRank: 35,
    tags: ['polo', 'collar', 'smart casual'],
    priceP: 89900,
    mrpP: 129900,
    images: [AppAssets.teePoloNavy],
    colors: const [_navy, _white, _maroon, _bottleGreen, _black, _grey],
    sizes: _apparelSizes,
    rating: 4.5,
    reviewCount: 530,
    monthlyBought: 2800,
    description:
        'Classic pique polo with a ribbed collar and two-button placket.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Classic pique polo with a ribbed collar and two-button placket.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_tee_full_sleeve',
    name: 'Full Sleeve T-Shirt',
    subtitle: "Men's Full Sleeve Crew Neck T-Shirt",
    categories: {'Men', 'Topwear'},
    type: 'T-shirts',
    style: 'Full Sleeve',
    label: ProductLabel.newArrival,
    arrivalRank: 44,
    tags: ['long sleeve', 'full sleeve', 'winter'],
    priceP: 79900,
    mrpP: 119900,
    images: [AppAssets.teeFullSleeve],
    colors: const [_maroon, _white, _grey, _black, _navy, _oliveTee],
    sizes: _apparelSizes,
    rating: 4.3,
    reviewCount: 360,
    monthlyBought: 1800,
    description: 'Full sleeve crew neck T-shirt in a mid-weight cotton jersey.',
    features: _basicFeatures,
    infoSections: _infoSections(
      'Full sleeve crew neck T-shirt in a mid-weight cotton jersey.',
    ),
    reviews: _linenReviews.sublist(0, 1),
  ),
  Product(
    id: 'p_kids_check_shirt',
    name: 'Kids Check Shirt',
    subtitle: "Boys' Cotton Checked Shirt",
    categories: {'Kids', 'Topwear'},
    type: 'Shirts',
    style: 'Checked',
    label: ProductLabel.newArrival,
    arrivalRank: 42,
    tags: ['kids', 'boys', 'check', 'casual'],
    priceP: 59900,
    mrpP: 89900,
    images: [AppAssets.kidsCheckShirt],
    colors: const [_blueCheck],
    sizes: _kidsSizes,
    rating: 4.4,
    reviewCount: 210,
    monthlyBought: 1200,
    description: 'Half sleeve checked cotton shirt for boys.',
    features: _basicFeatures,
    infoSections: _infoSections('Half sleeve checked cotton shirt for boys.'),
    reviews: _linenReviews.sublist(0, 1),
  ),
];
