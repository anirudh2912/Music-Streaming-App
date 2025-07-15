import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'sfcsscreen.dart';
import 'ask_me_anything_screen.dart';
import 'collectibles_page.dart';

class CommunityChatRoom extends StatefulWidget {
  final String artistId;
  const CommunityChatRoom({Key? key, required this.artistId}) : super(key: key);
  @override
  _CommunityChatRoomState createState() => _CommunityChatRoomState();
}

class _CommunityChatRoomState extends State<CommunityChatRoom> {
  final TextEditingController _controller = TextEditingController();
  String? _replyToMessageId;
  Map<String, bool> _expandedThreads = {};
  final List<String> _reactionEmojis = [
    '👍',
    '❤️',
    '😂',
    '😮',
    '😢',
    '👏',
    '🔥'
  ];
  OverlayEntry? _reactionPickerOverlayEntry;
  String get _chatRoomId => 'community_chat_room_1';
  User? get _currentUser => FirebaseAuth.instance.currentUser;
  String get _currentUserId => _currentUser?.uid ?? 'anonymous_user';
  String? _cachedUserName;

  @override
  void dispose() {
    _hideReactionPickerOverlay();
    _controller.dispose();
    super.dispose();
  }

  Future<String> _getCurrentUserName() async {
    if (_cachedUserName != null) return _cachedUserName!;
    if (_currentUser?.displayName != null &&
        _currentUser!.displayName!.isNotEmpty) {
      _cachedUserName = _currentUser!.displayName!;
      return _cachedUserName!;
    }
    final cosmos = CosmosRestService();
    final userDoc = await cosmos.queryCosmos(
      url: '/users/${_currentUserId}',
      method: 'GET',
    );
    if (userDoc != null && userDoc['name'] != null) {
      _cachedUserName = userDoc['name'];
      return _cachedUserName!;
    }
    final artistDoc = await cosmos.queryCosmos(
      url: '/artists/${_currentUserId}',
      method: 'GET',
    );
    if (artistDoc != null && artistDoc['artistName'] != null) {
      _cachedUserName = artistDoc['artistName'];
      return _cachedUserName!;
    }
    _cachedUserName = 'Anonymous';
    return _cachedUserName!;
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;
    final parentId = _replyToMessageId;
    final senderName = await _getCurrentUserName();
    final messageData = {
      'artistId': widget.artistId,
      'senderId': _currentUserId,
      'senderName': senderName,
      'text': _controller.text.trim(),
      'timestamp': DateTime.now().toIso8601String(),
      'reactions': {},
      'parentId': parentId,
    };
    final cosmos = CosmosRestService();
    await cosmos.queryCosmos(
      url: '/community_live_chat',
      method: 'POST',
      body: messageData,
    );
    _controller.clear();
    setState(() {
      _replyToMessageId = null;
    });
  }

  void _toggleReaction(String messageDocId, String? parentId, String emoji,
      {bool isReply = false}) async {
    final userId = _currentUserId;
    final cosmos = CosmosRestService();
    final docSnapshot = await cosmos.queryCosmos(
      url: '/community_live_chat/${messageDocId}',
      method: 'GET',
    );
    if (docSnapshot == null) return;
    final data = docSnapshot['reactions'] as Map<String, dynamic>? ?? {};
    final currentReactions = Map<String, String>.from(data);
    if (currentReactions[userId] == emoji) {
      currentReactions.remove(userId);
    } else {
      currentReactions[userId] = emoji;
    }
    await cosmos.queryCosmos(
      url: '/community_live_chat/${messageDocId}',
      method: 'PUT',
      body: {'reactions': currentReactions},
    );
  }

  void _deleteMessage(String messageDocId, String? parentId,
      {bool isReply = false}) async {
    final cosmos = CosmosRestService();
    await cosmos.queryCosmos(
      url: '/community_live_chat/${messageDocId}',
      method: 'DELETE',
    );
  }

  void _setReplyTo(String? messageId) {
    setState(() {
      _replyToMessageId = messageId;
    });
  }

  void _cancelReply() {
    setState(() {
      _replyToMessageId = null;
    });
  }

