import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.index, this.total = 3});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (int i = 0; i < total; i++)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              height: 6,
              width: i == index ? 26 : 8,
              decoration: BoxDecoration(
                color: i <= index ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        const Spacer(),
        Text(
          'Step ${index + 1} of $total',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted),
        ),
      ],
    );
  }
}
