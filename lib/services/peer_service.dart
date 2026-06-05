import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';

class PeerService {
  final ApiService _apiService = ApiService();

  /// Block a peer
  Future<bool> blockPeer(String peerId, {String reason = 'Spam messages'}) async {
    try {
      final response = await _apiService.post(
        '/peers/$peerId/block',
        body: {'reason': reason},
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      debugPrint('Error blocking peer: $e');
      return false;
    }
  }

  /// Unblock a peer
  Future<bool> unblockPeer(String peerId) async {
    try {
      final response = await _apiService.delete(
        '/peers/$peerId/block',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['success'] ?? false;
      }
      return false;
    } catch (e) {
      debugPrint('Error unblocking peer: $e');
      return false;
    }
  }

  /// Get block status of a peer
  Future<Map<String, dynamic>?> getBlockStatus(String peerId) async {
    try {
      final response = await _apiService.get(
        '/peers/$peerId/block-status',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error getting block status: $e');
      return null;
    }
  }

  /// Get list of blocked peers
  Future<List<dynamic>> getBlockedPeers() async {
    try {
      final response = await _apiService.get(
        '/blocked-peers',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data']['items'] ?? [];
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error getting blocked peers: $e');
      return [];
    }
  }
}
