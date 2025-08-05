class LiveRoom {
  final String id;
  final String title;
  final String hostName;
  final String hostId;
  final String hostEmail;
  final bool isActive;
  final bool isLive;
  final DateTime createdAt;
  final String type;
  final String mode;
  final bool isForSuperfan;
  final List<String> topics;
  final List<Map<String, dynamic>> participants;
  final List<Map<String, dynamic>> guests;
  final String callId;
  final String? collab;
  final String? agendaText;
  final String? goals;
  final Map<String, dynamic>? poll;
  final String? username; // Add this field for display name

  LiveRoom({
    required this.id,
    required this.title,
    required this.hostName,
    required this.hostId,
    required this.hostEmail,
    required this.isActive,
    required this.isLive,
    required this.createdAt,
    required this.type,
    required this.mode,
    required this.isForSuperfan,
    required this.topics,
    required this.participants,
    required this.guests,
    required this.callId,
    this.collab,
    this.agendaText,
    this.goals,
    this.poll,
    this.username,
  });

  factory LiveRoom.fromJson(Map<String, dynamic> json) {
    return LiveRoom(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      hostName: json['hostName'] ?? '',
      hostId: json['hostId'] ?? '',
      hostEmail: json['hostEmail'] ?? '',
      isActive: json['isActive'] ?? false,
      isLive: json['isLive'] ?? false,
      createdAt: _parseDate(json['createdAt']),
      type: json['type'] ?? '',
      mode: json['mode'] ?? '',
      isForSuperfan: json['isForSuperfan'] ?? false,
      topics: List<String>.from(json['topics'] ?? []),
      participants: List<Map<String, dynamic>>.from(json['participants'] ?? []),
      guests: List<Map<String, dynamic>>.from(json['guests'] ?? []),
      callId: json['callId'] ?? json['id'] ?? '',
      collab: json['collab'],
      agendaText: json['agendaText'],
      goals: json['goals'],
      poll: json['poll'] != null ? Map<String, dynamic>.from(json['poll']) : null,
      username: json['username'],
    );
  }

  // Helper method to parse CosmosDB date format
  static DateTime _parseDate(dynamic dateValue) {
    if (dateValue == null) return DateTime.now();
    
    // Handle string dates
    if (dateValue is String) {
      return DateTime.tryParse(dateValue) ?? DateTime.now();
    }
    
    // Handle CosmosDB date format: {"$date": "2025-06-29T06:12:20.633Z"}
    if (dateValue is Map && dateValue.containsKey('\$date')) {
      final dateString = dateValue['\$date'];
      if (dateString is String) {
        return DateTime.tryParse(dateString) ?? DateTime.now();
      }
    }
    
    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'hostName': hostName,
      'hostId': hostId,
      'hostEmail': hostEmail,
      'isActive': isActive,
      'isLive': isLive,
      'createdAt': createdAt.toIso8601String(),
      'type': type,
      'mode': mode,
      'isForSuperfan': isForSuperfan,
      'topics': topics,
      'participants': participants,
      'guests': guests,
      'callId': callId,
      'collab': collab,
      'agendaText': agendaText,
      'goals': goals,
      'poll': poll,
      'username': username,
    };
  }
}