import 'package:flutter/material.dart';

import '../core/theme.dart';

enum LegalDocType { privacy, terms, returns }

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.type});

  final LegalDocType type;

  String get _title => switch (type) {
    LegalDocType.privacy => 'Privacy Policy',
    LegalDocType.terms => 'Terms & Conditions',
    LegalDocType.returns => 'Return & Refund Policy',
  };

  List<(String, String)> get _sections => switch (type) {
    LegalDocType.privacy => const [
      (
        'Information We Collect',
        'We collect your mobile number, delivery name, phone number, address, city, pincode, and order details solely to process and deliver your orders.',
      ),
      (
        'How We Use Your Data',
        'Your information is used to authenticate your account, fulfill garment orders, provide order tracking notifications, and offer customer support.',
      ),
      (
        'Data Storage & Security',
        'Data is transmitted over encrypted HTTPS connections and stored securely on our servers. We never sell or rent your personal information to third parties.',
      ),
      (
        'Account Deletion',
        'You can delete your account and clear all saved local data anytime from Profile → Delete Account.',
      ),
      (
        'Contact',
        'For privacy inquiries, contact Jai Maa Vaishno Garments & Shumitra Saree Ghar through Help & Support in the app.',
      ),
    ],
    LegalDocType.terms => const [
      (
        'Acceptance of Terms',
        'By accessing or ordering from the JMV app, you agree to these Terms & Conditions.',
      ),
      (
        'Products & Pricing',
        'Prices, discounts, and availability are displayed in INR and may change without prior notice. Coupon discounts apply according to active store offers.',
      ),
      (
        'Orders & Payments',
        'Orders are confirmed upon successful submission via Cash on Delivery, UPI, or Card. JMV reserves the right to cancel orders in case of stock unavailability.',
      ),
      (
        'Shipping & Delivery',
        'Standard delivery takes 3–5 business days across India. Orders above ₹999 qualify for free delivery.',
      ),
    ],
    LegalDocType.returns => const [
      (
        '7-Day Easy Return',
        'Unworn garments with original tags and packaging may be returned or exchanged within 7 days of delivery.',
      ),
      (
        'Non-Returnable Items',
        'Items that are worn, washed, altered, or missing original tags are not eligible for return.',
      ),
      (
        'Cancellation Policy',
        'Orders can be cancelled directly from the Order Details screen before shipment.',
      ),
      (
        'Refunds',
        'Approved refunds are processed to the original payment method or bank account within 5–7 business days.',
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text(_title, style: serif(21, color: lightGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (heading, body) in _sections)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: gold.withValues(alpha: 0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(heading, style: serif(17, color: wine, weight: 700)),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: Color(0xFF3A1A1A),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
