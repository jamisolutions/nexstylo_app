import 'package:intl/intl.dart';
import '../core/constants/app_assets.dart';
import '../models/address_model.dart';
import '../models/checkout_model.dart';
import '../models/order_model.dart';
import 'mock_addresses.dart';

final Address _home = kMockAddresses.first;

PriceBreakdown _bd(List<OrderItem> items, {int coupon = 0}) {
  var mrp = 0, sub = 0, qty = 0;
  for (final i in items) {
    mrp += i.mrpP * i.quantity;
    sub += i.priceP * i.quantity;
    qty += i.quantity;
  }
  const shipping = 0; // all sample orders qualified for free delivery
  return PriceBreakdown(
    itemCount: qty,
    totalMrpP: mrp,
    subtotalP: sub,
    productDiscountP: mrp - sub,
    couponDiscountP: coupon,
    shippingP: shipping,
    totalPayableP: sub - coupon + shipping,
  );
}

OrderItem _item({
  required String id,
  required String name,
  required String subtitle,
  required String image,
  required String color,
  required String size,
  required int priceP,
  required int mrpP,
  int qty = 1,
}) => OrderItem(
  productId: id,
  name: name,
  subtitle: subtitle,
  image: image,
  color: color,
  size: size,
  quantity: qty,
  priceP: priceP,
  mrpP: mrpP,
);

