import 'package:flutter/material.dart';

class BuzzLoadingIndicator extends StatefulWidget {
  final VoidCallback? onComplete;
  const BuzzLoadingIndicator({Key? key, this.onComplete}) : super(key: key);

  @override
  State<BuzzLoadingIndicator> createState() => _BuzzLoadingIndicatorState();
}

class _BuzzLoadingIndicatorState extends State<BuzzLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _innerAnim;
  late Animation<double> _middleAnim;
  late Animation<double> _outerAnim;
  late Animation<double> _fadeOutAnim;
  static const double thickness = 18.0;
  int _repeatCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        _repeatCount++;
        if (_repeatCount >= 3 && widget.onComplete != null) {
          widget.onComplete!();
          _controller.stop();
        } else {
          _controller.forward(from: 0);
        }
      }
    });
    _controller.forward();
    _innerAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.25)),
    );
    _middleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.25, 0.5)),
    );
    _outerAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.5, 0.75)),
    );
    _fadeOutAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.75, 1.0)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final fade = _fadeOutAnim.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                // Outer circle
                if (_outerAnim.value > 0)
                  Opacity(
                    opacity: fade,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF9BA7F9),
                          width: thickness,
                        ),
                      ),
                    ),
                  ),
                // Middle circle
                if (_middleAnim.value > 0)
                  Opacity(
                    opacity: fade,
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF4962FF),
                          width: thickness,
                        ),
                      ),
                    ),
                  ),
                // Inner circle
                if (_innerAnim.value > 0)
                  Opacity(
                    opacity: fade,
                    child: Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF203EFF),
                          width: thickness,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}