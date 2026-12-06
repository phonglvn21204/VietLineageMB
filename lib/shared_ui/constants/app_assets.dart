import 'package:flutter/material.dart';

/// Central references for icons and bundled assets.
abstract final class AppAssets {
  static const brandLogo = 'assets/brand/stitch-logo.png';
  // Secondary Web vector reference; the primary logo remains brandLogo.
  static const brandLogoVectorReference = 'assets/brand/logo.svg';
  static const fontFamily = 'Be Vietnam Pro';
  static const notificationsIcon = Icons.notifications_outlined;
  static const filterIcon = Icons.tune;
  static const clockIcon = Icons.schedule;
  static const locationIcon = Icons.location_on_outlined;
  static const brandIcon = Icons.account_tree_outlined;
  static const clanIcon = Icons.groups_outlined;
  static const homeIcon = Icons.home_outlined;
  static const treeIcon = Icons.account_tree_outlined;
  static const eventIcon = Icons.event_outlined;
  static const profileIcon = Icons.person_outline;
  static const logoutIcon = Icons.logout;
  static const emailIcon = Icons.email_outlined;
  static const passwordIcon = Icons.lock_outline;
  static const showPasswordIcon = Icons.visibility;
  static const hidePasswordIcon = Icons.visibility_off;
  static const nextIcon = Icons.chevron_right;
  static const refreshIcon = Icons.refresh;
  static const libraryIcon = Icons.photo_library_outlined;
  static const restorePhotoIcon = Icons.auto_fix_high_outlined;
  static const noticesIcon = Icons.notifications_outlined;
  static const feedbackIcon = Icons.rate_review_outlined;
  static const searchIcon = Icons.search;
  static const clearSearchIcon = Icons.close;
  static const noticeReadIcon = Icons.mark_email_read_outlined;
  static const markNoticeReadIcon = Icons.done;
  static const photoIcon = Icons.image_outlined;
  static const familyMemoryPhoto = 'assets/heritage/ceremony-01.jpg';
  static const templePhoto = 'assets/heritage/stitch-hero-temple.jpg';
  static const housePhoto = 'assets/heritage/stitch-login-house.jpg';
  // This Web illustration contains a website preview, not an AI result.
  static const familyWebsitePreview =
      'assets/heritage/stitch-family-memory.jpg';
  static const ceremonyPhoto02 = 'assets/heritage/ceremony-02.jpg';
  static const ceremonyPhoto03 = 'assets/heritage/ceremony-03.jpg';

  static const backIcon = Icons.arrow_back;
}
