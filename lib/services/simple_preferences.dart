import 'package:flutter/material.dart';

class SimplePreferences {
  static String? _pendingAudioRoomId;
  static String? _pendingBlendUsername;
  static String? _pendingProfileUsername;

  String? getString(String key) {
    switch (key) {
      case 'pendingAudioRoomId':
        return _pendingAudioRoomId;
      case 'pendingBlendUsername':
        return _pendingBlendUsername;
      case 'pendingProfileUsername':
        return _pendingProfileUsername;
      default:
        return null;
    }
  }

  void setString(String key, String value) {
    switch (key) {
      case 'pendingAudioRoomId':
        _pendingAudioRoomId = value;
        break;
      case 'pendingBlendUsername':
        _pendingBlendUsername = value;
        break;  
      case 'pendingProfileUsername':
        _pendingProfileUsername = value;
        break;
    }
  }

  void remove(String key) {
    switch (key) {
      case 'pendingAudioRoomId':
        _pendingAudioRoomId = null;
        break;
      case 'pendingBlendUsername':
        _pendingBlendUsername = null;
        break;
      case 'pendingProfileUsername':
        _pendingProfileUsername = null;
        break;
    }
  }

  // Check if any pending deep link exists
  bool hasAnyPendingDeepLink() {
    return _pendingAudioRoomId != null || 
           _pendingBlendUsername != null || 
           _pendingProfileUsername != null;
  }
}

final SimplePreferences prefs = SimplePreferences();