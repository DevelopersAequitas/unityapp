import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:phone_number_hint/phone_number_hint.dart';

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
  bool _requestedContactPermissionOnTap = false;
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _showImageError = false;

  String _selectedCountryCode = '+91';
  String _selectedCountryFlag = '🇮🇳';
  final List<String> _countryCodes = [
    '+91', // India
    '+1', // USA/Canada
    '+44', // UK
    '+971', // UAE
    '+61', // Australia
    '+65', // Singapore
    '+966', // Saudi Arabia
    '+974', // Qatar
    '+965', // Kuwait
    '+973', // Bahrain
    '+968', // Oman
  ];

  String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '';
    try {
      int firstLetter =
          countryCode.toUpperCase().codeUnitAt(0) - 0x41 + 0x1F1E6;
      int secondLetter =
          countryCode.toUpperCase().codeUnitAt(1) - 0x41 + 0x1F1E6;
      return String.fromCharCode(firstLetter) +
          String.fromCharCode(secondLetter);
    } catch (_) {
      return '';
    }
  }

  void _showCountryCodePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _CountryCodePickerBottomSheet(
          countries: _countries,
          onSelected: (csc.Country country) {
            setState(() {
              _selectedCountryCode = country.phoneCode.startsWith('+')
                  ? country.phoneCode
                  : '+${country.phoneCode}';
              _selectedCountryFlag = _countryCodeToEmoji(country.isoCode);
            });
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    final registerState = context.read<RegisterBloc>().state;
    final params = registerState.params;
    _firstNameController = TextEditingController(text: params.firstName);
    _lastNameController = TextEditingController(text: params.lastName);
    _emailController = TextEditingController(text: params.email);

    String initialPhone = params.phone;
    for (final code in _countryCodes) {
      if (initialPhone.startsWith(code)) {
        _selectedCountryCode = code;
        initialPhone = initialPhone.substring(code.length);
        break;
      }
    }
    _phoneController = TextEditingController(text: initialPhone);

    // Set initial flag based on country code
    if (_selectedCountryCode == '+1') {
      _selectedCountryFlag = '🇺🇸';
    } else if (_selectedCountryCode == '+44') {
      _selectedCountryFlag = '🇬🇧';
    } else if (_selectedCountryCode == '+971') {
      _selectedCountryFlag = '🇦🇪';
    } else {
      _selectedCountryFlag = '🇮🇳';
    }

    _cityController = TextEditingController(text: params.cityOfResidence);
    _selectedImage = registerState.profileImageFile;
    _loadCountries();
  }

  Future<void> _loadCountries() async {
    final countries = await csc.getAllCountries();
    if (mounted) {
      setState(() {
        _countries = countries;
      });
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
    if (Platform.isAndroid) {
      try {
        final hintPlugin = PhoneNumberHint();
        final String? result = await hintPlugin.requestHint();
        if (result != null && result.isNotEmpty && mounted) {
          String cleaned = result;
          if (cleaned.startsWith('+')) {
            final sortedCodes = List<String>.from(_countryCodes)
              ..sort((a, b) => b.length.compareTo(a.length));
            for (final code in sortedCodes) {
              if (cleaned.startsWith(code)) {
                final digits = cleaned.substring(code.length).replaceAll(RegExp(r'[^0-9]'), '');
                setState(() {
                  _selectedCountryCode = code;
                  if (code == '+1') {
                    _selectedCountryFlag = '🇺🇸';
                  } else if (code == '+44') {
                    _selectedCountryFlag = '🇬🇧';
                  } else if (code == '+971') {
                    _selectedCountryFlag = '🇦🇪';
                  } else if (code == '+91') {
                    _selectedCountryFlag = '🇮🇳';
                  } else {
                    final phoneCodeNoPlus = code.replaceAll('+', '');
                    try {
                      final match = _countries.firstWhere(
                        (c) => c.phoneCode == phoneCodeNoPlus,
                      );
                      _selectedCountryFlag = _countryCodeToEmoji(match.isoCode);
                    } catch (_) {}
                  }
                  _phoneController.text = digits;
                });
                return;
              }
            }
          }
          final digits = cleaned.replaceAll(RegExp(r'[^0-9]'), '');
          setState(() {
            _phoneController.text = digits;
          });
        }
      } catch (e) {
        debugPrint('[PersonalInfoStep] Error requesting phone number hint: $e');
      }
      return;
    }

    // iOS flow: directly request native permission, no custom explanatory dialog
    if (_requestedContactPermissionOnTap) return;
    final hasPerm = await ContactsService.hasPermission();
    if (!hasPerm) {
      _requestedContactPermissionOnTap = true;
      final granted = await ContactsService.requestPermission(
        openSettingsIfDenied: false,
      );
      if (granted && mounted) {
        _autofillPhoneNumberFromProfile();
      }
    } else {
      _autofillPhoneNumberFromProfile();
    }
  }

  Future<void> _autofillPhoneNumberFromProfile() async {
    if (Platform.isAndroid) {
      return;
    }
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
                leading: const Icon(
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
                leading: const Icon(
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

    if (isFormValid) {
      final combinedPhone =
          '$_selectedCountryCode${_phoneController.text.trim()}';
      context.read<RegisterBloc>().add(
        UpdatePersonalInfo(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
          phone: combinedPhone,
          cityOfResidence: _cityController.text.trim(),
          profileImageFile: _selectedImage,
        ),
      );
      context.read<RegisterBloc>().add(const NextStep());
    }
  }

  @override
  Widget build(BuildContext context) {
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
                              ? Colors.red.shade700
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
                  autofillHints: const [AutofillHints.givenName],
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
                  autofillHints: const [AutofillHints.familyName],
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
            autofillHints: const [AutofillHints.email],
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
            hint: 'Enter your phone number',
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofillHints: const [AutofillHints.telephoneNumber],
            onTap: _handlePhoneTap,
            prefixIcon: GestureDetector(
              onTap: _showCountryCodePicker,
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_selectedCountryFlag $_selectedCountryCode',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 20),
                    Container(
                      width: 1,
                      height: 24,
                      color: Colors.grey.shade300,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ],
                ),
              ),
            ),
            validator: (value) {
              if (value?.isEmpty ?? true) return 'Phone number is required';
              if (value!.length < 8 || value.length > 15) {
                return 'Enter a valid phone number';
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
    ));
  }
}

class _CountryCodePickerBottomSheet extends StatefulWidget {
  final List<csc.Country> countries;
  final ValueChanged<csc.Country> onSelected;

  const _CountryCodePickerBottomSheet({
    required this.countries,
    required this.onSelected,
  });

  @override
  State<_CountryCodePickerBottomSheet> createState() =>
      _CountryCodePickerBottomSheetState();
}

class _CountryCodePickerBottomSheetState
    extends State<_CountryCodePickerBottomSheet> {
  late List<csc.Country> _filteredCountries;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredCountries = widget.countries;
  }

  void _filterCountries(String query) {
    setState(() {
      _filteredCountries = widget.countries
          .where(
            (c) =>
                c.name.toLowerCase().contains(query.toLowerCase()) ||
                c.phoneCode.contains(query) ||
                c.isoCode.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    });
  }

  String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '';
    try {
      int firstLetter =
          countryCode.toUpperCase().codeUnitAt(0) - 0x41 + 0x1F1E6;
      int secondLetter =
          countryCode.toUpperCase().codeUnitAt(1) - 0x41 + 0x1F1E6;
      return String.fromCharCode(firstLetter) +
          String.fromCharCode(secondLetter);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      margin: EdgeInsets.only(bottom: keyboardHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Select Country Code',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColor.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              onChanged: _filterCountries,
              decoration: InputDecoration(
                hintText: 'Search country or dial code...',
                prefixIcon: const Icon(Icons.search),
                hintStyle: AppTypography.inputHint.withColor(
                  Colors.grey.shade400,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColor.primary, width: 2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCountries.length,
              itemBuilder: (context, index) {
                final country = _filteredCountries[index];
                final flag = _countryCodeToEmoji(country.isoCode);
                final code = country.phoneCode.startsWith('+')
                    ? country.phoneCode
                    : '+${country.phoneCode}';
                return ListTile(
                  leading: Text(flag, style: const TextStyle(fontSize: 24)),
                  title: Text(
                    country.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: Text(
                    code,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColor.primary,
                    ),
                  ),
                  onTap: () {
                    widget.onSelected(country);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
