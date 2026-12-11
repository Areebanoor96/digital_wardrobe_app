import 'package:flutter/material.dart';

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
    final String formattedDate =
        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}';

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8F7F2),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
              const SizedBox(height: 14),
              Text(
                'Plan Outfit ($formattedDate)',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1C1C1E),
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Choose how you want to style this day',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF8E8E93),
                ),
              ),
              const SizedBox(height: 16),
              _OptionTile(
                icon: Icons.auto_awesome_rounded,
                title: 'AI Stylist / Smart Build',
                subtitle: 'AI-curated look based on weather & hero piece',
                onTap: onSmartStylist,
              ),
              const SizedBox(height: 10),
              _OptionTile(
                icon: Icons.checkroom_outlined,
                title: 'Choose from Saved Outfits',
                subtitle: 'Pick an existing outfit from your collection',
                onTap: onPickSaved,
              ),
              const SizedBox(height: 10),
              _OptionTile(
                icon: Icons.touch_app_outlined,
                title: 'Build Manually',
                subtitle: 'Mix & match items from your wardrobe canvas',
                onTap: onBuildManually,
              ),
            ],
          ),
        ),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCE8CF),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: const Color(0xFF1C1C1E), size: 20),
              ),
              const SizedBox(width: 12),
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
