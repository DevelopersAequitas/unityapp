import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:phone_number_hint/phone_number_hint.dart';
import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:unity/services/contacts_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';

class PhoneInputTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onCountryCodeChanged;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool readOnly;
  final FocusNode? focusNode;
  final String initialCountryCode;
  final int? maxLength;

  const PhoneInputTextField({
    super.key,
    required this.controller,
    this.label = 'Phone Number',
    this.hint = 'Enter your phone number',
    this.validator,
    this.onCountryCodeChanged,
    this.onChanged,
    this.enabled = true,
    this.readOnly = false,
    this.focusNode,
    this.initialCountryCode = '+91',
    this.maxLength,
  });

  @override
  State<PhoneInputTextField> createState() => PhoneInputTextFieldState();
}

class PhoneInputTextFieldState extends State<PhoneInputTextField> {
  late String selectedCountryCode;
  late String selectedCountryFlag;
  List<csc.Country> _countries = [];
  bool _requestedContactPermissionOnTap = false;
  bool _hasPromptedPhoneHint = false;

  int get effectiveMaxLength =>
      widget.maxLength ?? (selectedCountryCode == '+91' ? 10 : 15);

  String get fullPhoneNumber => '$selectedCountryCode${widget.controller.text.trim()}';

  @override
  void initState() {
    super.initState();
    selectedCountryCode = widget.initialCountryCode;
    selectedCountryFlag = _getFallbackFlag(selectedCountryCode);

    // Synchronously parse prefilled number to remove '+' immediately
    _parsePrefilledNumberSync();

    if (widget.controller.text.trim().isNotEmpty) {
      _hasPromptedPhoneHint = true;
    }

    _loadCountries();
  }

