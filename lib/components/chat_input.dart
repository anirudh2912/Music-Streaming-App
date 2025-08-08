import 'package:flutter/material.dart';

class ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onEmojiTap;
  final VoidCallback onGiftTap;
  final VoidCallback? onPhotoTap;
  final bool showGiftButton;
  final bool showEmojiButton;
  final bool showPhotoButton;
  final FocusNode? focusNode;
  final Key? stickerButtonKey;

  const ChatInput({
    Key? key,
    required this.controller,
    required this.onSend,
    required this.onEmojiTap,
    required this.onGiftTap,
    this.onPhotoTap,
    this.showGiftButton = true,
    this.showEmojiButton = true,
    this.showPhotoButton = true,
    this.focusNode,
    this.stickerButtonKey,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? Colors.grey[900] : Colors.white;
    final inputColor = isDark ? Colors.grey[850] : Colors.grey[100];
    final borderColor = isDark ? Colors.grey[700]! : Colors.grey.shade300;
    final textColor = isDark ? Colors.white : Colors.black;
    final hintColor = isDark ? Colors.white54 : Colors.grey;
    final iconColor = Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: bgColor,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: inputColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: borderColor),
              ),
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  hintText: 'Chat here',
                  hintStyle: TextStyle(color: hintColor),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 0,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      Icons.arrow_upward,
                      color: Colors.deepPurple,
                      size: 28,
                    ),
                    onPressed: onSend,
                    splashRadius: 22,
                  ),
                ),
                minLines: 1,
                maxLines: 3,
              ),
            ),
          ),
          if (showEmojiButton)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: IconButton(
                icon: Image.asset('lib/assets/Sticker.png', width: 28, height: 28),
                onPressed: onEmojiTap,
                splashRadius: 22,
              ),
            ),
          if (showGiftButton)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: IconButton(
                icon: Image.asset('lib/assets/Gift box.png', width: 28, height: 28),
                onPressed: onGiftTap,
                splashRadius: 22,
              ),
            ),
        ],
      ),
    );
  }
}
