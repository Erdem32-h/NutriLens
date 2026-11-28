import 'package:flutter/material.dart';

import 'share_card_palette.dart';

/// Pure, fixed-size (360×360 logical) branded card for sharing an official
/// Ministry of Agriculture counterfeit/adulterated product record.
/// Factual, non-alarmist tone: always displays the official source.
class CounterfeitShareCard extends StatelessWidget {
  final String title;
  final String brandName;
  final String violationType;
  final String? violationDetail;
  final String? province;
  final String? detectionDateText;
  final String sourceLabel;
  final String footer;

  const CounterfeitShareCard({
    super.key,
    required this.title,
    required this.brandName,
    required this.violationType,
    this.violationDetail,
    this.province,
    this.detectionDateText,
    required this.sourceLabel,
    required this.footer,
  });

  static const _danger = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
      height: 360,
      color: ShareCardPalette.bg,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _danger.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.gpp_bad_rounded, color: _danger, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Main white card
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ShareCardPalette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ShareCardPalette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brandName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: ShareCardPalette.textPrimary,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    violationType,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _danger,
                    ),
                  ),
                  if (violationDetail != null &&
                      violationDetail!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      violationDetail!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ShareCardPalette.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (province != null || detectionDateText != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (province != null)
                            _chip(Icons.location_on_outlined, province!),
                          if (detectionDateText != null)
                            _chip(
                              Icons.calendar_today_outlined,
                              detectionDateText!,
                            ),
                        ],
                      ),
                    ),
                  Text(
                    sourceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: ShareCardPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Branded footer
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.qr_code_2_rounded,
                size: 24,
                color: ShareCardPalette.brand,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  footer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ShareCardPalette.brand,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: ShareCardPalette.bg,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: ShareCardPalette.border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: ShareCardPalette.textMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: ShareCardPalette.textPrimary,
          ),
        ),
      ],
    ),
  );
}
