import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/support_config.dart';
import '../core/theme.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  Future<void> _openSupport(BuildContext context, Uri? uri, String label) async {
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label contact is not configured yet')),
      );
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open $label app on this device')),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $label app on this device')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const faqs = [
      (
        'How long does delivery take?',
        'Standard delivery takes 3–5 business days across India.',
      ),
      (
        'What is the return policy?',
        'Easy 7-day return and exchange is available on unworn items with tags.',
      ),
      (
        'What payment methods are available?',
        'Currently, Cash on Delivery (COD) is supported on all orders.',
      ),
      (
        'How do I apply a coupon?',
        'Enter your active coupon code on the Cart screen before checkout.',
      ),
    ];

    final actions = <(IconData, String, Uri?)>[
      (
        Icons.call_outlined,
        'Call',
        SupportConfig.phoneNumber.isNotEmpty
            ? Uri.parse('tel:${SupportConfig.phoneNumber}')
            : null,
      ),
      (
        Icons.chat_outlined,
        'WhatsApp',
        SupportConfig.whatsappNumber.isNotEmpty
            ? Uri.parse(
                'https://wa.me/${SupportConfig.whatsappNumber}?text=Hello%20JMV%20Store%2C%20I%20need%20help',
              )
            : null,
      ),
      (
        Icons.email_outlined,
        'Email',
        SupportConfig.email.isNotEmpty
            ? Uri.parse('mailto:${SupportConfig.email}?subject=JMV%20Support')
            : null,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Help & Support', style: serif(22, color: lightGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Contact Us', style: serif(19)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (icon, label, uri) in actions)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: wine,
                        side: const BorderSide(color: gold),
                        backgroundColor: const Color(0xFFFFF8F0),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => _openSupport(context, uri, label),
                      icon: Icon(icon, size: 18),
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text('FAQs', style: serif(19)),
          const SizedBox(height: 8),
          for (final (q, a) in faqs)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: gold.withValues(alpha: 0.5)),
              ),
              child: ExpansionTile(
                title: Text(
                  q,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: wine,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [Text(a)],
              ),
            ),
        ],
      ),
    );
  }
}
