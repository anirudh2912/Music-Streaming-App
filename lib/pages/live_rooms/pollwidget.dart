import 'package:flutter/material.dart';

class PollOption {
  final String label;
  final double percentage; // value between 0 to 1
  final Color color;

  PollOption({
    required this.label,
    required this.percentage,
    required this.color,
  });
}

class PollWidget extends StatefulWidget {
  final String question;
  final List<PollOption> options;

  const PollWidget({required this.question, required this.options, super.key});

  @override
  State<PollWidget> createState() => _PollWidgetState();
}

class _PollWidgetState extends State<PollWidget> with TickerProviderStateMixin {
  late List<PollOption> _options;
  late List<double> _originalPercentages;
  int? _selectedIndex;
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _options = List.from(widget.options);
    _originalPercentages = _options.map((o) => o.percentage).toList();
    _controllers = List.generate(
      _options.length,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      ),
    );
    _animations = List.generate(
      _options.length,
      (i) => Tween<double>(
        begin: _options[i].percentage,
        end: _options[i].percentage,
      ).animate(_controllers[i]),
    );
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSelect(int index) {
    if (_selectedIndex == index) return; // Do nothing if already selected
    setState(() {
      // Revert previous selection
      if (_selectedIndex != null) {
        final prev = _selectedIndex!;
        _controllers[prev].reset();
        _animations[prev] = Tween<double>(
          begin: _options[prev].percentage,
          end: _originalPercentages[prev],
        ).animate(
          CurvedAnimation(parent: _controllers[prev], curve: Curves.easeOut),
        );
        _controllers[prev].forward();
        _options[prev] = PollOption(
          label: _options[prev].label,
          percentage: _originalPercentages[prev],
          color: _options[prev].color,
        );
      }
      // Increase new selection
      _selectedIndex = index;
      double newVal = (_originalPercentages[index] + 0.05).clamp(0.0, 1.0);
      _controllers[index].reset();
      _animations[index] = Tween<double>(
        begin: _options[index].percentage,
        end: newVal,
      ).animate(
        CurvedAnimation(parent: _controllers[index], curve: Curves.easeOut),
      );
      _controllers[index].forward();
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
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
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
      onTap: () => _onSelect(index),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                return AnimatedBuilder(
                  animation: _animations[index],
                  builder: (context, child) {
                    final width =
                        constraints.maxWidth * _animations[index].value;
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        height: 48,
                        width: width,
                        decoration: BoxDecoration(
                          color: option.color.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Radio<int>(
                    value: index,
                    groupValue: _selectedIndex,
                    onChanged: (_) => _onSelect(index),
                    activeColor: Colors.black,
                    fillColor: MaterialStateProperty.resolveWith<Color>(
                      (states) => Colors.black,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      option.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _animations[index],
                    builder:
                        (context, child) => Text(
                          '${(_animations[index].value * 100).round()}%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: option.color,
                          ),
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
