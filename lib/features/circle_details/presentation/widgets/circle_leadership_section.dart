import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import '../../domain/entities/circle_details_entity.dart';
import 'circle_info_section.dart';

class CircleLeadershipSection extends StatelessWidget {
  final CircleDetailsEntity circle;
  final List<CircleMemberEntity> members;

  const CircleLeadershipSection({
    super.key,
    required this.circle,
    required this.members,
  });

  CircleMemberEntity? _findMember(String name) {
    if (name.isEmpty) return null;
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    for (final member in members) {
      final cleanMemberName = member.name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      if (cleanMemberName == cleanName) {
        return member;
      }
    }
    return null;
  }

  Widget _buildLeadershipDetail(BuildContext context, {
    required String role,
    required String name,
    required String city,
    required String company,
  }) {
    if (name.isEmpty) return const SizedBox.shrink();
    
    final matchedMember = _findMember(name);
    
    return CircleLeadershipDetail(
      role: role,
      name: name,
      city: city,
      company: company,
      onTap: matchedMember != null
          ? () {
              String? currentUserId;
              try {
                final peersState = context.read<PeersBloc>().state;
                if (peersState is PeersLoaded) {
                  currentUserId = peersState.currentUserId;
                }
              } catch (_) {}
              try {
                if (currentUserId == null) {
                  final profileState = context.read<ProfileBloc>().state;
                  if (profileState is ProfileSuccess) {
                    currentUserId = profileState.profile.id;
                  }
                }
              } catch (_) {}

              if (currentUserId != null && matchedMember.id == currentUserId) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(isOwnProfile: true),
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MemberProfileScreen(memberId: matchedMember.id),
                  ),
                );
              }
            }
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> activeDetails = [];

    if (circle.founderName.isNotEmpty) {
      activeDetails.add(_buildLeadershipDetail(
        context,
        role: 'Founder',
        name: circle.founderName,
        city: circle.founderCity,
        company: circle.founderCompany,
      ));
    }

    if (circle.directorName.isNotEmpty) {
      activeDetails.add(_buildLeadershipDetail(
        context,
        role: 'Circle Director',
        name: circle.directorName,
        city: circle.directorCity,
        company: circle.directorCompany,
      ));
    }

    if (circle.industryDirectorName.isNotEmpty) {
      activeDetails.add(_buildLeadershipDetail(
        context,
        role: 'Industry Director',
        name: circle.industryDirectorName,
        city: circle.industryDirectorCity,
        company: circle.industryDirectorCompany,
      ));
    }

    if (circle.dedName.isNotEmpty) {
      activeDetails.add(_buildLeadershipDetail(
        context,
        role: 'DED',
        name: circle.dedName,
        city: circle.dedCity,
        company: circle.dedCompany,
      ));
    }

    final List<Widget> children = [];
    for (int i = 0; i < activeDetails.length; i++) {
      children.add(activeDetails[i]);
      if (i < activeDetails.length - 1) {
        children.add(const Divider(height: 32));
      }
    }

    return CircleInfoSection(
      title: 'Circle Leadership Team',
      icon: Icons.admin_panel_settings_outlined,
      children: children,
    );
  }
}
