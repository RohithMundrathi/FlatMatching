// lib/presentation/widgets/app_icons.dart
//
// Drop-in replacement for lucide_icons package.
// Maps every Lucide icon used in this project to its Material Icons equivalent.
// Eliminates the ~2 MB lucide_icons icon-font from the APK.

import 'package:flutter/material.dart';

abstract final class AppIcons {
  // ── Navigation / App sections ──────────────────────────────────────────────
  static const IconData layoutDashboard   = Icons.dashboard_outlined;
  static const IconData home              = Icons.home_outlined;
  static const IconData building          = Icons.business_outlined;
  static const IconData building2         = Icons.apartment_outlined;
  static const IconData users             = Icons.people_outline;
  static const IconData settings          = Icons.settings_outlined;
  static const IconData mapPin            = Icons.location_on_outlined;
  static const IconData layers            = Icons.layers_outlined;
  static const IconData fileText          = Icons.description_outlined;
  static const IconData handshake         = Icons.handshake_outlined;

  // ── Charts & Analytics ────────────────────────────────────────────────────
  static const IconData barChart2         = Icons.bar_chart_outlined;
  static const IconData barChart3         = Icons.bar_chart_outlined;
  static const IconData pieChart          = Icons.pie_chart_outline;
  static const IconData activity          = Icons.show_chart_outlined;
  static const IconData trendingUp        = Icons.trending_up_outlined;
  static const IconData trendingDown      = Icons.trending_down_outlined;

  // ── Premium / Special ─────────────────────────────────────────────────────
  static const IconData sparkles          = Icons.auto_awesome_outlined;
  static const IconData zap               = Icons.bolt_outlined;
  static const IconData shieldCheck       = Icons.verified_user_outlined;
  static const IconData userCog           = Icons.manage_accounts_outlined;

  // ── CRUD Actions ──────────────────────────────────────────────────────────
  static const IconData plus              = Icons.add;
  static const IconData plusCircle        = Icons.add_circle_outline;
  static const IconData pencil            = Icons.edit_outlined;
  static const IconData edit              = Icons.edit_outlined;
  static const IconData edit2             = Icons.edit_outlined;
  static const IconData edit3             = Icons.edit_outlined;
  static const IconData trash             = Icons.delete_outline;
  static const IconData trash2            = Icons.delete_outline;
  static const IconData save              = Icons.save_outlined;
  static const IconData copy              = Icons.copy_outlined;
  static const IconData filePlus          = Icons.note_add_outlined;
  static const IconData receiptText       = Icons.receipt_long_outlined;
  static const IconData clipboardList     = Icons.assignment_outlined;

  // ── File / Media ──────────────────────────────────────────────────────────
  static const IconData download          = Icons.download_outlined;
  static const IconData upload            = Icons.upload_outlined;
  static const IconData share             = Icons.share_outlined;
  static const IconData sendHorizontal    = Icons.send_outlined;
  static const IconData print             = Icons.print_outlined;
  static const IconData externalLink      = Icons.open_in_new_outlined;
  static const IconData link              = Icons.link_outlined;
  static const IconData link2             = Icons.link_outlined;

  // ── Search / Filter / View ────────────────────────────────────────────────
  static const IconData search            = Icons.search_outlined;
  static const IconData filter            = Icons.filter_list_outlined;
  static const IconData list              = Icons.list_outlined;
  static const IconData layoutGrid        = Icons.grid_view_outlined;
  static const IconData refreshCw         = Icons.refresh_outlined;

  // ── Status / Feedback ─────────────────────────────────────────────────────
  static const IconData checkCircle       = Icons.check_circle_outline;
  static const IconData checkCircle2      = Icons.check_circle_outline;
  static const IconData check             = Icons.check_outlined;
  static const IconData alertCircle       = Icons.error_outline;
  static const IconData alertTriangle     = Icons.warning_amber_outlined;
  static const IconData info              = Icons.info_outline;
  static const IconData xCircle           = Icons.cancel_outlined;
  static const IconData x                 = Icons.close;
  static const IconData loader2           = Icons.hourglass_empty_outlined;

  // ── UI Controls ───────────────────────────────────────────────────────────
  static const IconData chevronDown       = Icons.keyboard_arrow_down_outlined;
  static const IconData chevronUp         = Icons.keyboard_arrow_up_outlined;
  static const IconData chevronLeft       = Icons.keyboard_arrow_left_outlined;
  static const IconData chevronRight      = Icons.keyboard_arrow_right_outlined;
  static const IconData arrowLeft         = Icons.arrow_back_outlined;
  static const IconData arrowRight        = Icons.arrow_forward_outlined;
  static const IconData arrowUpDown       = Icons.swap_vert_outlined;
  static const IconData menu              = Icons.menu_outlined;
  static const IconData moreVertical      = Icons.more_vert_outlined;
  static const IconData moreHorizontal    = Icons.more_horiz_outlined;
  static const IconData eye               = Icons.visibility_outlined;
  static const IconData eyeOff            = Icons.visibility_off_outlined;
  static const IconData logOut            = Icons.logout_outlined;

  // ── Person / Contact ──────────────────────────────────────────────────────
  static const IconData user              = Icons.person_outline;
  static const IconData userCheck         = Icons.person_outlined;
  static const IconData userPlus          = Icons.person_add_outlined;
  static const IconData phone             = Icons.phone_outlined;
  static const IconData mail              = Icons.mail_outline;
  static const IconData smartphone        = Icons.smartphone_outlined;
  static const IconData bell              = Icons.notifications_none_outlined;

  // ── Finance / Data ────────────────────────────────────────────────────────
  static const IconData dollarSign        = Icons.attach_money_outlined;
  static const IconData indianRupee       = Icons.currency_rupee_outlined;
  static const IconData wallet            = Icons.account_balance_wallet_outlined;
  static const IconData tag               = Icons.label_outline;
  static const IconData star              = Icons.star_outline;
  static const IconData starFull          = Icons.star;
  static const IconData calendar          = Icons.calendar_today_outlined;
  static const IconData clock             = Icons.access_time_outlined;

  // ── Settings / Preferences ────────────────────────────────────────────────
  static const IconData lock              = Icons.lock_outline;
  static const IconData palette           = Icons.palette_outlined;
  static const IconData helpCircle        = Icons.help_outline;

  // ── Real-estate specific ──────────────────────────────────────────────────
  static const IconData bed               = Icons.bed_outlined;
  static const IconData bath              = Icons.bathroom_outlined;
  static const IconData maximize2         = Icons.open_in_full_outlined;
  static const IconData squareFootage     = Icons.square_foot_outlined;
}
