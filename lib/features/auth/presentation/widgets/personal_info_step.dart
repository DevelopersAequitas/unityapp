import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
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

  @override
  void initState() {
    super.initState();
    final params = context.read<RegisterBloc>().state.params;
    _firstNameController = TextEditingController(text: params.firstName);
    _lastNameController = TextEditingController(text: params.lastName);
    _emailController = TextEditingController(text: params.email);
    _phoneController = TextEditingController(text: params.phone);
    _cityController = TextEditingController(text: params.cityOfResidence);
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

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onNext() {
    if (_formKey.currentState!.validate()) {
      context.read<RegisterBloc>().add(
        UpdatePersonalInfo(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          cityOfResidence: _cityController.text.trim(),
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
          CustomTextField(
            controller: _firstNameController,
            label: 'First Name',
            hint: 'Enter your first name',
            textCapitalization: TextCapitalization.words,
            validator: (value) =>
                value?.isEmpty ?? true ? 'First name is required' : null,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _lastNameController,
            label: 'Last Name',
            hint: 'Enter your last name',
            textCapitalization: TextCapitalization.words,
            validator: (value) =>
                value?.isEmpty ?? true ? 'Last name is required' : null,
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
            validator: (value) {
              if (value?.isEmpty ?? true) return 'Phone number is required';
              if (value!.length != 10) return 'Phone must be 10 digits';
              return null;
            },
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'City of Residence',
                style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              TypeAheadField<csc.City>(
                controller: _cityController,
                suggestionsCallback: (search) async {
                  if (search.length < 3) return [];
                  // Get all cities and filter by search term
                  final allCities = await csc.getAllCities();
                  return allCities
                      .where(
                        (city) => city.name.toLowerCase().startsWith(
                          search.toLowerCase(),
                        ),
                      )
                      .take(10)
                      .toList();
                },
                builder: (context, controller, focusNode) {
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: InputDecoration(
                      hintText: 'Search city',
                      hintStyle: AppTypography.inputHint.withColor(
                        Colors.grey.shade400,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      // prefixIcon: const Icon(Icons.location_city, color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColor.buttonbackgroundcolor,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'City is required' : null,
                  );
                },
                onSelected: (city) {
                  final country = _countries.firstWhere(
                    (c) => c.isoCode == city.countryCode,
                    orElse: () => csc.Country(
                      name: city.countryCode,
                      isoCode: city.countryCode,
                      phoneCode: '',
                      currency: '',
                      flag: '',
                      latitude: '',
                      longitude: '',
                    ),
                  );
                  _cityController.text = '${city.name}, ${country.name}';
                },
                itemBuilder: (context, city) {
                  final country = _countries.firstWhere(
                    (c) => c.isoCode == city.countryCode,
                    orElse: () => csc.Country(
                      name: city.countryCode,
                      isoCode: city.countryCode,
                      phoneCode: '',
                      currency: '',
                      flag: '',
                      latitude: '',
                      longitude: '',
                    ),
                  );

                  return Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFEEEEEE)),
                      ),
                    ),
                    child: Material(
                      color: Colors.white,
                      child: ListTile(
                        leading: const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppColor.buttonbackgroundcolor,
                        ),
                        title: Text(
                          '${city.name}, ${country.name}',
                          style: AppTypography.body.withColor(Colors.black),
                        ),
                        dense: true,
                      ),
                    ),
                  );
                },
                emptyBuilder: (context) => Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(16),
                  child: Text('No city found', style: AppTypography.body),
                ),
                decorationBuilder: (context, child) => Material(
                  type: MaterialType.card,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(10),
                  child: child,
                ),
                debounceDuration: const Duration(milliseconds: 300),
              ),
            ],
          ),
          const SizedBox(height: 32),
          PrimaryPillButton(label: 'Next', onPressed: _onNext),
        ],
      ),
    );
  }
}
