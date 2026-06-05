import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Dedicated Report Post Dialog Widget for TimelineScreen
/// This is a separate StatefulWidget to prevent rebuilds when keyboard appears
class ReportPostDialogTimeline extends StatefulWidget {
  final PostModel post;
  final ApiService apiService;

  const ReportPostDialogTimeline({
    super.key,
    required this.post,
    required this.apiService,
  });

  @override
  State<ReportPostDialogTimeline> createState() =>
      _ReportPostDialogTimelineState();
}

class _ReportPostDialogTimelineState extends State<ReportPostDialogTimeline> {
  late TextEditingController _detailsController;
  late FocusNode _focusNode;
  late ScrollController _scrollController;
  int? _selectedReasonId;
  List<Map<String, dynamic>> _reportReasons = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _detailsController = TextEditingController();
    _focusNode = FocusNode();
    _scrollController = ScrollController();

    // Listen for focus changes to scroll TextField into view
    _focusNode.addListener(_handleFocusChange);

    _loadReportReasons();
  }

  Future<void> _loadReportReasons() async {
    try {
      final response = await widget.apiService.get(
        '/posts/report-reasons',
        requiresAuth: true,
      );

      debugPrint('Report reasons response status: ${response.statusCode}');
      debugPrint('Report reasons response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Decoded data: $data');
        debugPrint('Data type: ${data.runtimeType}');

        // Handle different API response structures
        List<dynamic> reasonsList = [];

        if (data is Map) {
          debugPrint('Data is a Map');
          // Try to get items from data['data']['items']
          if (data['data'] is Map && data['data']['items'] is List) {
            reasonsList = data['data']['items'];
            debugPrint('Found data[data][items] as List: $reasonsList');
          } else if (data['data'] is List) {
            reasonsList = data['data'];
            debugPrint('Found data[data] as List: $reasonsList');
          } else if (data['reasons'] is List) {
            reasonsList = data['reasons'];
            debugPrint('Found data[reasons] as List: $reasonsList');
          }
        } else if (data is List) {
          reasonsList = data;
          debugPrint('Data is already a List: $reasonsList');
        }

        debugPrint('Final reasonsList: $reasonsList');

        final reasons = reasonsList
            .map((item) {
              if (item is Map) {
                return Map<String, dynamic>.from(item);
              }
              return <String, dynamic>{};
            })
            .where((item) => item.isNotEmpty)
            .toList();

        debugPrint('Processed reasons: $reasons');

        setState(() {
          _reportReasons = reasons;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage =
              'Unable to load report reasons. Status: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading report reasons: $e');
      setState(() {
        _errorMessage = 'Error loading report reasons: $e';
        _isLoading = false;
      });
    }
  }

  void _handleFocusChange() {
    // Rely on native Flutter scroll, as Padding will handle keyboard height
  }

  @override
  void dispose() {
    _detailsController.dispose();
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _errorMessage!,
              style: AppTypography.body.withColor(AppColor.headingtext),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ListView(
          controller: _scrollController,
          shrinkWrap: true,
          padding: const EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 24,
          ),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Report Post',
                  style: AppTypography.headingMedium.withColor(
                    AppColor.headingtext,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Why are you reporting this? Your feedback is important to us.',
              style: AppTypography.caption.withColor(Colors.grey),
            ),
            const SizedBox(height: 20),
            // Dynamic radio buttons from API
            RadioGroup<int>(
              groupValue: _selectedReasonId,
              onChanged: (value) {
                setState(() {
                  _selectedReasonId = value;
                });
              },
              child: Column(
                children: _reportReasons.map((reason) {
                  final id = reason['id'];
                  final title = (reason['title'] ?? '').toString().trim();
                  if (id == null || title.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return RadioListTile<int>(
                    title: Text(title),
                    value: id as int,
                    activeColor: AppColor.buttonbackgroundcolor,
                    contentPadding: EdgeInsets.zero,
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            // Details input
            TextField(
              controller: _detailsController,
              focusNode: _focusNode,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Please Provide More Details...',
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
                  borderSide: BorderSide(color: AppColor.buttonbackgroundcolor),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  if (_selectedReasonId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please select a reason to continue.'),
                      ),
                    );
                    return;
                  }

                  try {
                    final response = await widget.apiService.post(
                      '/posts/${widget.post.id}/report',
                      body: {'reason_id': _selectedReasonId},
                      requiresAuth: true,
                    );

                    if (!context.mounted) return;

                    if (response.statusCode == 200 ||
                        response.statusCode == 201) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Report submitted. Thank you!'),
                        ),
                      );
                    } else {
                      final message = widget.apiService.extractErrorMessage(
                        response,
                      );
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(message)));
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Failed to submit report. Please try again.',
                        ),
                      ),
                    );
                  }
                },
                child: Text(
                  'Submit Report',
                  style: AppTypography.button.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
