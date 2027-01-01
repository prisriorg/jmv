import 'package:flutter/material.dart';

import '../core/theme.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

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
        'Is Cash on Delivery available?',
        'Yes, Cash on Delivery, UPI, and card payments are supported.',
      ),
      (
        'How do I apply a coupon?',
        'Enter your coupon code (e.g. JMV10) on the Cart screen before checkout.',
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
              for (final (icon, label) in const [
                (Icons.call_outlined, 'Call'),
                (Icons.chat_outlined, 'WhatsApp'),
                (Icons.email_outlined, 'Email'),
              ])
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
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$label support'))),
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
