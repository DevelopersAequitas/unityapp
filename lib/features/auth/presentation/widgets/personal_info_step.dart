import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/widgets/phone_input_text_field.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class PersonalInfoStep extends StatefulWidget {
  const PersonalInfoStep({super.key});

  @override
  State<PersonalInfoStep> createState() => _PersonalInfoStepState();
}

class _PersonalInfoStepState extends State<PersonalInfoStep> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _showImageError = false;
  String _selectedCountryCode = '+91';

  String _selectedCityName = '';
  String _selectedState = '';
  String _selectedCountry = '';

  @override
  void initState() {
    super.initState();
    final registerState = context.read<RegisterBloc>().state;
    final params = registerState.params;
    _firstNameController = TextEditingController(text: params.firstName);
    _lastNameController = TextEditingController(text: params.lastName);
    _emailController = TextEditingController(text: params.email);

    String initialPhone = params.phone;
    if (initialPhone.startsWith('+')) {
      for (final code in ['+91', '+1', '+44', '+971', '+61', '+65', '+966']) {
        if (initialPhone.startsWith(code)) {
          _selectedCountryCode = code;
          initialPhone = initialPhone.substring(code.length);
          break;
        }
      }
    }
    _phoneController = TextEditingController(text: initialPhone);

    _selectedCityName = params.cityOfResidence;
    _selectedState = params.state;
    _selectedCountry = params.country;
    String initialCityDisplay = params.cityOfResidence;
    if (params.state.isNotEmpty && params.country.isNotEmpty) {
      initialCityDisplay =
          '${params.cityOfResidence}, ${params.state}, ${params.country}';
    }
    _cityController = TextEditingController(text: initialCityDisplay);
    _selectedImage = registerState.profileImageFile;
  }

  Future<void> _handleCityTap() async {
    var status = await Permission.location.status;
    if (!status.isGranted) {
      status = await Permission.location.request();
    }

    if (mounted) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => CitySearchBottomSheet(
          onCitySelected: (city, countryName) {
            setState(() {
              _selectedCityName = city.name;
              _selectedState = city.stateCode;
              _selectedCountry = city.countryCode.isNotEmpty
                  ? city.countryCode
                  : countryName;
              _cityController.text = city.stateCode.isNotEmpty
                  ? '${city.name}, ${city.stateCode}, $countryName'
                  : '${city.name}, $countryName';
            });
          },
        ),
      );
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 85,
      );
      if (image != null) {
        final croppedFile = await ImageCropper().cropImage(
          sourcePath: image.path,
          aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop Image',
              toolbarColor: AppColor.buttonbackgroundcolor,
              toolbarWidgetColor: Colors.white,
              initAspectRatio: CropAspectRatioPreset.square,
              lockAspectRatio: true,
            ),
            IOSUiSettings(title: 'Crop Image'),
          ],
        );
        if (croppedFile != null) {
          setState(() {
            _selectedImage = File(croppedFile.path);
            _showImageError = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Error picking image: ${e.toString()}',
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  Icons.photo_library,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _onNext() {
    bool isFormValid = _formKey.currentState!.validate();
    if (_selectedImage == null) {
      setState(() {
        _showImageError = true;
      });
      isFormValid = false;
    } else {
      setState(() {
        _showImageError = false;
      });
    }

    if (!isFormValid) return;

    final email = _emailController.text.trim();
    final phoneDigits = _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');
    if (_selectedCountryCode == '+91' && phoneDigits.length != 10) {
      AppSnackBar.showError(context, 'Phone number must be 10 digits');
      return;
    }
    final combinedPhone = '$_selectedCountryCode$phoneDigits';

    context.read<RegisterBloc>().add(
          ValidateAndProceedPersonalInfo(
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            email: email,
            phone: combinedPhone,
            cityOfResidence: _selectedCityName.isNotEmpty
                ? _selectedCityName
                : _cityController.text.trim(),
            state: _selectedState,
            country: _selectedCountry,
            profileImageFile: _selectedImage,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBloc, RegisterState>(
      listener: (context, state) {
        if (state.emailError != null || state.phoneError != null) {
          _formKey.currentState?.validate();
          if (state.emailError != null && state.phoneError != null) {
            AppSnackBar.showError(
              context,
              'Email and phone number are already registered. Please login or use different details.',
            );
          } else if (state.emailError != null) {
            AppSnackBar.showError(
              context,
              state.emailError!,
            );
          } else if (state.phoneError != null) {
            AppSnackBar.showError(
              context,
              state.phoneError!,
            );
          }
        }
      },
      builder: (context, state) {
        return AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: _showImageSourceDialog,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.grey.shade100,
                              border: Border.all(
                                color: _showImageError
                                    ? Theme.of(context).colorScheme.error
                                    : AppColor.buttonbackgroundcolor,
                                width: 2,
                              ),
                            ),
                            child: ClipOval(
                              child: _selectedImage != null
                                  ? Image.file(_selectedImage!, fit: BoxFit.cover)
                                  : Icon(
                                      Icons.person,
                                      size: 40,
                                      color: Colors.grey.shade400,
                                    ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _showImageSourceDialog,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColor.buttonbackgroundcolor,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Profile Picture *',
                            style: AppTypography.inputLabel.withColor(
                              Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: _showImageSourceDialog,
                            icon: const Icon(
                              Icons.add_a_photo,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              _selectedImage != null
                                  ? 'Change Picture'
                                  : 'Select Picture',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_showImageError) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0),
                    child: Text(
                      'Profile picture is required',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _firstNameController,
                        label: 'First Name',
                        hint: 'First name',
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.givenName],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\.\-']")),
                          LengthLimitingTextInputFormatter(50),
                        ],
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return 'First name is required';
                          if (RegExp(r'[0-9]').hasMatch(trimmed)) {
                            return 'First name cannot contain numbers';
                          }
                          if (trimmed.length < 2) {
                            return 'First name must be at least 2 characters';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: CustomTextField(
                        controller: _lastNameController,
                        label: 'Last Name',
                        hint: 'Last name',
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.familyName],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\.\-']")),
                          LengthLimitingTextInputFormatter(50),
                        ],
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return 'Last name is required';
                          if (RegExp(r'[0-9]').hasMatch(trimmed)) {
                            return 'Last name cannot contain numbers';
                          }
                          if (trimmed.length < 2) {
                            return 'Last name must be at least 2 characters';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: 'Enter your email address',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  onChanged: (val) {
                    if (state.emailError != null) {
                      context.read<RegisterBloc>().add(
                            const ClearIdentifierErrors(
                              clearEmail: true,
                              clearPhone: false,
                            ),
                          );
                      _formKey.currentState?.validate();
                    }
                  },
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Email is required';
                    if (!RegExp(
                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                    ).hasMatch(value!)) {
                      return 'Enter a valid email';
                    }
                    if (state.emailError != null) {
                      return state.emailError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                PhoneInputTextField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  hint: 'Enter your phone number',
                  initialCountryCode: _selectedCountryCode,
                  maxLength: 10,
                  onCountryCodeChanged: (code) {
                    setState(() {
                      _selectedCountryCode = code;
                    });
                    if (state.phoneError != null) {
                      context.read<RegisterBloc>().add(
                            const ClearIdentifierErrors(
                              clearEmail: false,
                              clearPhone: true,
                            ),
                          );
                      _formKey.currentState?.validate();
                    }
                  },
                  onChanged: (val) {
                    if (state.phoneError != null) {
                      context.read<RegisterBloc>().add(
                            const ClearIdentifierErrors(
                              clearEmail: false,
                              clearPhone: true,
                            ),
                          );
                      _formKey.currentState?.validate();
                    }
                  },
                  validator: (value) {
                    if (value?.isEmpty ?? true) return 'Phone number is required';
                    final digits = value!.replaceAll(RegExp(r'\D'), '');
                    if (_selectedCountryCode == '+91' && digits.length != 10) {
                      return 'Phone number must be 10 digits';
                    }
                    if (digits.length < 8 || digits.length > 10) {
                      return 'Enter a valid phone number';
                    }
                    if (state.phoneError != null) {
                      return state.phoneError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _cityController,
                  label: 'City of Residence',
                  hint: 'Select city',
                  readOnly: true,
                  onTap: _handleCityTap,
                  prefixIcon: Icon(
                    Icons.location_on_outlined,
                    size: 20,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                  validator: (value) =>
                      value?.isEmpty ?? true ? 'City is required' : null,
                ),
                const SizedBox(height: 32),
                PrimaryPillButton(
                  label: 'Next',
                  isLoading: state.isCheckingPersonalInfo,
                  onPressed: state.isCheckingPersonalInfo ? null : _onNext,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

