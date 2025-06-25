import 'package:flutter/material.dart';

class FloatingEmojiPicker extends StatelessWidget {
  final List<String> emojis;
  final void Function(String) onEmojiSelected;
  final VoidCallback onDismiss;
  const FloatingEmojiPicker({
    required this.emojis,
    required this.onEmojiSelected,
    required this.onDismiss,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.translucent,
            child: Container(width: 60, height: 220, color: Colors.transparent),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children:
                  emojis
                      .map(
                        (emoji) => GestureDetector(
                          onTap: () => onEmojiSelected(emoji),
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
        ],
      ),
    );
  }
} 