  void _toggleThread(String messageId) {
    setState(() {
      _expandedThreads[messageId] = !(_expandedThreads[messageId] ?? false);
    });
  }

  String _formatTime(DateTime? ts) {
    if (ts == null) return '';
    final dt = ts;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.month}/${dt.day}/${dt.year}';
  }

  void _showReactionPickerOverlay(BuildContext context, GlobalKey key,
      String messageDocId, String? parentId,
      {bool isReply = false}) {
    _hideReactionPickerOverlay();
    final RenderBox renderBox =
        key.currentContext!.findRenderObject() as RenderBox;
    final Offset buttonPosition = renderBox.localToGlobal(Offset.zero);
    final Size buttonSize = renderBox.size;
    final overlay = Overlay.of(context);
    final screenSize = MediaQuery.of(context).size;
    double left = buttonPosition.dx;
    double top = buttonPosition.dy - 56;
    if (left + 240 > screenSize.width) left = screenSize.width - 240 - 8;
    if (top < 0) top = buttonPosition.dy + buttonSize.height + 8;
    _reactionPickerOverlayEntry = OverlayEntry(
      builder: (context) => FloatingReactionPicker(
        left: left,
        top: top,
        emojis: _reactionEmojis,
        onReactionSelected: (emoji) {
          _toggleReaction(messageDocId, parentId, emoji, isReply: isReply);
          _hideReactionPickerOverlay();
        },
        onDismiss: _hideReactionPickerOverlay,
      ),
    );
    overlay.insert(_reactionPickerOverlayEntry!);
  }

  void _hideReactionPickerOverlay() {
    _reactionPickerOverlayEntry?.remove();
    _reactionPickerOverlayEntry = null;
  }

  Widget _buildMessage(Map<String, dynamic> doc,
      {String? parentId, bool isReply = false}) {
    final id = doc['_id'];
    final reactions = Map<String, String>.from(doc['reactions'] ?? {});
    final userReaction = reactions[_currentUserId];
    Map<String, int> reactionCounts = {};
    reactions.values
        .forEach((e) => reactionCounts[e] = (reactionCounts[e] ?? 0) + 1);
    final isOwn = doc['senderId'] == _currentUserId;
    final GlobalKey reactionButtonKey = GlobalKey();
    final senderName = doc['senderName'] ?? 'Unknown';
    return Container(
      margin:
          EdgeInsets.only(left: isReply ? 16 : 0, right: 8, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: isReply ? Colors.grey[100] : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.only(left: 16, top: 8, right: 8, bottom: 2),
            child: senderName != 'Unknown' && senderName != null
                ? Text(
                    senderName,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  )
                : FutureBuilder<Map<String, dynamic>?>(
                    future: () async {
                      final cosmos = CosmosRestService();
                      final result = await cosmos.queryCosmos(
                        url: '/users/${doc['senderId']}',
                        method: 'GET',
                      );
                      return result as Map<String, dynamic>?;
                    }(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data != null) {
                        final userData = snapshot.data!;
                        final name = userData['name'] ?? 'Unknown';
                        return Text(
                          name,
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        );
                      } else {
                        return const Text(
                          'Unknown',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        );
                      }
                    },
                  ),
          ),
          GestureDetector(
            onLongPress: () => _setReplyTo(id),
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8, bottom: 2),
              child: Text(
                doc['text'] ?? '',
                style: const TextStyle(color: Colors.black),
                softWrap: true,
                maxLines: null,
                overflow: TextOverflow.visible,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 2),
                child: Text(_formatTime(doc['timestamp']),
                    style:
                        const TextStyle(fontSize: 13, color: Colors.black54)),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'Reply to message',
                    child: IconButton(
                      icon: Icon(Icons.reply_outlined,
                          size: 20, color: Colors.blueGrey),
                      tooltip: 'Reply',
                      onPressed: () => _setReplyTo(id),
                    ),
                  ),
                  if (isOwn)
                    IconButton(
                      icon:
                          Icon(Icons.delete, size: 18, color: Colors.red[300]),
                      onPressed: () =>
                          _deleteMessage(id, parentId, isReply: isReply),
                    ),
                  Semantics(
                    label: 'React to message',
                    child: IconButton(
                      key: reactionButtonKey,
                      icon: Icon(Icons.emoji_emotions_outlined,
                          color: Colors.pink[300]),
                      onPressed: () => _showReactionPickerOverlay(
                          context, reactionButtonKey, id, parentId,
                          isReply: isReply),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (reactionCounts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 8, bottom: 4),
              child: Row(
                children: reactionCounts.entries
                    .map((entry) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: userReaction == entry.key
                                ? Colors.pink[50]
                                : Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Text(entry.key,
                                  style: TextStyle(
                                      fontSize: 16, color: Colors.black)),
                              const SizedBox(width: 2),
                              Text('${entry.value}',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.black)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          if (!isReply)
            FutureBuilder<List<Map<String, dynamic>>>(
              future: () async {
                final cosmos = CosmosRestService();
                final result = await cosmos.queryCosmos(
                  url: '/community_live_chat?parentId=${id}',
                  method: 'GET',
                );
                return List<Map<String, dynamic>>.from(result);
              }(),
              builder: (context, snapshot) {
                final replies = snapshot.data ?? [];
                if (replies.isEmpty) return SizedBox.shrink();
                final isThreadExpanded = _expandedThreads[id] ?? false;
                return Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => _toggleThread(id),
                        child: Text(
                          isThreadExpanded
                              ? 'Hide replies'
                              : 'View replies (${replies.length})',
                          style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w500,
                              fontSize: 13),
                        ),
                      ),
                      if (isThreadExpanded)
                        ...replies
                            .map((reply) => _buildMessage(reply,
                                parentId: id, isReply: true))
                            .toList(),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => SfcsContent()),
          ),
        ),
        title: const Text('Chat Room',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (_reactionPickerOverlayEntry != null) _hideReactionPickerOverlay();
          return false;
        },
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: () async {
                  final cosmos = CosmosRestService();
                  final result = await cosmos.queryCosmos(
                    url:
                        '/community_live_chat?artistId=${widget.artistId}&parentId=null',
                    method: 'GET',
                  );
                  final messages = List<Map<String, dynamic>>.from(result);
                  messages.sort((a, b) => DateTime.parse(b['timestamp'])
                      .compareTo(DateTime.parse(a['timestamp'])));
                  return messages;
                }(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                        child: Text('Error: \\${snapshot.error}',
                            style: TextStyle(color: Colors.red)));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final mainMessages = snapshot.data ?? [];
                  if (mainMessages.isEmpty) {
                    return Center(
                        child: Text('No messages yet.',
                            style:
                                TextStyle(color: Colors.grey, fontSize: 16)));
                  }
                  return ListView.builder(
                    reverse: true,
                    itemCount: mainMessages.length,
                    itemBuilder: (context, index) {
                      final msg = mainMessages[index];
                      return _buildMessage(msg);
                    },
                  );
                },
              ),
            ),
            if (_replyToMessageId != null)
              Container(
                color: Colors.grey[200],
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Replying...',
                        style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black87,
                            fontStyle: FontStyle.italic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _cancelReply,
                    ),
                  ],
                ),
              ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: Colors.black),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: const TextStyle(color: Colors.grey),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey),
                        ),
                        filled: true,
                        fillColor: Color(0xFFF5F5F5),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send, color: Colors.pink),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // bottomNavigationBar removed
    );
  }
}

class FloatingReactionPicker extends StatelessWidget {
  final double left;
  final double top;
  final List<String> emojis;
  final void Function(String) onReactionSelected;
  final VoidCallback onDismiss;
  const FloatingReactionPicker({
    required this.left,
    required this.top,
    required this.emojis,
    required this.onReactionSelected,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onDismiss,
            child: Container(color: Colors.transparent),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: emojis
                    .map((emoji) => Semantics(
                          label: 'React with $emoji',
                          child: InkWell(
                            onTap: () => onReactionSelected(emoji),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              child:
                                  Text(emoji, style: TextStyle(fontSize: 28)),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
