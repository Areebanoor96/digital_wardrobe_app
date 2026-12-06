import 'package:flutter/material.dart';
import 'package:digital_wardrobe_app/core/theme/app_spacing.dart';

class PlanOutfitChoiceSheet extends StatelessWidget {
  const PlanOutfitChoiceSheet({
    super.key,
    required this.selectedDate,
    required this.onSmartStylist,
    required this.onBuildManually,
    required this.onPickSaved,
  });

  final DateTime selectedDate;
  final VoidCallback onSmartStylist;
  final VoidCallback onBuildManually;
  final VoidCallback onPickSaved;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFFF8F7F2), // Warm Cream Theme Accent
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E5EA),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Plan Outfit',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1C1C1E),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose how you want to style this day',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF8E8E93),
            ),
          ),
          const SizedBox(height: 24),
          _OptionTile(
            icon: Icons.auto_awesome_rounded,
            title: 'Smart Stylist Suggestion',
            subtitle: 'AI-curated look based on weather & preferences',
            onTap: onSmartStylist,
          ),
          const SizedBox(height: 12),
          _OptionTile(
            icon: Icons.checkroom_rounded,
            title: 'Build Manually',
            subtitle: 'Mix & match items from your wardrobe canvas',
            onTap: onBuildManually,
          ),
          const SizedBox(height: 12),
          _OptionTile(
            icon: Icons.bookmark_outline_rounded,
            title: 'Pick from Saved Outfits',
            subtitle: 'Choose a previously created favorite look',
            onTap: onPickSaved,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCE8CF), // Soft Green Highlight
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF1C1C1E), size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1C1C1E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF8E8E93),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}