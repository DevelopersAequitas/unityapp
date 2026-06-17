import 'package:flutter/material.dart';
import 'package:unity/bloc/chat_list/chat_list_bloc.dart';
import 'package:unity/bloc/chat_list/chat_list_event.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class SelectContactScreen extends StatefulWidget {
  final ChatListBloc chatListBloc;
  const SelectContactScreen({super.key, required this.chatListBloc});

  @override
  State<SelectContactScreen> createState() => _SelectContactScreenState();
}

class _SelectContactScreenState extends State<SelectContactScreen> {
  final ConnectionService _connectionService = ConnectionService();
  final TextEditingController _searchController = TextEditingController();
  List<MemberListItem> _allConnections = [];
  List<MemberListItem> _filteredConnections = [];
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadConnections() async {
    try {
      final members = await _connectionService.getAllMembers(page: 1, limit: 500);
      setState(() {
        _allConnections = members;
        _filteredConnections = members;
        _isLoading = false;
      });
    } catch (e) {
      try {
        final cached = await _connectionService.getCachedMembers();
        if (cached.isNotEmpty) {
          setState(() {
            _allConnections = cached;
            _filteredConnections = cached;
            _isLoading = false;
          });
          return;
        }
      } catch (_) {}

      setState(() {
        _errorMessage = 'Failed to load members: $e';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        _filteredConnections = _allConnections;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredConnections = _allConnections.where((c) {
          final name = c.displayName.toLowerCase();
          final company = (c.companyName ?? '').toLowerCase();
          final designation = (c.designation ?? '').toLowerCase();
          return name.contains(lowerQuery) ||
              company.contains(lowerQuery) ||
              designation.contains(lowerQuery);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SharedAppBar(
        titleText: 'Select Contact',
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search members...',
                hintStyle: AppTypography.body.withColor(AppColor.textTertiary),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColor.textTertiary,
                  size: 22,
                ),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColor.primary));
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_errorMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = '';
                  });
                  _loadConnections();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_filteredConnections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _searchController.text.trim().isEmpty
                ? 'No members found.'
                : 'No members match your search.',
            style: AppTypography.body.withColor(AppColor.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: _filteredConnections.length,
      itemBuilder: (context, index) {
        final connection = _filteredConnections[index];
        final title = connection.displayName;
        final subtitle = [
          if (connection.designation != null && connection.designation!.isNotEmpty) connection.designation!,
          if (connection.companyName != null && connection.companyName!.isNotEmpty) connection.companyName!,
        ].join(' • ');

        return ListTile(
          onTap: () {
            // Signal ChatListBloc to open/create a chat with this user
            widget.chatListBloc.add(OpenChatRequested(connection));
            Navigator.pop(context); // Go back to ChatListScreen which handles the loading and push
          },
          leading: CircleAvatar(
            radius: 24,
            backgroundColor: AppColor.primary.withValues(alpha: 0.1),
            backgroundImage:
                (connection.profilePhotoUrl != null &&
                    connection.profilePhotoUrl!.isNotEmpty)
                ? NetworkImage(connection.profilePhotoUrl!)
                : null,
            child:
                (connection.profilePhotoUrl == null ||
                    connection.profilePhotoUrl!.isEmpty)
                ? Text(
                    title.isNotEmpty ? title[0].toUpperCase() : '?',
                    style: AppTypography.headingMedium.withColor(AppColor.textSecondary),
                  )
                : null,
          ),
          title: Text(
            title,
            style: AppTypography.listTitle.semiBold.withColor(AppColor.textPrimary),
          ),
          subtitle: subtitle.isNotEmpty
              ? Text(
                  subtitle,
                  style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : null,
        );
      },
    );
  }
}
