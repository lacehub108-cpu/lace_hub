import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// અહીં 'hide AuthProvider' ઉમેર્યું છે જેથી ફાયરબેઝનું AuthProvider કન્ફ્લિક્ટ ના કરે
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../providers/auth_provider.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/help_support.dart';
import '../screens/auth/login_screen.dart';
import '../screens/customer/customer_home.dart';
import '../screens/admin/whatsapp_setting_screen.dart';
import '../screens/admin/admin_setting_screen.dart';
import '../screens/admin/admin_order_history_screen.dart';

List<PopupMenuEntry<String>> buildMenuItems(bool isAdmin) {
  if (isAdmin) {
    return const [
      PopupMenuItem(value: 'whatsapp_setting', child: Text('1. WhatsApp Setting')),
      PopupMenuItem(value: 'admin_setting', child: Text('2. Admin Setting')),
      PopupMenuItem(value: 'order_history', child: Text('3. My Order History')),
      PopupMenuItem(value: 'logout', child: Text('4. Logout')),
    ];
  }

  return const [
    PopupMenuItem(value: 'settings', child: Text('Setting')),
    PopupMenuItem(value: 'help', child: Text('Help & Support')),
    PopupMenuItem(value: 'admin_login', child: Text('Admin Login')),
  ];
}

Future<void> handleMenu(BuildContext context, String value, bool isAdmin) async {
  if (value == 'whatsapp_setting') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WhatsAppSettingScreen()),
    );
  } else if (value == 'admin_setting') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminSettingScreen()),
    );
  } else if (value == 'order_history') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminOrderHistoryScreen()),
    );
  } else if (value == 'logout') {
    // અહીં હવે ઓથેન્ટિકેશનમાં કોઈ કન્ફ્લિક્ટ નહીં થાય
    await context.read<AuthProvider>().logout();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const CustomerHome()),
        (route) => false,
      );
    }
  } else if (value == 'settings') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  } else if (value == 'help') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
    );
  } else if (value == 'admin_login') {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }
}