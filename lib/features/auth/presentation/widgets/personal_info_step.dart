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

class CitySearchBottomSheet extends StatefulWidget {
  final List<csc.City> allCities;
  final List<csc.Country> countries;
  final bool isLoading;
  final void Function(csc.City city, String countryName) onCitySelected;

  const CitySearchBottomSheet({
    super.key,
    required this.allCities,
    required this.countries,
    required this.isLoading,
    required this.onCitySelected,
  });

  @override
  State<CitySearchBottomSheet> createState() => _CitySearchBottomSheetState();
}

class _CitySearchBottomSheetState extends State<CitySearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<csc.City> _filteredCities = [];
  late final Map<String, String> _countryMap;

  @override
  void initState() {
    super.initState();
    _countryMap = {for (var c in widget.countries) c.isoCode: c.name};
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _filterCities(_searchController.text);
  }

  void _filterCities(String query) {
    if (query.trim().length < 2) {
      setState(() {
        _filteredCities = [];
      });
      return;
    }

    final lowercaseQuery = query.toLowerCase().trim();
    final results = widget.allCities.where((city) {
      return city.name.toLowerCase().contains(lowercaseQuery);
    }).take(50).toList();

    setState(() {
      _filteredCities = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPadding = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Select City of Residence',
                style: AppTypography.titleSmall.medium.copyWith(
                  color: AppColor.headingtext,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search city...',
                  hintStyle: AppTypography.inputHint.withColor(Colors.grey.shade400),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColor.buttonbackgroundcolor, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: widget.isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppColor.buttonbackgroundcolor),
                      ),
                    )
                  : _buildCityList(),
            ),
            SizedBox(height: bottomPadding + 16),
          ],
        ),
      ),
    );
  }

  Widget _buildCityList() {
    final query = _searchController.text.trim();
    if (query.length < 2) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'Type at least 2 characters to search',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    if (_filteredCities.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_outlined, size: 48, color: Colors.grey.shade300),
            const SizedBox(height: 12),
            Text(
              'No cities found for "$query"',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _filteredCities.length,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemBuilder: (context, index) {
        final city = _filteredCities[index];
        final countryName = _countryMap[city.countryCode] ?? city.countryCode;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.grey.shade100),
            ),
          ),
          child: ListTile(
            leading: const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColor.buttonbackgroundcolor,
            ),
            title: Text(
              city.name,
              style: AppTypography.body.bold.copyWith(color: Colors.black),
            ),
            subtitle: Text(
              countryName,
              style: AppTypography.bodySmall.copyWith(color: Colors.grey.shade600),
            ),
            onTap: () {
              widget.onCitySelected(city, countryName);
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }
}


