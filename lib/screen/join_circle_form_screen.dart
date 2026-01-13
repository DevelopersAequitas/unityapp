import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/models/circle_model.dart';

class JoinCircleFormScreen extends StatefulWidget {
  final CircleModel circle;

  const JoinCircleFormScreen({super.key, required this.circle});

  @override
  State<JoinCircleFormScreen> createState() => _JoinCircleFormScreenState();
}

class _JoinCircleFormScreenState extends State<JoinCircleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Text Controllers
  final _fullNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _businessCategoryController = TextEditingController();
  final _bigDreamsController = TextEditingController();
  final _helpMembersController = TextEditingController();
  final _circleNameController = TextEditingController();
  final _whyJoinController = TextEditingController();
  final _addValueController = TextEditingController();
  final _referrerNameController = TextEditingController();
  final _linkedInController = TextEditingController();
  final _messageController = TextEditingController();

  // Dropdown Values
  String? _howYouLearn;
  String? _enjoyMeetingPeople;
  String? _canCommitTime;
  String? _whichCircle;
  String? _preferredTime;
  String? _membersToEngage;
  String? _meetingType;
  String? _interestedInWorkshops;
  String? _beenPartOfCommunity;
  String? _howDidYouHear;

  // Color constants - using centralized AppColor
  static const primaryColor = AppColor.buttonbackgroundcolor;
  static const secondaryColor = AppColor.headingtext;
  static const textColor = Color(0xFF888888);

  @override
  void dispose() {
    _fullNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _businessNameController.dispose();
    _cityController.dispose();
    _businessCategoryController.dispose();
    _bigDreamsController.dispose();
    _helpMembersController.dispose();
    _circleNameController.dispose();
    _whyJoinController.dispose();
    _addValueController.dispose();
    _referrerNameController.dispose();
    _linkedInController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    double scaleFor(double base) => base * (width / 375).clamp(0.85, 1.3);
    final double padding = scaleFor(16);
    final double titleFontSize = scaleFor(22);
    final double inputFontSize = scaleFor(16);
    final double labelFontSize = scaleFor(14);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Join ${widget.circle.name}',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: titleFontSize,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Full Name
              _buildTextField(
                controller: _fullNameController,
                label: 'Full Name *',
                isRequired: true,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Mobile Number
              _buildTextField(
                controller: _mobileController,
                label: 'Mobile Number *',
                isRequired: true,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Mobile number is required';
                  }
                  final trimmedValue = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
                  if (trimmedValue.length != 10) {
                    return 'Mobile number must be exactly 10 digits';
                  }
                  if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmedValue)) {
                    return 'Please enter a valid 10-digit mobile number';
                  }
                  return null;
                },
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Email
              _buildTextField(
                controller: _emailController,
                label: 'Email *',
                isRequired: true,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Email is required';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Business Name
              _buildTextField(
                controller: _businessNameController,
                label: 'Business Name *',
                isRequired: true,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // City
              _buildTextField(
                controller: _cityController,
                label: 'City *',
                isRequired: true,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Business Category
              _buildTextField(
                controller: _businessCategoryController,
                label: 'Business Category',
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // How do you learn dropdown
              _buildDropdown(
                label: 'How do you learn and improve your skills?',
                value: _howYouLearn,
                items: const [
                  'Self-learning',
                  'Courses & Workshops',
                  'Mentorship',
                  'Online Content',
                  'Other',
                ],
                onChanged: (value) => setState(() => _howYouLearn = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Big Dreams
              _buildTextField(
                controller: _bigDreamsController,
                label: 'What are your big dreams for your life and business?',
                maxLines: 5,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // How to help members
              _buildTextField(
                controller: _helpMembersController,
                label: 'How do you think to be involved and help other members in our business circle?',
                maxLines: 5,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Circle name if aware
              _buildTextField(
                controller: _circleNameController,
                label: 'Specify the circle name if you are aware',
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Why join circle
              _buildTextField(
                controller: _whyJoinController,
                label: 'Why do you want to join circle?',
                maxLines: 5,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // How you add value
              _buildTextField(
                controller: _addValueController,
                label: 'Mention how you add value to Circle.',
                maxLines: 5,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Referrer name
              _buildTextField(
                controller: _referrerNameController,
                label: 'Please specify the name of the person if referred',
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // LinkedIn profile
              _buildTextField(
                controller: _linkedInController,
                label: 'LinkedIn profile link',
                keyboardType: TextInputType.url,
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    final uri = Uri.tryParse(value);
                    if (uri == null || !uri.hasScheme) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Enjoy meeting people dropdown
              _buildDropdown(
                label: 'Do you enjoy meeting new people?',
                value: _enjoyMeetingPeople,
                items: const ['Yes', 'No', 'Sometimes'],
                onChanged: (value) => setState(() => _enjoyMeetingPeople = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Can commit time dropdown
              _buildDropdown(
                label: 'Can you commit to managing time?',
                value: _canCommitTime,
                items: const ['Yes', 'No', 'Maybe'],
                onChanged: (value) => setState(() => _canCommitTime = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Which Circle dropdown
              _buildDropdown(
                label: 'Which Circle would you like to join?',
                value: _whichCircle,
                items: const [
                  'Business Circle',
                  'Entrepreneurs Circle',
                  'Leaders Circle',
                  'Other',
                ],
                onChanged: (value) => setState(() => _whichCircle = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Preferred time dropdown
              _buildDropdown(
                label: 'Preferred time for community meeting:',
                value: _preferredTime,
                items: const [
                  'Morning (8:00 AM – 10:00 AM)',
                  'Noon (11:30 AM – 01:00 PM)',
                  'Evening (7:00 PM – 08:30 PM)',
                ],
                onChanged: (value) => setState(() => _preferredTime = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Members to engage dropdown
              _buildDropdown(
                label: 'Circle members you want to engage with:',
                value: _membersToEngage,
                items: const ['Local', 'National', 'International'],
                onChanged: (value) => setState(() => _membersToEngage = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Meeting type dropdown
              _buildDropdown(
                label: 'Which type of meeting you love:',
                value: _meetingType,
                items: const ['Offline', 'Online', 'Hybrid'],
                onChanged: (value) => setState(() => _meetingType = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Interested in workshops dropdown
              _buildDropdown(
                label: 'Interested in workshops/sessions?',
                value: _interestedInWorkshops,
                items: const ['Yes', 'No', 'Maybe'],
                onChanged: (value) => setState(() => _interestedInWorkshops = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Been part of community dropdown
              _buildDropdown(
                label: 'Have you ever been part of a business community?',
                value: _beenPartOfCommunity,
                items: const ['Yes', 'No', 'Maybe'],
                onChanged: (value) => setState(() => _beenPartOfCommunity = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // How did you hear dropdown
              _buildDropdown(
                label: 'How did you hear about Peers Global?',
                value: _howDidYouHear,
                items: const [
                  'Friend or Family Member',
                  'Business Associate',
                  'Social Media',
                  'Newspaper',
                  'Online Search',
                  'Email or WhatsApp',
                  'Survey Request',
                  'Peers Global Member',
                  'Other',
                ],
                onChanged: (value) => setState(() => _howDidYouHear = value),
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(16)),

              // Message/Comment (optional)
              _buildTextField(
                controller: _messageController,
                label: 'Message or comment (optional)',
                maxLines: 5,
                scaleFor: scaleFor,
                inputFontSize: inputFontSize,
                labelFontSize: labelFontSize,
              ),
              SizedBox(height: scaleFor(24)),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: EdgeInsets.symmetric(vertical: scaleFor(16)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _submitForm,
                  child: Text(
                    'Submit',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: inputFontSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool isRequired = false,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
    required double Function(double) scaleFor,
    required double inputFontSize,
    required double labelFontSize,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(fontSize: inputFontSize, color: Colors.black),
      validator: validator ??
          (isRequired
              ? (value) {
                  if (value == null || value.isEmpty) {
                    return 'This field is required';
                  }
                  return null;
                }
              : null),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: labelFontSize, color: textColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: scaleFor(16),
          vertical: scaleFor(12),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    required double Function(double) scaleFor,
    required double inputFontSize,
    required double labelFontSize,
  }) {
    return DropdownButtonFormField<String>(
      value: value,
      style: TextStyle(fontSize: inputFontSize, color: Colors.black),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: labelFontSize, color: textColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: scaleFor(16),
          vertical: scaleFor(12),
        ),
      ),
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      // Print form data (dummy implementation)
      print('=== Join Circle Form Data ===');
      print('Full Name: ${_fullNameController.text}');
      print('Mobile: ${_mobileController.text}');
      print('Email: ${_emailController.text}');
      print('Business Name: ${_businessNameController.text}');
      print('City: ${_cityController.text}');
      print('Business Category: ${_businessCategoryController.text}');
      print('How You Learn: $_howYouLearn');
      print('Big Dreams: ${_bigDreamsController.text}');
      print('Help Members: ${_helpMembersController.text}');
      print('Circle Name: ${_circleNameController.text}');
      print('Why Join: ${_whyJoinController.text}');
      print('Add Value: ${_addValueController.text}');
      print('Referrer: ${_referrerNameController.text}');
      print('LinkedIn: ${_linkedInController.text}');
      print('Enjoy Meeting People: $_enjoyMeetingPeople');
      print('Can Commit Time: $_canCommitTime');
      print('Which Circle: $_whichCircle');
      print('Preferred Time: $_preferredTime');
      print('Members to Engage: $_membersToEngage');
      print('Meeting Type: $_meetingType');
      print('Interested in Workshops: $_interestedInWorkshops');
      print('Been Part of Community: $_beenPartOfCommunity');
      print('How Did You Hear: $_howDidYouHear');
      print('Message: ${_messageController.text}');
      print('===========================');

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Form submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate back
      Navigator.pop(context);
    }
  }
}

