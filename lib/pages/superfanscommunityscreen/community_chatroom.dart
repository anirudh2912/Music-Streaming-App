import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:async';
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
    '👍', '❤️', '😂', '😮', '😢', '👏', '🔥'
  ];
  OverlayEntry? _reactionPickerOverlayEntry;
  
  // Polling timer for real-time updates
  Timer? _pollingTimer;
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  
  final CosmosRestService _cosmosService = CosmosRestService();
  
  String get _chatRoomId => 'community_chat_room_${widget.artistId}';
  User? get _currentUser => FirebaseAuth.instance.currentUser;
  String get _currentUserId => _currentUser?.uid ?? 'anonymous_user';
  String? _cachedUserName;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _startPolling();
  }

  @override
  void dispose() {
    _hideReactionPickerOverlay();
    _pollingTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // Start polling for new messages every 3 seconds
  void _startPolling() {
    _pollingTimer = Timer.periodic(Duration(seconds: 3), (timer) {
      _loadMessages(showLoading: false);
    });
  }

  Future<void> _loadMessages({bool showLoading = true}) async {
    try {
      if (showLoading) {
        setState(() {
          _isLoading = true;
        });
      }

      print('[CHAT][DEBUG] Loading messages for artist: ${widget.artistId}');
      
      // Get all messages from community_live_chat collection
      final allMessages = await _cosmosService.find('community_live_chat');
      
      // Filter messages for this artist and sort by timestamp
      final filteredMessages = allMessages.where((msg) {
        return msg['artistId'] == widget.artistId;
      }).toList();
      
      // Sort by timestamp (newest first for display)
      filteredMessages.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });
      
      print('[CHAT][DEBUG] Found ${filteredMessages.length} messages');
      
      setState(() {
        _messages = filteredMessages;
        _isLoading = false;
      });
    } catch (e) {
      print('[CHAT][ERROR] Error loading messages: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<String> _getCurrentUserName() async {
    if (_cachedUserName != null) return _cachedUserName!;
    
    if (_currentUser?.displayName != null && _currentUser!.displayName!.isNotEmpty) {
      _cachedUserName = _currentUser!.displayName!;
      return _cachedUserName!;
    }
    
    try {
      // Try to find user in users collection
      final users = await _cosmosService.find('users');
      final userDoc = users.firstWhere(
        (user) => user['id'] == _currentUserId || user['userId'] == _currentUserId,
        orElse: () => <String, dynamic>{},
      );
      
      if (userDoc.isNotEmpty && userDoc['name'] != null) {
        _cachedUserName = userDoc['name'];
        return _cachedUserName!;
      }
      
      // Try to find user in artists collection
      final artists = await _cosmosService.find('artists');
      final artistDoc = artists.firstWhere(
        (artist) => artist['id'] == _currentUserId || artist['userId'] == _currentUserId,
        orElse: () => <String, dynamic>{},
      );
      
      if (artistDoc.isNotEmpty && artistDoc['artistName'] != null) {
        _cachedUserName = artistDoc['artistName'];
        return _cachedUserName!;
      }
    } catch (e) {
      print('[CHAT][ERROR] Error fetching user name: $e');
    }
    
    _cachedUserName = 'Anonymous';
    return _cachedUserName!;
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;
    
    try {
      final parentId = _replyToMessageId;
      final senderName = await _getCurrentUserName();
      final messageId = '${_currentUserId}_${DateTime.now().millisecondsSinceEpoch}';
      
      final messageData = {
        'id': messageId,
        'artistId': widget.artistId,
        'senderId': _currentUserId,
        'senderName': senderName,
        'text': _controller.text.trim(),
        'timestamp': DateTime.now().toIso8601String(),
        'reactions': {},
        'parentId': parentId,
        'chatRoomId': _chatRoomId,
      };
      
      print('[CHAT][DEBUG] Sending message: ${messageData.toString()}');
      
      // Add partition key header
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["$messageId"]'
      };
      
      await _cosmosService.insertOne('community_live_chat', messageData, extraHeaders: headers);
      
      print('[CHAT][DEBUG] ✅ Message sent successfully');
      
      _controller.clear();
      setState(() {
        _replyToMessageId = null;
      });
      
      // Reload messages immediately after sending
      _loadMessages(showLoading: false);
      
    } catch (e) {
      print('[CHAT][ERROR] Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sending message: $e')),
      );
    }
  }

  void _toggleReaction(String messageId, String? parentId, String emoji, {bool isReply = false}) async {
    try {
      print('[CHAT][DEBUG] Toggling reaction for message: $messageId');
      
      // Add partition key header
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["$messageId"]'
      };
      
      final messageDoc = await _cosmosService.findOne('community_live_chat', messageId, extraHeaders: headers);
      
      if (messageDoc == null) {
        print('[CHAT][ERROR] Message not found: $messageId');
        return;
      }
      
      final currentReactions = Map<String, String>.from(messageDoc['reactions'] ?? {});
      
      if (currentReactions[_currentUserId] == emoji) {
        currentReactions.remove(_currentUserId);
      } else {
        currentReactions[_currentUserId] = emoji;
      }
      
      await _cosmosService.updateOne('community_live_chat', messageId, {
        'reactions': currentReactions,
      }, extraHeaders: headers);
      
      print('[CHAT][DEBUG] ✅ Reaction updated successfully');
      
      // Reload messages to show updated reactions
      _loadMessages(showLoading: false);
      
    } catch (e) {
      print('[CHAT][ERROR] Error toggling reaction: $e');
    }
  }

  void _deleteMessage(String messageId, String? parentId, {bool isReply = false}) async {
    try {
      print('[CHAT][DEBUG] Deleting message: $messageId');
      
      // Add partition key header
      final headers = <String, String>{
        'x-ms-documentdb-partitionkey': '["$messageId"]'
      };
      
      await _cosmosService.deleteOne('community_live_chat', messageId, extraHeaders: headers);
      
      print('[CHAT][DEBUG] ✅ Message deleted successfully');
      
      // Reload messages after deletion
      _loadMessages(showLoading: false);
      
    } catch (e) {
      print('[CHAT][ERROR] Error deleting message: $e');
    }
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

  String _formatTime(String? timestampString) {
    if (timestampString == null) return '';
    
    try {
      final dt = DateTime.parse(timestampString);
      final now = DateTime.now();
      final diff = now.difference(dt);
      
      if (diff.inMinutes < 1) return 'now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${dt.month}/${dt.day}/${dt.year}';
    } catch (e) {
      return '';
    }
  }

  void _showReactionPickerOverlay(BuildContext context, GlobalKey key,
      String messageId, String? parentId, {bool isReply = false}) {
    _hideReactionPickerOverlay();
    
    final RenderBox renderBox = key.currentContext!.findRenderObject() as RenderBox;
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
          _toggleReaction(messageId, parentId, emoji, isReply: isReply);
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

  List<Map<String, dynamic>> _getRepliesForMessage(String messageId) {
    return _messages.where((msg) => msg['parentId'] == messageId).toList();
  }

  Widget _buildMessage(Map<String, dynamic> doc, {String? parentId, bool isReply = false}) {
    final id = doc['id'];
    final reactions = Map<String, String>.from(doc['reactions'] ?? {});
    final userReaction = reactions[_currentUserId];
    
    Map<String, int> reactionCounts = {};
    reactions.values.forEach((e) => reactionCounts[e] = (reactionCounts[e] ?? 0) + 1);
    
    final isOwn = doc['senderId'] == _currentUserId;
    final GlobalKey reactionButtonKey = GlobalKey();
    final senderName = doc['senderName'] ?? 'Unknown';
    
    return Container(
      margin: EdgeInsets.only(left: isReply ? 16 : 0, right: 8, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: isReply ? Colors.grey[100] : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, right: 8, bottom: 2),
            child: Text(
              senderName,
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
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
                child: Text(
                  _formatTime(doc['timestamp']),
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.reply_outlined, size: 20, color: Colors.blueGrey),
                    tooltip: 'Reply',
                    onPressed: () => _setReplyTo(id),
                  ),
                  if (isOwn)
                    IconButton(
                      icon: Icon(Icons.delete, size: 18, color: Colors.red[300]),
                      onPressed: () => _deleteMessage(id, parentId, isReply: isReply),
                    ),
                  IconButton(
                    key: reactionButtonKey,
                    icon: Icon(Icons.emoji_emotions_outlined, color: Colors.pink[300]),
                    onPressed: () => _showReactionPickerOverlay(
                        context, reactionButtonKey, id, parentId, isReply: isReply),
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
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: userReaction == entry.key ? Colors.pink[50] : Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Text(entry.key, style: TextStyle(fontSize: 16, color: Colors.black)),
                              const SizedBox(width: 2),
                              Text('${entry.value}', style: TextStyle(fontSize: 12, color: Colors.black)),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          if (!isReply) _buildRepliesSection(id),
        ],
      ),
    );
  }

  Widget _buildRepliesSection(String messageId) {
    final replies = _getRepliesForMessage(messageId);
    
    if (replies.isEmpty) return SizedBox.shrink();
    
    final isThreadExpanded = _expandedThreads[messageId] ?? false;
    
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _toggleThread(messageId),
            child: Text(
              isThreadExpanded ? 'Hide replies' : 'View replies (${replies.length})',
              style: TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          if (isThreadExpanded)
            ...replies.map((reply) => _buildMessage(reply, parentId: messageId, isReply: true)).toList(),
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
            MaterialPageRoute(
              builder: (context) => Scaffold(
                backgroundColor: Colors.white,
                body: SfcsContent(),
                bottomNavigationBar: SfcsBottomNavBar(artistId: widget.artistId ?? ''),
              ),
            ),
          ),
        ),
        title: const Text('Chat Room',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () => _loadMessages(),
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
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _messages.isEmpty
                      ? Center(
                          child: Text(
                            'No messages yet. Start the conversation!',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          reverse: true,
                          itemCount: _messages.where((msg) => msg['parentId'] == null).length,
                          itemBuilder: (context, index) {
                            final mainMessages = _messages.where((msg) => msg['parentId'] == null).toList();
                            final msg = mainMessages[index];
                            return _buildMessage(msg);
                          },
                        ),
            ),
            if (_replyToMessageId != null)
              Container(
                color: Colors.grey[200],
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    .map((emoji) => InkWell(
                          onTap: () => onReactionSelected(emoji),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Text(emoji, style: TextStyle(fontSize: 28)),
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
