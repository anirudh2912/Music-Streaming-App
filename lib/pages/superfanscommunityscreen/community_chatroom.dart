import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class CommunityChatRoom extends StatefulWidget {
  final String artistId;

  const CommunityChatRoom({Key? key, required this.artistId}) : super(key: key);

  @override
  _CommunityChatRoomState createState() => _CommunityChatRoomState();
}

class _CommunityChatRoomState extends State<CommunityChatRoom> {
  final TextEditingController _controller = TextEditingController();
  String? _replyToMessageId;
  final List<String> _reactionEmojis = ['👍', '❤️', '😂', '😮', '😢', '👏', '🔥'];
  OverlayEntry? _reactionPickerOverlayEntry;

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

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _loadMessages(showLoading: false);
    });
  }

  Future<void> _loadMessages({bool showLoading = true}) async {
    try {
      if (showLoading) setState(() => _isLoading = true);

      // Get all messages and filter by artistId
      final allMessages = await _cosmosService.find('community_live_chat');
      
      print('[DEBUG] Total messages fetched: ${allMessages.length}');

      // Filter messages for this specific artist
      final filteredMessages = allMessages.where((msg) {
        return msg['artistId'] == widget.artistId;
      }).toList();

      print('[DEBUG] Filtered messages for artistId ${widget.artistId}: ${filteredMessages.length}');

      // Process messages and handle different timestamp formats
      final processedMessages = filteredMessages.map((msg) {
        // Handle timestamp conversion
        String? timestampString;
        final timestamp = msg['timestamp'];
        
        if (timestamp is String) {
          timestampString = timestamp;
        } else if (timestamp is Map<String, dynamic>) {
          // Handle MongoDB-style timestamp: {"$date": "2025-07-02T14:59:40.722Z"}
          if (timestamp.containsKey('\$date')) {
            timestampString = timestamp['\$date'];
          }
        }
        
        // Create a clean message object
        return <String, dynamic>{
          'id': msg['id'],
          'artistId': msg['artistId'],
          'senderId': msg['senderId'],
          'senderName': msg['senderName'] ?? 'Unknown',
          'text': msg['text'] ?? '',
          'timestamp': timestampString,
          'reactions': Map<String, String>.from(msg['reactions'] ?? {}),
          'parentId': msg['parentId'],
          'chatRoomId': msg['chatRoomId'],
        };
      }).toList();

      // Sort by timestamp (newest first)
      processedMessages.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });

      setState(() {
        _messages = processedMessages;
        _isLoading = false;
      });

      print('[DEBUG] Processed messages count: ${processedMessages.length}');
    } catch (e) {
      print('[CHAT][ERROR] Error loading messages: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<String> _getCurrentUserName() async {
    if (_cachedUserName != null) return _cachedUserName!;

    if (_currentUser?.displayName != null && _currentUser!.displayName!.isNotEmpty) {
      _cachedUserName = _currentUser!.displayName!;
      return _cachedUserName!;
    }

    try {
      final users = await _cosmosService.find('users');
      final userDoc = users.firstWhere(
        (user) => user['id'] == _currentUserId || user['userId'] == _currentUserId,
        orElse: () => <String, dynamic>{},
      );

      if (userDoc.isNotEmpty && userDoc['name'] != null) {
        _cachedUserName = userDoc['name'];
        return _cachedUserName!;
      }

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
        'reactions': <String, String>{},
        'parentId': parentId,
        'chatRoomId': _chatRoomId,
      };

      print('[DEBUG] Sending message with artistId: ${widget.artistId}');
      print('[DEBUG] Message data: $messageData');

      await _cosmosService.insertOne('community_live_chat', messageData);

      _controller.clear();
      setState(() {
        _replyToMessageId = null;
      });

      _loadMessages(showLoading: false);
    } catch (e) {
      print('[CHAT][ERROR] Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _toggleReaction(String messageId, String? parentId, String emoji, {bool isReply = false}) async {
    try {
      final messageDoc = await _cosmosService.findOne('community_live_chat', messageId);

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
      });

      _loadMessages(showLoading: false);
    } catch (e) {
      print('[CHAT][ERROR] Error toggling reaction: $e');
    }
  }

  void _deleteMessage(String messageId, String? parentId, {bool isReply = false}) async {
    try {
      await _cosmosService.deleteOne('community_live_chat', messageId);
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

  void _hideReactionPickerOverlay() {
    _reactionPickerOverlayEntry?.remove();
    _reactionPickerOverlayEntry = null;
  }

  String _formatTime(String? timestampString) {
    if (timestampString == null || timestampString.isEmpty) return '';

    try {
      final dt = DateTime.parse(timestampString);
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inMinutes < 1) return 'now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${dt.month}/${dt.day}/${dt.year}';
    } catch (e) {
      print('[DEBUG] Error parsing timestamp: $timestampString, error: $e');
      return '';
    }
  }

  List<Map<String, dynamic>> _getRepliesForMessage(String messageId) {
    return _messages.where((msg) => msg['parentId'] == messageId).toList();
  }

  Widget _buildMessage(Map<String, dynamic> doc, {String? parentId, bool isReply = false}) {
    final id = doc['id'];
    final reactions = Map<String, String>.from(doc['reactions'] ?? {});
    final userReaction = reactions[_currentUserId];
    final senderName = doc['senderName'] ?? 'Unknown';
    final text = doc['text'] ?? '';
    final isOwn = doc['senderId'] == _currentUserId;

    Map<String, int> reactionCounts = {};
    for (var e in reactions.values) {
      reactionCounts[e] = (reactionCounts[e] ?? 0) + 1;
    }

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      child: Column(
        crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Sender name for other users
          if (!isOwn && !isReply)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Text(
                senderName,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          
          Row(
            mainAxisAlignment: isOwn ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Profile avatar for others
              if (!isOwn && !isReply)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.blue[400],
                  child: Text(
                    senderName.isNotEmpty ? senderName[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              
              if (!isOwn && !isReply) const SizedBox(width: 8),
              
              // Message bubble
              Flexible(
                child: Container(
                  margin: EdgeInsets.only(
                    left: isReply ? 32 : 0,
                    right: isOwn ? 0 : 60,
                    bottom: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isOwn
                        ? Colors.blue[500]
                        : isReply
                            ? Colors.grey[200]
                            : Colors.grey[100],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isOwn ? 18 : 4),
                      bottomRight: Radius.circular(isOwn ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Reply indicator
                      if (isReply)
                        Container(
                          padding: const EdgeInsets.only(left: 12, right: 12, top: 8, bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.reply,
                                size: 14,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                senderName,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      
                      // Message text
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: isReply ? 4 : 12),
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 16,
                            color: isOwn ? Colors.white : Colors.black87,
                            height: 1.4,
                          ),
                        ),
                      ),
                      
                      // Reactions
                      if (reactions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
                          child: Wrap(
                            spacing: 6,
                            children: reactionCounts.entries.map((entry) {
                              final emoji = entry.key;
                              final count = entry.value;
                              final reactedByUser = userReaction == emoji;
                              return GestureDetector(
                                onTap: () => _toggleReaction(id, parentId, emoji, isReply: isReply),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: reactedByUser 
                                        ? Colors.blue[100] 
                                        : Colors.white.withOpacity(0.9),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: reactedByUser 
                                          ? Colors.blue[300]! 
                                          : Colors.grey[300]!,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    '$emoji $count',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      
                      // Time and actions
                      Padding(
                        padding: const EdgeInsets.only(left: 12, right: 12, bottom: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatTime(doc['timestamp']),
                              style: TextStyle(
                                fontSize: 11,
                                color: isOwn ? Colors.white70 : Colors.grey[500],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _setReplyTo(id),
                              child: Icon(
                                Icons.reply,
                                size: 14,
                                color: isOwn ? Colors.white70 : Colors.grey[500],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _showReactionPicker(context, id, parentId, isReply: isReply),
                              child: Icon(
                                Icons.add_reaction_outlined,
                                size: 14,
                                color: isOwn ? Colors.white70 : Colors.grey[500],
                              ),
                            ),
                            if (isOwn) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _deleteMessage(id, parentId, isReply: isReply),
                                child: Icon(
                                  Icons.delete_outline,
                                  size: 14,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Profile avatar for own messages
              if (isOwn && !isReply) const SizedBox(width: 8),
              if (isOwn && !isReply)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.green[400],
                  child: Text(
                    senderName.isNotEmpty ? senderName[0].toUpperCase() : 'Y',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          
          // Show replies with proper indentation
          ...(_getRepliesForMessage(id).map((reply) => 
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _buildMessage(reply, parentId: id, isReply: true),
            )
          )),
        ],
      ),
    );
  }

  void _showReactionPicker(BuildContext context, String messageId, String? parentId, {bool isReply = false}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'React to this message',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                children: _reactionEmojis.map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      _toggleReaction(messageId, parentId, emoji, isReply: isReply);
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInputBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Reply indicator
            if (_replyToMessageId != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  border: Border(
                    bottom: BorderSide(color: Colors.grey[200]!),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.reply, size: 18, color: Colors.blue[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Replying to: ${_getReplyToMessageText()}',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: Colors.blue[600]),
                      onPressed: _cancelReply,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            
            // Input field
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: TextField(
                        controller: _controller,
                        maxLines: null,
                        decoration: InputDecoration(
                          hintText: _replyToMessageId != null 
                              ? 'Reply to message...' 
                              : 'Type your message...',
                          hintStyle: TextStyle(color: Colors.grey[500]),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.blue[500],
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
                      padding: const EdgeInsets.all(12),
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

  String _getReplyToMessageText() {
    if (_replyToMessageId == null) return '';
    
    final replyToMessage = _messages.firstWhere(
      (msg) => msg['id'] == _replyToMessageId,
      orElse: () => <String, dynamic>{},
    );
    
    if (replyToMessage.isNotEmpty) {
      final text = replyToMessage['text'] ?? '';
      final senderName = replyToMessage['senderName'] ?? 'Unknown';
      return '$senderName: ${text.length > 30 ? text.substring(0, 30) + '...' : text}';
    }
    
    return 'message';
  }

  @override
  Widget build(BuildContext context) {
    // Filter root messages: accept null or empty or absent parentId as top-level
    final rootMessages = _messages.where((msg) {
      final parentId = msg['parentId'];
      return parentId == null || parentId == '' || !msg.containsKey('parentId');
    }).toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Community Chat',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadMessages(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            )
          : rootMessages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No messages yet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Be the first to start the conversation!',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.only(bottom: 20, top: 16),
                  itemCount: rootMessages.length,
                  itemBuilder: (context, index) {
                    final msg = rootMessages[index];
                    return _buildMessage(msg);
                  },
                ),
      bottomNavigationBar: _buildInputBar(),
    );
  }
}