  @override
  void didUpdateWidget(covariant PhoneInputTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCountryCode != oldWidget.initialCountryCode &&
        widget.initialCountryCode.isNotEmpty) {
      setState(() {
        selectedCountryCode = widget.initialCountryCode;
        selectedCountryFlag = _getFallbackFlag(selectedCountryCode);
      });
    }
  }

  void _parsePrefilledNumberSync() {
    String text = widget.controller.text.trim();
    if (text.isEmpty) return;
    if (_countries.isNotEmpty) {
      _parsePrefilledNumberWithCountries();
    }
  }

  String _getFallbackFlag(String code) {
    if (code == '+1') return '🇺🇸';
    if (code == '+44') return '🇬🇧';
    if (code == '+971') return '🇦🇪';
    if (code == '+91') return '🇮🇳';
    if (code == '+61') return '🇦🇺';
    if (code == '+65') return '🇸🇬';
    if (code == '+966') return '🇸🇦';
    return '🌐';
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await csc.getAllCountries();
      if (mounted) {
        setState(() {
          _countries = countries;
        });
        _parsePrefilledNumberWithCountries();
      }
    } catch (e) {
      debugPrint('[PhoneInputTextField] Error loading countries: $e');
    }
  }

  void _parsePrefilledNumberWithCountries() {
    String text = widget.controller.text.trim();
    if (_countries.isEmpty) return;

    final sortedCountries = List<csc.Country>.from(_countries)
      ..sort((a, b) => b.phoneCode.length.compareTo(a.phoneCode.length));

    if (text.startsWith('+')) {
      for (final country in sortedCountries) {
        final code = country.phoneCode.startsWith('+')
            ? country.phoneCode
            : '+${country.phoneCode}';
        if (text.startsWith(code)) {
          final flag = _countryCodeToEmoji(country.isoCode);
          setState(() {
            selectedCountryCode = code;
            selectedCountryFlag = flag.isNotEmpty ? flag : _getFallbackFlag(code);
            widget.controller.text = text.substring(code.length).replaceAll(RegExp(r'[^0-9]'), '');
          });
          widget.onCountryCodeChanged?.call(code);
          break;
        }
      }
    } else {
      final cleanDigits = text.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanDigits.length > 10) {
        for (final country in sortedCountries) {
          if (cleanDigits.startsWith(country.phoneCode)) {
            final code = country.phoneCode.startsWith('+')
                ? country.phoneCode
                : '+${country.phoneCode}';
            final flag = _countryCodeToEmoji(country.isoCode);
            final subscriberDigits = cleanDigits.substring(country.phoneCode.length);
            setState(() {
              selectedCountryCode = code;
              selectedCountryFlag = flag.isNotEmpty ? flag : _getFallbackFlag(code);
              widget.controller.text = subscriberDigits;
            });
            widget.onCountryCodeChanged?.call(code);
            break;
          }
        }
      } else {
        final rawCode = selectedCountryCode.replaceAll('+', '');
        try {
          final match = sortedCountries.firstWhere((c) => c.phoneCode == rawCode);
          final flag = _countryCodeToEmoji(match.isoCode);
          if (flag.isNotEmpty && mounted) {
            setState(() {
              selectedCountryFlag = flag;
            });
          }
        } catch (_) {}
      }
    }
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

  void _showCountryCodePicker() {
    if (!widget.enabled || widget.readOnly) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _CountryCodePickerBottomSheet(
          countries: _countries,
          onSelected: (csc.Country country) {
            final newCode = country.phoneCode.startsWith('+')
                ? country.phoneCode
                : '+${country.phoneCode}';
            final newFlag = _countryCodeToEmoji(country.isoCode);
            setState(() {
              selectedCountryCode = newCode;
              selectedCountryFlag = newFlag.isNotEmpty ? newFlag : '🌐';
              if (widget.controller.text.length > effectiveMaxLength) {
                widget.controller.text =
                    widget.controller.text.substring(0, effectiveMaxLength);
              }
            });
            widget.onCountryCodeChanged?.call(newCode);
            widget.onChanged?.call(fullPhoneNumber);
          },
        );
      },
    );
  }

  Future<void> _handlePhoneTap() async {
    if (_hasPromptedPhoneHint) return;
    _hasPromptedPhoneHint = true;

    if (Platform.isAndroid) {
      try {
        final hintPlugin = PhoneNumberHint();
        final String? result = await hintPlugin.requestHint();
        if (result != null && result.isNotEmpty && mounted) {
          String cleaned = result;
          if (cleaned.startsWith('+') && _countries.isNotEmpty) {
            final sortedCountries = List<csc.Country>.from(_countries)
              ..sort((a, b) => b.phoneCode.length.compareTo(a.phoneCode.length));

            for (final country in sortedCountries) {
              final code = country.phoneCode.startsWith('+')
                  ? country.phoneCode
                  : '+${country.phoneCode}';
              if (cleaned.startsWith(code)) {
                final digits = cleaned
                    .substring(code.length)
                    .replaceAll(RegExp(r'[^0-9]'), '');
                final flag = _countryCodeToEmoji(country.isoCode);
                setState(() {
                  selectedCountryCode = code;
                  selectedCountryFlag = flag.isNotEmpty ? flag : _getFallbackFlag(code);
                  widget.controller.text = digits;
                });
                widget.onCountryCodeChanged?.call(code);
                widget.onChanged?.call(fullPhoneNumber);
                return;
              }
            }
          }
          final digits = cleaned.replaceAll(RegExp(r'[^0-9]'), '');
          final limitedDigits = digits.length > effectiveMaxLength
              ? digits.substring(digits.length - effectiveMaxLength)
              : digits;
          setState(() {
            widget.controller.text = limitedDigits;
          });
          widget.onChanged?.call(fullPhoneNumber);
        }
      } catch (e) {
        debugPrint('[PhoneInputTextField] Error requesting phone number hint: $e');
      }
      return;
    }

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
    if (Platform.isAndroid) return;
    try {
      final profile = await fc.FlutterContacts.profile.get();
      if (profile != null && profile.phones.isNotEmpty) {
        final rawPhone = profile.phones.first.number;
        final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
        final cleanDigits = digits.length >= 10
            ? digits.substring(digits.length - 10)
            : digits;
        if (cleanDigits.isNotEmpty && mounted) {
          setState(() {
            widget.controller.text = cleanDigits;
          });
          widget.onChanged?.call(fullPhoneNumber);
        }
      }
    } catch (e) {
      debugPrint('[PhoneInputTextField] Error fetching profile phone: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxLen = effectiveMaxLength;
    return CustomTextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      label: widget.label,
      hint: widget.hint,
      keyboardType: TextInputType.phone,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      maxLength: maxLen,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxLen),
      ],
      autofillHints: const [AutofillHints.telephoneNumber],
      onTap: _handlePhoneTap,
      onChanged: (val) => widget.onChanged?.call(fullPhoneNumber),
      prefixIcon: GestureDetector(
        onTap: _showCountryCodePicker,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$selectedCountryFlag $selectedCountryCode',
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
      validator: widget.validator ??
          (value) {
            if (value?.isEmpty ?? true) return 'Phone number is required';
            final digits = value!.replaceAll(RegExp(r'\D'), '');
            if (selectedCountryCode == '+91' && digits.length != 10) {
              return 'Phone number must be 10 digits';
            }
            if (digits.length < 8 || digits.length > maxLen) {
              return 'Enter a valid phone number';
            }
            return null;
          },
    );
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
          Text(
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
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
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
                    style: TextStyle(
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
