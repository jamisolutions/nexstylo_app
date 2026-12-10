import '../core/constants/app_assets.dart';
import '../models/user_model.dart';

/// Fictional demo customer (reference 11.png, My Account panel).
const UserProfile kDemoUser = UserProfile(
  name: 'Priya Sharma',
  mobile: '9876543210',
  email: 'priya.sharma@example.com',
  avatarAsset: AppAssets.profileAvatar,
);

/// Fixed demonstration OTP — no SMS is ever sent.
const String kDemoOtp = '123456';
