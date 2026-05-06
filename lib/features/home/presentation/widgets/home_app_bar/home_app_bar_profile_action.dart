import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/features/home/presentation/widgets/profile_completion_avatar.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';

class HomeAppBarProfileAction extends StatelessWidget {
  final UserProfile? profile;

  const HomeAppBarProfileAction({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    return Padding(
      
      padding: const EdgeInsets.only(left: 10, right: 10),
      child: InkWell(
        
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ProfileScreen()),
          );
          if (result == true && context.mounted) {
            context.read<HomeBloc>().add(const FetchHomeStats(silent: true));
          }
        },
        borderRadius: BorderRadius.circular(999),
        child: ProfileCompletionAvatar(
          userId: profile?.id ?? '',
          avatarUrl: (profile?.avatar ?? ''),
          userName: profile?.fullName ?? 'User',
          completionPercentage: profile?.completionPercentage ?? 0,
        ),
      ),
    );
  }
}
