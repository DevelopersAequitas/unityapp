import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/features/circles/data/datasources/circle_remote_data_source.dart';
import 'package:unity/features/circles/data/repositories_impl/circle_repository_impl.dart';
import 'package:unity/features/circles/domain/usecases/get_circle_members_usecase.dart';
import '../bloc/circle_members_bloc.dart';
import '../widgets/circle_member_tile.dart';

class CircleMembersScreen extends StatelessWidget {
  final String circleId;
  final bool isJoined;

  const CircleMembersScreen({
    super.key,
    required this.circleId,
    required this.isJoined,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repository = CircleRepositoryImpl(
          CircleRemoteDataSourceImpl(ApiService()),
        );
        return CircleMembersBloc(
          getCircleMembersUseCase: GetCircleMembersUseCase(repository),
        )..add(FetchCircleMembersEvent(circleId));
      },
      child: _CircleMembersView(circleId: circleId, isJoined: isJoined),
    );
  }
}

class _CircleMembersView extends StatefulWidget {
  final String circleId;
  final bool isJoined;

  const _CircleMembersView({required this.circleId, required this.isJoined});

  @override
  State<_CircleMembersView> createState() => _CircleMembersViewState();
}

class _CircleMembersViewState extends State<_CircleMembersView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      context.read<CircleMembersBloc>().add(
        SearchCircleMembersEvent(_searchController.text),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search members...',
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textTertiary,
                  ),
                  border: InputBorder.none,
                ),
                style: AppTypography.bodyMedium,
              )
            : Text(
                'Members',
                style: AppTypography.title.copyWith(color: Colors.black),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Iconsax.search_normal_1,
              color: Colors.black,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: BlocBuilder<CircleMembersBloc, CircleMembersState>(
              builder: (context, state) {
                if (state is CircleMembersLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is CircleMembersLoaded) {
                  if (state.filteredMembers.isEmpty) {
                    return Center(
                      child: Text(
                        'No members found',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.textTertiary,
                        ),
                      ),
                    );
                  }
                  return BlocBuilder<PeersBloc, PeersState>(
                    builder: (context, peersState) {
                      final currentUserId = (peersState is PeersLoaded)
                          ? peersState.currentUserId
                          : null;

                      return RefreshIndicator(
                        onRefresh: () async {
                          context.read<CircleMembersBloc>().add(
                            FetchCircleMembersEvent(widget.circleId),
                          );
                          context.read<PeersBloc>().add(
                            const LoadPeersData(forceRefresh: true),
                          );
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: state.filteredMembers.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            color: Colors.grey.shade100,
                            indent: 88,
                          ),
                          itemBuilder: (context, index) {
                            final member = state.filteredMembers[index];
                            return CircleMemberTile(
                              member: member,
                              onTap: () {
                                if (member.id == currentUserId) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const ProfileScreen(
                                        isOwnProfile: true,
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                if (!widget.isJoined) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Join the circle to view member profiles.',
                                      ),
                                      backgroundColor:
                                          AppColor.buttonbackgroundcolor,
                                    ),
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => MemberProfileScreen(
                                      memberId: member.id,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      );
                    },
                  );
                } else if (state is CircleMembersError) {
                  return Center(child: Text(state.message));
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
