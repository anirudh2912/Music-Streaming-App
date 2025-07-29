import 'package:flutter/material.dart';
import 'package:websonix/services/cosmos_rest_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';
import 'community_chatroom.dart';
import 'sfcsscreen.dart';

class CommunityChatListItem extends StatelessWidget {
  final String artistId;
  final String artistName;
  final String artistImage;
  final VoidCallback onTap;
  final int unreadCount;
  final String lastMessage;
  final String lastMessageTime;

  const CommunityChatListItem({
    Key? key,
    required this.artistId,
    required this.artistName,
    required this.artistImage,
    required this.onTap,
    this.unreadCount = 0,
    this.lastMessage = '',
    this.lastMessageTime = '',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      elevation: 2.0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              // Artist Avatar
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: NetworkImage(artistImage.isNotEmpty 
                        ? artistImage 
                        : 'https://via.placeholder.com/150'),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              
              // Chat Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$artistName Community',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16.0,
                          ),
                        ),
                        if (lastMessageTime.isNotEmpty)
                          Text(
                            lastMessageTime,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12.0,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      lastMessage.isNotEmpty 
                          ? lastMessage 
                          : 'No messages yet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14.0,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Unread Badge
              if (unreadCount > 0)
                Container(
                  padding: const EdgeInsets.all(6.0),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    unreadCount > 9 ? '9+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommunityChatList extends StatefulWidget {
  final String artistId;
  final String artistName;
  final String artistImage;
  
  const CommunityChatList({
    Key? key,
    required this.artistId,
    required this.artistName,
    required this.artistImage,
  }) : super(key: key);

  @override
  _CommunityChatListState createState() => _CommunityChatListState();
}

class _CommunityChatListState extends State<CommunityChatList> {
  final CosmosRestService _cosmosService = CosmosRestService();
  String _lastMessage = '';
  String _lastMessageTime = '';
  int _unreadCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLastMessage();
  }

  Future<void> _loadLastMessage() async {
    try {
      final messages = await _cosmosService.find('community_live_chat');
      
      // Filter messages for this artist and sort by timestamp
      final filteredMessages = messages.where((msg) {
        return msg['artistId'] == widget.artistId;
      }).toList();
      
      // Sort by timestamp (newest first)
      filteredMessages.sort((a, b) {
        final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime(1970);
        final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime(1970);
        return bTime.compareTo(aTime);
      });
      
      if (filteredMessages.isNotEmpty) {
        final lastMsg = filteredMessages.first;
        setState(() {
          _lastMessage = lastMsg['text'] ?? '';
          _lastMessageTime = _formatMessageTime(lastMsg['timestamp']);
          _unreadCount = 0; // You can implement actual unread count logic here
          _isLoading = false;
        });
      } else {
        setState(() {
          _lastMessage = '';
          _lastMessageTime = '';
          _unreadCount = 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('[CHAT LIST] Error loading last message: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  String _formatMessageTime(String? timestamp) {
    if (timestamp == null) return '';
    
    final dateTime = DateTime.tryParse(timestamp);
    if (dateTime == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 7) {
      return DateFormat('MMM d, y').format(dateTime);
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    return CommunityChatListItem(
      artistId: widget.artistId,
      artistName: widget.artistName,
      artistImage: widget.artistImage,
      lastMessage: _lastMessage,
      lastMessageTime: _lastMessageTime,
      unreadCount: _unreadCount,
      onTap: () {
        // Close any open dialogs or bottom sheets
        Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
        
        // Navigate to the SfcsScreen with the chat tab pre-selected
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SfcsScreen(
              artistId: widget.artistId,
              artistName: widget.artistName,
              artistImage: widget.artistImage,
              initialTabIndex: 1, // Set to Chatroom tab
            ),
          ),
        );
      },
    );
  }
}
