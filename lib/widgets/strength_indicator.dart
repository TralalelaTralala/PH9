import 'package:flutter/material.dart';

import '../services/password_storage_service.dart';

Color strengthColor(int strength) => switch (strength) {
      1 => Colors.red,
      2 => Colors.deepOrange,
      3 => Colors.amber.shade700,
      4 => Colors.lightGreen.shade700,
      _ => Colors.green.shade700,
    };

/// Індикатор сили пароля: 5 сегментів + підпис.
class StrengthIndicator extends StatelessWidget {
  final int strength;
  final bool showLabel;
  const StrengthIndicator({super.key, required this.strength, this.showLabel = true});

  @override
  Widget build(BuildContext context) {
    final color = strengthColor(strength);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: List.generate(5, (i) {
            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: i < 4 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i < strength ? color : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
        if (showLabel) ...[
          const SizedBox(height: 4),
          Text(
            '${PasswordStorageService.strengthLabels[strength]} ($strength/5)',
            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
