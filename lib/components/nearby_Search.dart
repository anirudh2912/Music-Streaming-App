import 'package:flutter/material.dart';


class AnimatedRippleEffect extends StatefulWidget {
  const AnimatedRippleEffect({super.key});

  @override
  _AnimatedRippleEffectState createState() => _AnimatedRippleEffectState();
}

class _AnimatedRippleEffectState extends State<AnimatedRippleEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);

    _animation = Tween<double>(begin: 0.5, end: 1.0).animate( // ✅ Correct

      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 200,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: List.generate(
              3,
              (index) {
                double scale = _animation.value * (1 + index * 0.5);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.cyan.withOpacity(0.3 - (index * 0.1)),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}