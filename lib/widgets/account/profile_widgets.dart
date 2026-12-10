import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/media_url.dart';
import '../../models/user_model.dart';

/// Circular avatar: the profile photo when available, else initials.
class ProfileAvatar extends StatelessWidget {
  final UserProfile? profile;
  final double size;
  const ProfileAvatar({super.key, required this.profile, this.size = 64});

  /// [source] is a bundled asset path or an API `profile` value (S3 key or
  /// URL, resolved via [buildImageUrl]). Anything unusable shows [fallback].
  Widget _image(String? source, Widget fallback) {
    final s = source?.trim() ?? '';
    if (s.isEmpty) return fallback;
    if (s.startsWith('assets/')) {
      return Image.asset(
        s,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    final url = buildImageUrl(s);
    if (url.isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    final asset = profile?.avatarAsset;
    final fallback = Container(
      color: AppColors.lightGrey,
      alignment: Alignment.center,
      child: profile == null
          ? Icon(
              Icons.person_outline_rounded,
              size: size * 0.5,
              color: AppColors.secondaryText,
            )
          : Text(
              profile!.initials,
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: _image(asset, fallback),
      ),
    );
  }
}

/// Avatar, name, mobile and email with an "Edit >" action (Profile top).
class ProfileHeader extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;
  const ProfileHeader({super.key, required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileAvatar(profile: profile),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                profile.displayMobile,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                profile.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Edit profile',
          child: InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(6, 6, 0, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Light gold "NEXSTYLO Member · Gold Tier · 2,450 Points" card.
class MembershipCard extends StatelessWidget {
  final String tierLabel;
  final int points;
  final VoidCallback? onTap;
  const MembershipCard({
    super.key,
    required this.tierLabel,
    required this.points,
    this.onTap,
  });

  static String formatPoints(int p) {
    final s = p.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lightGold,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.membershipGold,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NEXSTYLO Member',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tierLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${formatPoints(points)} Points',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Account menu row: outline icon, title, optional value and chevron.
class ProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;
  final bool destructive;

  const ProfileMenuTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.discountRed : AppColors.primaryText;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: destructive ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  value!,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            if (!destructive)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
              ),
          ],
        ),
      ),
    );
  }
}
