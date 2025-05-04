import 'package:flutter/material.dart';
class PollOption {
  final String label;
  final double percentage; // value between 0 to 1
  final Color color;

  PollOption({required this.label, required this.percentage, required this.color});
}
class PollWidget extends StatefulWidget {
  final String question;
  final List<PollOption> options;

  const PollWidget({required this.question, required this.options, super.key});

  @override
  State<PollWidget> createState() => _PollWidgetState();
}

class _PollWidgetState extends State<PollWidget> {
  late List<PollOption> _options;

  @override
  void initState() {
    super.initState();
    _options = List.from(widget.options); // Clone so we can modify it
  }

  void _incrementPercentage(int index) {
    setState(() {
      double newVal = _options[index].percentage + 0.05;
      if (newVal > 1.0) newVal = 1.0; // Cap at 100%
      _options[index] = PollOption(
        label: _options[index].label,
        percentage: newVal,
        color: _options[index].color,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.question,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ..._options.asMap().entries.map(
              (entry) => _buildOption(entry.key, entry.value),
            ),
      ],
    );
  }

  Widget _buildOption(int index, PollOption option) {
    return GestureDetector(
      onTap: () => _incrementPercentage(index),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) => Container(
                height: 40,
                width: constraints.maxWidth * option.percentage,
                decoration: BoxDecoration(
                  color: option.color.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(option.label, style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text('${(option.percentage * 100).round()}%'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