/// Sample order history demonstrating every status (active, delivered,
/// cancelled). Newest orders appear first.
final List<Order> kMockOrders = () {
  final order1Items = [
    _item(
      id: 'p_linen_shirt',
      name: 'Linen Shirt',
      subtitle: "Men's Regular Fit Linen Shirt",
      image: AppAssets.linenShirtM,
      color: 'Beige',
      size: 'M',
      priceP: 149900,
      mrpP: 199900,
    ),
    _item(
      id: 'p_cotton_shirt',
      name: 'Cotton Shirt',
      subtitle: "Men's Slim Fit Shirt",
      image: AppAssets.cottonShirt,
      color: 'Olive Green',
      size: 'L',
      priceP: 129900,
      mrpP: 179900,
    ),
    _item(
      id: 'p_regular_trousers',
      name: 'Regular Fit Trousers',
      subtitle: "Men's Casual Trousers",
      image: AppAssets.regularTrousers,
      color: 'Black',
      size: '32',
      priceP: 159900,
      mrpP: 249900,
    ),
    _item(
      id: 'p_polo_tshirt',
      name: 'Polo T-Shirt',
      subtitle: "Men's Cotton Polo T-Shirt",
      image: AppAssets.poloTshirt,
      color: 'Navy Blue',
      size: 'M',
      priceP: 129900,
      mrpP: 179900,
    ),
  ];

  final order2Items = [
    _item(
      id: 'p_pink_dress',
      name: 'Floral Maxi Dress',
      subtitle: "Women's Floral Maxi Dress",
      image: AppAssets.pinkDress,
      color: 'Pink',
      size: 'M',
      priceP: 219900,
      mrpP: 319900,
    ),
    _item(
      id: 'p_handbag',
      name: 'Leather Handbag',
      subtitle: "Women's Structured Tote",
      image: AppAssets.handbag,
      color: 'Tan',
      size: 'One Size',
      priceP: 299900,
      mrpP: 449900,
    ),
    _item(
      id: 'p_classic_sneakers',
      name: 'Classic Sneakers',
      subtitle: 'Unisex Low-Top Sneakers',
      image: AppAssets.classicSneakers,
      color: 'White',
      size: '8',
      priceP: 249900,
      mrpP: 349900,
    ),
  ];

  final order3Items = [
    _item(
      id: 'p_black_tee',
      name: 'Cotton T-Shirt',
      subtitle: "Men's Crew Neck T-Shirt",
      image: AppAssets.blackTee,
      color: 'Black',
      size: 'L',
      priceP: 79900,
      mrpP: 119900,
    ),
    _item(
      id: 'p_cap',
      name: 'Baseball Cap',
      subtitle: 'Classic Adjustable Cap',
      image: AppAssets.blackCap,
      color: 'Black',
      size: 'One Size',
      priceP: 69900,
      mrpP: 99900,
    ),
  ];

  final order4Items = [
    _item(
      id: 'p_black_dress',
      name: 'Black Dress',
      subtitle: "Women's Bodycon Dress",
      image: AppAssets.blackDress,
      color: 'Black',
      size: 'S',
      priceP: 189900,
      mrpP: 299900,
    ),
    _item(
      id: 'p_sunglasses',
      name: 'Sunglasses',
      subtitle: 'UV-Protected Sunglasses',
      image: AppAssets.sunglasses,
      color: 'Black',
      size: 'One Size',
      priceP: 149900,
      mrpP: 229900,
    ),
    _item(
      id: 'p_sandals',
      name: 'Flat Sandals',
      subtitle: "Women's Strappy Flat Sandals",
      image: AppAssets.blackSandals,
      color: 'Black',
      size: '7',
      priceP: 129900,
      mrpP: 199900,
    ),
  ];

  // A recently delivered order, so the 7-day exchange / return window is
  // open whenever the demo runs. Dates are relative to app start.
  final now = DateTime.now();
  final recentPlaced = DateTime(
    now.year,
    now.month,
    now.day,
    9,
    41,
  ).subtract(const Duration(days: 4));
  final recentDelivered = DateTime(
    now.year,
    now.month,
    now.day,
    14,
    5,
  ).subtract(const Duration(days: 2));
  final recentItems = [order1Items[0], order1Items[1], order1Items[2]];

  final pastExchangeItems = [order1Items[0], order1Items[2]];

  // A just-confirmed order that can still be cancelled (references 25–27).
  final crewPlaced = DateTime(
    now.year,
    now.month,
    now.day,
    9,
    41,
  ).subtract(const Duration(days: 1));
  final crewItems = [
    _item(
      id: 'p_tee_solid_crew',
      name: 'Solid Crew Neck T-Shirt',
      subtitle: "Men's Cotton Crew Neck T-Shirt",
      image: AppAssets.teeSolidCrew,
      color: 'Black',
      size: 'M',
      priceP: 69900,
      mrpP: 99900,
    ),
  ];

  return [
    Order(
      id: 'NEX${DateFormat('yyyyMMdd').format(recentPlaced)}0125',
      placedAt: recentPlaced,
      status: OrderStatus.delivered,
      items: recentItems,
      address: _home,
      paymentLabel: 'UPI (GPay)',
      price: _bd(recentItems),
      deliveredAt: recentDelivered,
    ),
    Order(
      id: 'NEX202409200125',
      placedAt: DateTime(2024, 9, 20, 10, 15),
      status: OrderStatus.delivered,
      items: pastExchangeItems,
      address: _home,
      paymentLabel: 'UPI (GPay)',
      price: _bd(pastExchangeItems),
      deliveredAt: DateTime(2024, 9, 22, 13, 40),
    ),
    Order(
      id: 'NEX202409230125',
      placedAt: DateTime(2024, 9, 23, 9, 41),
      status: OrderStatus.outForDelivery,
      items: order1Items,
      address: _home,
      paymentLabel: 'UPI (GPay)',
      price: _bd(order1Items),
    ),
    Order(
      id: 'NEX202409150678',
      placedAt: DateTime(2024, 9, 15, 14, 20),
      status: OrderStatus.delivered,
      items: order2Items,
      address: _home,
      paymentLabel: 'Credit Card',
      price: _bd(order2Items),
      deliveredAt: DateTime(2024, 9, 18),
    ),
    Order(
      id: 'NEX202409101112',
      placedAt: DateTime(2024, 9, 10, 11, 5),
      status: OrderStatus.cancelled,
      items: order3Items,
      address: _home,
      paymentLabel: 'UPI (PhonePe)',
      price: _bd(order3Items),
      cancelledAt: DateTime(2024, 9, 11),
      refundStatus: 'Payment Refunded',
    ),
    Order(
      id: 'NEX202409010890',
      placedAt: DateTime(2024, 9, 1, 18, 30),
      status: OrderStatus.delivered,
      items: order4Items,
      address: _home,
      paymentLabel: 'COD',
      price: _bd(order4Items),
      deliveredAt: DateTime(2024, 9, 4),
    ),
    // Kept last so kMockOrders.first stays the recently delivered order.
    Order(
      id: 'NEX${DateFormat('yyyyMMdd').format(crewPlaced)}0699',
      placedAt: crewPlaced,
      status: OrderStatus.confirmed,
      items: crewItems,
      address: _home,
      paymentLabel: 'UPI (GPay)',
      price: _bd(crewItems),
    ),
  ];
}();
