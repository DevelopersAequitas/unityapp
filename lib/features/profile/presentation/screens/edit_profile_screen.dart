import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_form.dart';
import 'package:unity/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/upload_profile_file_usecase.dart';
import 'package:unity/features/profile/domain/usecases/download_image_usecase.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

/// Pale lavender (top) → warm cream (bottom), aligned with Profile Settings reference UI.
BoxDecoration get _profileSettingsGradientDecoration => const BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEDE8F5), Color(0xFFF7F2FB), Color(0xFFFFF8F1)],
    stops: [0.0, 0.42, 1.0],
  ),
);

class EditProfileScreen extends StatelessWidget {
  final UserProfile profile;
  final int? initialSection;

  const EditProfileScreen({
    super.key,
    required this.profile,
    this.initialSection,
  });

  @override
  Widget build(BuildContext context) {
    final dataSource = ProfileRemoteDataSourceImpl();
    final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);

    return BlocProvider(
      create: (context) => EditProfileBloc(
        updateProfileUseCase: UpdateProfileUseCase(repository),
        uploadProfileFileUseCase: UploadProfileFileUseCase(repository),
        downloadImageUseCase: DownloadImageUseCase(repository),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: _profileSettingsGradientDecoration,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SharedAppBar(titleText: 'Profile Settings'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 32.0),
                    child: EditProfileForm(
                      profile: profile,
                      initialSection: initialSection,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
