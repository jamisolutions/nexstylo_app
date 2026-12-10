/// Membership tiers driven by reward points (demo rules).
enum MembershipTier { silver, gold, platinum }

extension MembershipTierX on MembershipTier {
  String get label => switch (this) {
    MembershipTier.silver => 'Silver Tier',
    MembershipTier.gold => 'Gold Tier',
    MembershipTier.platinum => 'Platinum Tier',
  };

  /// Gold from 1,000 points, Platinum from 10,000 (configurable demo rule).
  static MembershipTier forPoints(int points) {
    if (points >= 10000) return MembershipTier.platinum;
    if (points >= 1000) return MembershipTier.gold;
    return MembershipTier.silver;
  }
}

/// The demo customer profile. Fictional data only — no real account exists.
class UserProfile {
  final String name;

  /// 10-digit local mobile number (without +91).
  final String mobile;
  final String email;
  final String? avatarAsset;

  const UserProfile({
    required this.name,
    required this.mobile,
    required this.email,
    this.avatarAsset,
  });

  /// "+91 98765 43210".
  String get displayMobile => formatIndianMobile(mobile);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join().toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? mobile,
    String? email,
    String? avatarAsset,
  }) => UserProfile(
    name: name ?? this.name,
    mobile: mobile ?? this.mobile,
    email: email ?? this.email,
    avatarAsset: avatarAsset ?? this.avatarAsset,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'mobile': mobile,
    'email': email,
    'avatarAsset': avatarAsset,
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    name: j['name'] as String,
    mobile: j['mobile'] as String,
    email: j['email'] as String? ?? '',
    avatarAsset: j['avatarAsset'] as String?,
  );
}

/// "+91 98765 43210" from a 10-digit number.
String formatIndianMobile(String digits) {
  final d = digits.replaceAll(RegExp(r'\D'), '');
  final local = d.length > 10 ? d.substring(d.length - 10) : d;
  if (local.length != 10) return '+91 $local';
  return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
}

/// "+91 98XXX XX210" — masked for OTP screens.
String maskIndianMobile(String digits) {
  final d = digits.replaceAll(RegExp(r'\D'), '');
  if (d.length < 10) return '+91 $d';
  final local = d.substring(d.length - 10);
  return '+91 ${local.substring(0, 2)}XXX XX${local.substring(7)}';
}
