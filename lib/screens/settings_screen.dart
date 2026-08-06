import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:destiny/screens/onboarding_screen.dart';
import 'package:destiny/screens/edit_profile_screen.dart';
import 'package:destiny/screens/contact_screen.dart';
import 'package:destiny/services/revenue_cat_service.dart';
import 'package:destiny/services/analytics_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    AnalyticsService().logSettingsOpened();
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Information'),
          content: const Text(
            'Are you sure you want to delete all your information? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => const OnboardingScreen(),
                  ),
                  (route) => false,
                );
              },
              child: Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red[700],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _launchSubscriptionURL() async {
    final Uri url = Uri.parse('https://support.google.com/googleplay/workflow/9827184?sjid=15877863003605272819-NA');
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildSettingsItem({
    required String title,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            color: textColor ?? Colors.white,
            fontSize: 16,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.grey,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  bool _isRestoring = false;

  Future<void> _restorePurchases() async {
    setState(() => _isRestoring = true);
    
    try {
      final restored = await RevenueCatService().restorePurchases();
      
      if (!mounted) return;
      
      if (restored) {
        // Premium başarıyla geri yüklendi
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_premium', true);
        
        setState(() {
          _isRestoring = false;
        });
        
        _showResultDialog(
          success: true,
          title: 'Purchase Restored! 🎉',
          message: 'Your Premium subscription has been restored successfully. Enjoy unlimited AI-powered answers!',
        );
      } else {
        // Satın alma bulunamadı
        setState(() => _isRestoring = false);
        
        _showResultDialog(
          success: false,
          title: 'No Purchase Found',
          message: 'We couldn\'t find any previous purchases linked to your Google Play account. If you believe this is an error, please contact support.',
        );
      }
    } catch (e) {
      setState(() => _isRestoring = false);
      
      _showResultDialog(
        success: false,
        title: 'Error',
        message: 'Something went wrong while restoring your purchase. Please try again later.',
      );
    }
  }

  void _showResultDialog({
    required bool success,
    required String title,
    required String message,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: success ? const Color(0xFFFFD700) : Colors.red.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                success ? Icons.check : Icons.error_outline,
                color: success ? Colors.black : Colors.red,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: success ? const Color(0xFFFFD700) : Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              backgroundColor: success 
                  ? const Color(0xFFFFD700).withOpacity(0.1)
                  : Colors.white.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'OK',
              style: TextStyle(
                color: success ? const Color(0xFFFFD700) : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.black,
      ),
      body: ListView(
        children: [
          _buildSectionTitle('ACCOUNTS'),
          _buildSettingsItem(
            title: 'Edit My Information',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const EditProfileScreen(),
                ),
              );
            },
          ),
          _buildSettingsItem(
            title: _isRestoring ? 'Restoring...' : 'Restore Purchases',
            onTap: _isRestoring ? () {} : _restorePurchases,
          ),
          _buildSettingsItem(
            title: 'Cancel My Subscription',
            onTap: _launchSubscriptionURL,
          ),
          _buildSettingsItem(
            title: 'Delete Account',
            onTap: _showDeleteConfirmation,
            textColor: Colors.red[700],
          ),
          _buildSectionTitle('GET IN TOUCH'),
          _buildSettingsItem(
            title: 'Contact Us',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ContactScreen(),
                ),
              );
            },
          ),
          _buildSectionTitle('LEGAL'),
          _buildSettingsItem(
            title: 'Terms of Service',
            onTap: () => _launchURL('https://destiny-app-privacy-policy.notion.site/Terms-of-Service-2a1b4dd49e36804294abf32b7e9ff34b'),
          ),
          _buildSettingsItem(
            title: 'Privacy Policy',
            onTap: () => _launchURL('https://destiny-app-privacy-policy.notion.site/Privacy-Policy-7c370a76cc224300a1fe330a1675ec3d?pvs=74'),
          ),
        ],
      ),
    );
  }
}

