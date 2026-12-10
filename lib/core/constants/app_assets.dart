/// Centralised asset paths. Never hardcode an asset string elsewhere.
class AppAssets {
  AppAssets._();

  static const String _products = 'assets/images/products';

  // Real photo crops from the reference designs.
  static const String linenShirtW = '$_products/linen_shirt_w.png';
  static const String linenShirtM = '$_products/linen_shirt_m.png';
  static const String poloTshirt = '$_products/polo_tshirt.png';
  static const String wideLegTrouser = '$_products/wide_leg_trouser.png';
  static const String classicSneakers = '$_products/classic_sneakers.png';
  static const String blackDress = '$_products/black_dress.png';
  static const String stripedShirt = '$_products/striped_shirt.png';

  // Phase 2: product-only crops from the order / exchange references
  // (8.png, 10.png) replacing the earlier flat placeholders.
  static const String cottonShirt = '$_products/cotton_shirt_photo.png';
  static const String regularTrousers = '$_products/regular_trousers_photo.png';
  static const String pinkDress = '$_products/floral_dress_photo.png';

  // Styled placeholders for secondary catalogue items.
  static const String jeans = '$_products/jeans.png';
  static const String solidShirt = '$_products/solid_shirt.png';
  static const String handbag = '$_products/handbag.png';
  static const String blackTee = '$_products/black_tee.png';
  static const String blackCap = '$_products/black_cap.png';
  static const String sunglasses = '$_products/sunglasses.png';
  static const String blackSandals = '$_products/black_sandals.png';

  // Phase 3: trendy tops collection (crops from 13.png, hearts removed).
  static const String puffSleeveTop = '$_products/puff_sleeve_top.png';
  static const String squareNeckTop = '$_products/square_neck_top.png';
  static const String ruchedTop = '$_products/ruched_top.png';

  // Search & category screens (crops from 14.png / 15.png / 17.png).
  static const String teeSolidCrew = '$_products/tee_solid_crew_black.png';
  static const String teeOversizedWomen =
      '$_products/tee_oversized_white_w.png';
  static const String teeGraphic = '$_products/tee_graphic_olive.png';
  static const String teeRibbedCrop = '$_products/tee_ribbed_crop_pink.png';
  static const String teeOversizedMen = '$_products/tee_oversized_white_m.png';
  static const String teePrinted = '$_products/tee_printed_pink_m.png';
  static const String teePoloNavy = '$_products/tee_polo_navy.png';
  static const String teeFullSleeve = '$_products/tee_full_sleeve_maroon.png';
  static const String kidsCheckShirt = catKids;

  static const String _categories = 'assets/images/categories';
  static const String catMen = '$_categories/cat_men.png';
  static const String catWomen = '$_categories/cat_women.png';
  static const String catKids = '$_categories/cat_kids.png';
  static const String catFootwear = '$_categories/cat_footwear.png';
  static const String catBags = '$_categories/cat_bags.png';
  static const String catAccessories = '$_categories/cat_accessories.png';

  static const String trendyTopsSearchBanner =
      'assets/images/banners/trendy_tops_search.png';
  static const String sneakersSearchBanner =
      'assets/images/banners/sneakers_search.png';
  static const String tshirtsCategoryBanner =
      'assets/images/banners/tshirts_category.png';

  // Reviews & size guide (crops from 20.png / 19.png).
  static const String _reviews = 'assets/images/reviews';
  static const List<String> solidCrewReviewStrip = [
    '$_reviews/rv_strip_1.png',
    '$_reviews/rv_strip_2.png',
    '$_reviews/rv_strip_3.png',
    '$_reviews/rv_strip_4.png',
    '$_reviews/rv_strip_5.png',
  ];
  static const String reviewRahul1 = '$_reviews/rv_rahul_1.png';
  static const String reviewRahul2 = '$_reviews/rv_rahul_2.png';
  static const String reviewRahul3 = '$_reviews/rv_rahul_3.png';
  static const String reviewPriya1 = '$_reviews/rv_priya_1.png';
  static const String reviewPriya2 = '$_reviews/rv_priya_2.png';

  static const String _sizeGuide = 'assets/images/size_guide';
  static const String measureChest = '$_sizeGuide/measure_chest.png';
  static const String measureLength = '$_sizeGuide/measure_length.png';
  static const String measureShoulder = '$_sizeGuide/measure_shoulder.png';
  static const String measureSleeve = '$_sizeGuide/measure_sleeve.png';

  // Phase 3: banners, profile and auth imagery (crops from 11.png / 13.png).
  static const String trendyTopsBanner =
      'assets/images/banners/trendy_tops_model.png';
  static const String profileAvatar = 'assets/images/profile/avatar.png';
  static const String loginBanner = 'assets/images/auth/login_banner.png';
}
