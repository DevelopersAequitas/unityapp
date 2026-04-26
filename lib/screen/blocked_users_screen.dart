import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/bloc/blocked_users/blocked_users_bloc.dart';
import 'package:unity/widgets/blocked_user_widgets/index.dart';

class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BlockedUsersBloc(peerService: PeerService())
        ..add(FetchBlockedUsers()),
      child: const BlockedUsersView(),
    );
  }
}

class BlockedUsersView extends StatelessWidget {
  const BlockedUsersView({super.key});

  Future<void> _onUnblockPressed(BuildContext context, dynamic peer) async {
    final name = peer['display_name'] ?? peer['full_name'] ?? 'User';
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unblock User'),
        content: Text('Are you sure you want to unblock $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unblock'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      context.read<BlockedUsersBloc>().add(
        UnblockUser(peerId: peer['id'], name: name),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<BlockedUsersBloc, BlockedUsersState>(
      listener: (context, state) {
        if (state is UnblockSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${state.name} unblocked successfully')),
          );
        } else if (state is BlockedUsersError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: AppColor.error),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            'Blocked Users',
            style: AppTypography.headingMedium.withColor(AppColor.headingtext),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: AppColor.headingtext, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: BlocBuilder<BlockedUsersBloc, BlockedUsersState>(
          builder: (context, state) {
            if (state is BlockedUsersLoading) {
              return const BlockedUsersShimmer();
            }
            
            if (state is BlockedUsersLoaded) {
              if (state.blockedPeers.isEmpty) {
                return const BlockedUsersEmptyState();
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: state.blockedPeers.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final peer = state.blockedPeers[index];
                  return BlockedUserCard(
                    peer: peer,
                    onUnblock: () => _onUnblockPressed(context, peer),
                  );
                },
              );
            }

            if (state is BlockedUsersError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Failed to load blocked users'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<BlockedUsersBloc>().add(FetchBlockedUsers()),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
