import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:unity/services/contacts_service.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';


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
  List<csc.Country> _countries = [];
  List<csc.City> _allCities = [];
  bool _isLoadingCities = false;
  bool _requestedContactPermissionOnTap = false;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _showImageError = false;

  @override
  void initState() {
    super.initState();
    final registerState = context.read<RegisterBloc>().state;
    final params = registerState.params;
    _firstNameController = TextEditingController(text: params.firstName);
    _lastNameController = TextEditingController(text: params.lastName);
    _emailController = TextEditingController(text: params.email);
    _phoneController = TextEditingController(text: params.phone);
    _cityController = TextEditingController(text: params.cityOfResidence);
    _selectedImage = registerState.profileImageFile;
    _loadCountries();
    _loadCities();
  }

  Future<void> _loadCountries() async {
    final countries = await csc.getAllCountries();
    if (mounted) {
      setState(() {
        _countries = countries;
      });
    }
  }

  Future<void> _loadCities() async {
    if (mounted) {
      setState(() {
        _isLoadingCities = true;
      });
    }
    try {
      final cities = await csc.getAllCities();
      if (mounted) {
        setState(() {
          _allCities = cities;
          _isLoadingCities = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCities = false;
        });
      }
    }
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
          allCities: _allCities,
          countries: _countries,
          isLoading: _isLoadingCities,
          onCitySelected: (city, countryName) {
            setState(() {
              _cityController.text = '${city.name}, $countryName';
            });
          },
        ),
      );
    }
  }

  Future<void> _handlePhoneTap() async {
    if (_requestedContactPermissionOnTap) return;
    final hasPerm = await ContactsService.hasPermission();
    if (!hasPerm) {
      _requestedContactPermissionOnTap = true;
      final granted = await ContactsService.requestPermission();
      if (granted && mounted) {
        _autofillPhoneNumberFromProfile();
      }
    } else {
      _autofillPhoneNumberFromProfile();
    }
  }

  Future<void> _autofillPhoneNumberFromProfile() async {
    try {
      final profile = await fc.FlutterContacts.profile.get();
      if (profile != null && profile.phones.isNotEmpty) {
        final rawPhone = profile.phones.first.number;
        final normalized = _cleanAndNormalizePhone(rawPhone);
        if (normalized.isNotEmpty && mounted) {
          setState(() {
            _phoneController.text = normalized;
          });
        }
      }
    } catch (e) {
      debugPrint('[PersonalInfoStep] Error fetching own profile: $e');
    }
  }

  String _cleanAndNormalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    return digits;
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
        setState(() {
          _selectedImage = File(image.path);
          _showImageError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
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
                leading: const Icon(Icons.photo_library, color: AppColor.buttonbackgroundcolor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColor.buttonbackgroundcolor),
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

    if (isFormValid) {
      context.read<RegisterBloc>().add(
        UpdatePersonalInfo(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          cityOfResidence: _cityController.text.trim(),
          profileImageFile: _selectedImage,
        ),
      );
      context.read<RegisterBloc>().add(const NextStep());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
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
                          color: _showImageError ? Colors.red.shade700 : AppColor.buttonbackgroundcolor,
                          width: 2,
                        ),
                      ),
                      child: ClipOval(
                        child: _selectedImage != null
                            ? Image.file(
                                _selectedImage!,
                                fit: BoxFit.cover,
                              )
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
                      style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _showImageSourceDialog,
                      icon: const Icon(Icons.add_a_photo, size: 16, color: Colors.white),
                      label: Text(
                        _selectedImage != null ? 'Change Picture' : 'Select Picture',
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
                style: TextStyle(color: Colors.red.shade700, fontSize: 12),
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
                  validator: (value) =>
                      value?.isEmpty ?? true ? 'First name is required' : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: CustomTextField(
                  controller: _lastNameController,
                  label: 'Last Name',
                  hint: 'Last name',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      value?.isEmpty ?? true ? 'Last name is required' : null,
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
            validator: (value) {
              if (value?.isEmpty ?? true) return 'Email is required';
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(value!)) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _phoneController,
            label: 'Phone Number',
            hint: 'Enter your 10-digit phone number',
            keyboardType: TextInputType.phone,
            onTap: _handlePhoneTap,
            validator: (value) {
              if (value?.isEmpty ?? true) return 'Phone number is required';
              if (value!.length != 10) return 'Phone must be 10 digits';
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
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              size: 20,
              color: AppColor.buttonbackgroundcolor,
            ),
            validator: (value) =>
                value?.isEmpty ?? true ? 'City is required' : null,
          ),
          const SizedBox(height: 32),
          PrimaryPillButton(label: 'Next', onPressed: _onNext),
        ],
      ),
    );
  }
}


