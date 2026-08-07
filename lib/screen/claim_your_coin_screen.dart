import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

enum QuestStatus { notStarted, inProgress, completed }

class ClaimYourCoinScreen extends StatefulWidget {
  const ClaimYourCoinScreen({super.key});

  @override
  State<ClaimYourCoinScreen> createState() => _ClaimYourCoinScreenState();
}

class _ClaimYourCoinScreenState extends State<ClaimYourCoinScreen>
    with SingleTickerProviderStateMixin {
  final CoinService _coinService = CoinService();

  bool _isLoading = false;
  String? _error;
  List<dynamic> _activities = [];
  List<dynamic> _pendingClaims = [];
  List<dynamic> _approvedClaims = [];
  List<dynamic> _rejectedClaims = [];
  bool _isLoadingPending = false;
  bool _isLoadingApproved = false;
  bool _isLoadingRejected = false;
  String? _pendingError;
  String? _approvedError;
  String? _rejectedError;
  final Map<String, QuestStatus> _questStatuses = {};
  int? _pressedIndex;
  String? _submittingCode;

  @override
  void initState() {
    super.initState();
    // Fetch current coin balance for hero section
    try {
      context.read<CoinBloc>().add(const FetchCoinsEvent());
    } catch (_) {
      // If CoinBloc is not available, safely ignore.
    }

    _loadActivities();
    _loadAllRequests();
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _coinService.fetchCoinClaimActivities();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        setState(() {
          _activities = items;
          for (final raw in items) {
            final map = raw as Map<String, dynamic>;
            final code = map['code']?.toString() ?? '';
            if (code.isNotEmpty && !_questStatuses.containsKey(code)) {
              _questStatuses[code] = QuestStatus.notStarted;
            }
          }
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _error =
              result['message']?.toString() ??
              'Failed to load coin claim activities';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Error loading coin claim activities: ${e.toString()}';
      });
    }
  }

  Future<void> _loadPendingClaims() async {
    setState(() {
      _isLoadingPending = true;
      _pendingError = null;
    });

    try {
      final result = await _coinService.fetchPendingCoinClaims();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        setState(() {
          _pendingClaims = items;
          _isLoadingPending = false;
        });
      } else {
        setState(() {
          _isLoadingPending = false;
          _pendingError =
              result['message']?.toString() ??
              'Failed to load pending coin claims';
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingPending = false;
        _pendingError = 'Error loading pending coin claims: ${e.toString()}';
      });
    }
  }

  Future<void> _loadApprovedClaims() async {
    setState(() {
      _isLoadingApproved = true;
      _approvedError = null;
    });

    try {
      final result = await _coinService.fetchApprovedCoinClaims();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        setState(() {
          _approvedClaims = items;
          _isLoadingApproved = false;
        });
      } else {
        setState(() {
          _isLoadingApproved = false;
          _approvedError =
              result['message']?.toString() ??
              'Failed to load approved coin claims';
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingApproved = false;
        _approvedError = 'Error loading approved coin claims: ${e.toString()}';
      });
    }
  }

  Future<void> _loadRejectedClaims() async {
    setState(() {
      _isLoadingRejected = true;
      _rejectedError = null;
    });

    try {
      final result = await _coinService.fetchRejectedCoinClaims();
      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        setState(() {
          _rejectedClaims = items;
          _isLoadingRejected = false;
        });
      } else {
        setState(() {
          _isLoadingRejected = false;
          _rejectedError =
              result['message']?.toString() ??
              'Failed to load rejected coin claims';
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingRejected = false;
        _rejectedError = 'Error loading rejected coin claims: ${e.toString()}';
      });
    }
  }

  Future<void> _loadAllRequests() async {
    await Future.wait([
      _loadPendingClaims(),
      _loadApprovedClaims(),
      _loadRejectedClaims(),
    ]);
  }

  String _formatDateTime(String raw) {
    if (raw.isEmpty) return '';
    try {
      DateTime dt = DateTime.parse(raw);
      // Convert to local for friendlier display
      dt = dt.toLocal();
      final formatter = DateFormat('dd/MM/yyyy');
      return formatter.format(dt);
    } catch (_) {
      return raw;
    }
  }

  String _formatDateOnly(String raw) {
    if (raw.isEmpty) return '';
    try {
      // Try parsing as full ISO first, then as simple date.
      DateTime dt;
      if (raw.contains('T')) {
        dt = DateTime.parse(raw);
      } else {
        dt = DateFormat('yyyy-MM-dd').parse(raw);
      }
      dt = dt.toLocal();
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return raw;
    }
  }

  String _replaceMemberToPeer(String text) {
    if (text.isEmpty) return text;
    return text
        .replaceAll('members', 'peers')
        .replaceAll('Members', 'Peers')
        .replaceAll('member', 'peer')
        .replaceAll('Member', 'Peer');
  }

  void _onStartQuest(String code) {
    if (code.isEmpty) return;
    setState(() {
      final current = _questStatuses[code] ?? QuestStatus.notStarted;
      if (current == QuestStatus.notStarted) {
        _questStatuses[code] = QuestStatus.inProgress;
      } else if (current == QuestStatus.inProgress) {
        _questStatuses[code] = QuestStatus.completed;
      }
    });
  }

  Future<void> _onClaimPressed(
    BuildContext context, {
    required Map<String, dynamic> activity,
  }) async {
    final code = activity['code']?.toString() ?? '';
    if (code.isEmpty) return;

    if (code == 'attend_circle_meeting') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? meetingField;
      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        if (map['key'] == 'meeting_date' || map['type'] == 'date') {
          meetingField = map;
          break;
        }
      }

      final fieldLabel = meetingField != null
          ? (meetingField['label']?.toString() ?? 'Meeting Date')
          : 'Meeting Date';

      DateTime selectedDate = DateTime.now();
      String meetingApiDate = DateFormat('yyyy-MM-dd').format(selectedDate);
      String meetingDisplayDate = DateFormat('dd/MM/yyyy').format(selectedDate);

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Attend Circle Meeting',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please provide the meeting date to claim coins for this activity.',
                      style: AppTypography.bodySmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      fieldLabel,
                      style: AppTypography.captionSmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (picked != null) {
                          setStateDialog(() {
                            selectedDate = picked;
                            meetingApiDate = DateFormat(
                              'yyyy-MM-dd',
                            ).format(picked);
                            meetingDisplayDate = DateFormat(
                              'dd/MM/yyyy',
                            ).format(picked);
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              meetingDisplayDate,
                              style: AppTypography.bodySmall.withColor(
                                AppColor.textPrimary,
                              ),
                            ),
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: AppColor.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {'meeting_date': meetingApiDate},
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'vyapaarjagat_story') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? urlField;
      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        if (map['key'] == 'story_url' || map['type'] == 'url') {
          urlField = map;
          break;
        }
      }

      final fieldLabel = urlField != null
          ? (urlField['label']?.toString() ?? 'Story URL')
          : 'Story URL';

      String storyUrl = '';
      String? errorText;
      final controller = TextEditingController();

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'VyapaarJagat Story',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paste the published VyapaarJagat story URL to claim coins.',
                      style: AppTypography.bodySmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: fieldLabel,
                        hintText: 'https://vyapaarjagat.com/your-story',
                        errorText: errorText,
                      ),
                      onChanged: (value) {
                        setStateDialog(() {
                          storyUrl = value;
                          if (errorText != null && storyUrl.trim().isNotEmpty) {
                            errorText = null;
                          }
                        });
                      },
                    ),
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmed = controller.text.trim();
                  if (trimmed.isEmpty) {
                    // Show inline validation error.
                    (dialogContext as Element).markNeedsBuild();
                  }
                  if (trimmed.isEmpty) {
                    // Use Navigator to get back into StatefulBuilder to set error.
                    // Instead, rely on setState inside builder via controller listener above.
                    return;
                  }
                  storyUrl = trimmed;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {'story_url': storyUrl},
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'host_member_spotlight') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? nameField;
      Map<String, dynamic>? dateField;
      Map<String, dynamic>? linkField;

      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString();
        if (key == 'member_name') {
          nameField = map;
        } else if (key == 'spotlight_date') {
          dateField = map;
        } else if (key == 'spotlight_link') {
          linkField = map;
        }
      }

      final memberNameLabel = _replaceMemberToPeer(nameField != null
          ? (nameField['label']?.toString() ?? 'Peer Name')
          : 'Peer Name');
      final spotlightDateLabel = dateField != null
          ? (dateField['label']?.toString() ?? 'Spotlight Date')
          : 'Spotlight Date';
      final spotlightLinkLabel = linkField != null
          ? (linkField['label']?.toString() ?? 'Spotlight Link')
          : 'Spotlight Link';

      String memberName = '';
      String spotlightLink = '';
      DateTime selectedDate = DateTime.now();
      String formattedDate = selectedDate.toIso8601String().split('T').first;

      final nameController = TextEditingController();
      final linkController = TextEditingController();

      String? nameError;
      String? dateError;
      String? linkError;

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Host Peer Spotlight',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Provide the details of the peer spotlight session to claim coins.',
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: memberNameLabel,
                          hintText: 'Enter peer name',
                          errorText: nameError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            memberName = value;
                            if (nameError != null &&
                                memberName.trim().isNotEmpty) {
                              nameError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        spotlightDateLabel,
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setStateDialog(() {
                              selectedDate = picked;
                              formattedDate = picked
                                  .toIso8601String()
                                  .split('T')
                                  .first;
                              dateError = null;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: dateError == null
                                  ? Colors.grey.shade300
                                  : AppColor.error,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textPrimary,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColor.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (dateError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          dateError!,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: linkController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: spotlightLinkLabel,
                          hintText: 'https://zoom.us/rec/share/...',
                          errorText: linkError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            spotlightLink = value;
                            if (linkError != null &&
                                spotlightLink.trim().isNotEmpty) {
                              linkError = null;
                            }
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmedName = nameController.text.trim();
                  final trimmedLink = linkController.text.trim();

                  bool hasError = false;

                  (dialogContext as Element).markNeedsBuild();

                  if (trimmedName.isEmpty) {
                    hasError = true;
                    nameError = 'Peer name is required';
                  }
                  if (trimmedLink.isEmpty) {
                    hasError = true;
                    linkError = 'Spotlight link is required';
                  }
                  if (formattedDate.isEmpty) {
                    hasError = true;
                    dateError = 'Spotlight date is required';
                  }

                  if (hasError) {
                    return;
                  }

                  memberName = trimmedName;
                  spotlightLink = trimmedLink;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {
          'member_name': memberName,
          'spotlight_date': formattedDate,
          'spotlight_link': spotlightLink,
        },
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'bring_speaker') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? speakerField;
      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString();
        if (key == 'speaker_name') {
          speakerField = map;
          break;
        }
      }

      final speakerNameLabel = speakerField != null
          ? (speakerField['label']?.toString() ?? 'Speaker Name')
          : 'Speaker Name';

      String speakerName = '';
      String? nameError;
      final nameController = TextEditingController();

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Bring Speaker',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter the name of the speaker you brought to the circle meeting.',
                      style: AppTypography.bodySmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: speakerNameLabel,
                        hintText: 'e.g. Mr. Rahul Shah',
                        errorText: nameError,
                      ),
                      onChanged: (value) {
                        setStateDialog(() {
                          speakerName = value;
                          if (nameError != null &&
                              speakerName.trim().isNotEmpty) {
                            nameError = null;
                          }
                        });
                      },
                    ),
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmedName = nameController.text.trim();
                  if (trimmedName.isEmpty) {
                    nameError = 'Speaker name is required';
                    (dialogContext as Element).markNeedsBuild();
                    return;
                  }
                  speakerName = trimmedName;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {'speaker_name': speakerName},
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'renew_membership') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? dateField;
      Map<String, dynamic>? fileField;
      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString() ?? '';
        final type = map['type']?.toString() ?? '';
        if (key == 'renewal_date' || type == 'date') {
          dateField = map;
        } else if (type == 'file' ||
            key.contains('proof') ||
            key.contains('file') ||
            key.contains('payment')) {
          fileField = map;
        }
      }

      final renewalDateLabel = dateField != null
          ? (dateField['label']?.toString() ?? 'Renewal Date')
          : 'Renewal Date';

      DateTime selectedDate = DateTime.now();
      String formattedDate = selectedDate.toIso8601String().split('T').first;
      String? dateError;

      XFile? pickedProofFile;
      bool isUploadingProof = false;
      String? uploadedProofFileId;
      String? proofFileError;

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Renew Membership',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select renewal date and attach payment proof screenshot/receipt.',
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        renewalDateLabel,
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setStateDialog(() {
                              selectedDate = picked;
                              formattedDate = picked
                                  .toIso8601String()
                                  .split('T')
                                  .first;
                              dateError = null;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: dateError == null
                                  ? Colors.grey.shade300
                                  : AppColor.error,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textPrimary,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColor.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (dateError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          dateError!,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        'Payment Proof File *',
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: isUploadingProof
                            ? null
                            : () async {
                                final picker = ImagePicker();
                                final XFile? image = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 85,
                                );
                                if (image != null) {
                                  setStateDialog(() {
                                    pickedProofFile = image;
                                    isUploadingProof = true;
                                    proofFileError = null;
                                  });
                                  try {
                                    final uploadResult = await ProfileService()
                                        .uploadFile(File(image.path));
                                    if (uploadResult['success'] == true) {
                                      setStateDialog(() {
                                        uploadedProofFileId =
                                            uploadResult['file_id']
                                                ?.toString() ??
                                            uploadResult['file_url']
                                                ?.toString();
                                        isUploadingProof = false;
                                      });
                                    } else {
                                      setStateDialog(() {
                                        isUploadingProof = false;
                                        proofFileError =
                                            uploadResult['message']
                                                ?.toString() ??
                                            'Failed to upload proof file';
                                      });
                                    }
                                  } catch (e) {
                                    setStateDialog(() {
                                      isUploadingProof = false;
                                      proofFileError =
                                          'Error uploading file: $e';
                                    });
                                  }
                                }
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: proofFileError == null
                                  ? Colors.grey.shade300
                                  : AppColor.error,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  pickedProofFile != null
                                      ? (isUploadingProof
                                            ? 'Uploading ${pickedProofFile!.name}...'
                                            : (uploadedProofFileId != null
                                                  ? 'Attached: ${pickedProofFile!.name}'
                                                  : pickedProofFile!.name))
                                      : 'Tap to attach receipt / screenshot',
                                  style: AppTypography.bodySmall.withColor(
                                    pickedProofFile != null
                                        ? AppColor.primary
                                        : AppColor.textTertiary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isUploadingProof)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              else
                                Icon(
                                  uploadedProofFileId != null
                                      ? Icons.check_circle
                                      : Icons.upload_file,
                                  size: 18,
                                  color: uploadedProofFileId != null
                                      ? AppColor.success
                                      : AppColor.textSecondary,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (proofFileError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          proofFileError!,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isUploadingProof
                    ? null
                    : () {
                        bool hasError = false;
                        if (formattedDate.isEmpty) {
                          dateError = 'Renewal date is required';
                          hasError = true;
                        }
                        if (uploadedProofFileId == null ||
                            uploadedProofFileId!.isEmpty) {
                          proofFileError =
                              'Payment proof file is required. Please attach your receipt.';
                          hasError = true;
                        }
                        if (hasError) {
                          (dialogContext as Element).markNeedsBuild();
                          return;
                        }
                        Navigator.of(dialogContext).pop(true);
                      },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final String fileFieldKey =
          fileField?['key']?.toString() ?? 'payment_proof_file';

      final Map<String, dynamic> claimFields = {
        'renewal_date': formattedDate,
        fileFieldKey: uploadedProofFileId ?? '',
      };

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: claimFields,
        proofFile: pickedProofFile != null ? File(pickedProofFile!.path) : null,
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'join_circle') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? circleField;
      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString();
        if (key == 'circle_name') {
          circleField = map;
          break;
        }
      }

      final circleNameLabel = circleField != null
          ? (circleField['label']?.toString() ?? 'Circle Name')
          : 'Circle Name';

      String circleName = '';
      String? nameError;
      final nameController = TextEditingController();

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Join Circle',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter the name of the circle you joined to claim coins.',
                      style: AppTypography.bodySmall.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: circleNameLabel,
                        hintText: 'e.g. Winners Circle',
                        errorText: nameError,
                      ),
                      onChanged: (value) {
                        setStateDialog(() {
                          circleName = value;
                          if (nameError != null &&
                              circleName.trim().isNotEmpty) {
                            nameError = null;
                          }
                        });
                      },
                    ),
                  ],
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmedName = nameController.text.trim();
                  if (trimmedName.isEmpty) {
                    nameError = 'Circle name is required';
                    (dialogContext as Element).markNeedsBuild();
                    return;
                  }
                  circleName = trimmedName;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {'circle_name': circleName},
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'invite_visitor') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? nameField;
      Map<String, dynamic>? mobileField;
      Map<String, dynamic>? emailField;
      Map<String, dynamic>? dateField;

      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString();
        if (key == 'visitor_name') {
          nameField = map;
        } else if (key == 'visitor_mobile') {
          mobileField = map;
        } else if (key == 'visitor_email') {
          emailField = map;
        } else if (key == 'visit_date') {
          dateField = map;
        }
      }

      final visitorNameLabel = nameField != null
          ? (nameField['label']?.toString() ?? 'Visitor Name')
          : 'Visitor Name';
      final visitorMobileLabel = mobileField != null
          ? (mobileField['label']?.toString() ?? 'Visitor Mobile')
          : 'Visitor Mobile';
      final visitorEmailLabel = emailField != null
          ? (emailField['label']?.toString() ?? 'Visitor Email')
          : 'Visitor Email';
      final visitDateLabel = dateField != null
          ? (dateField['label']?.toString() ?? 'Visit Date')
          : 'Visit Date';

      String visitorName = '';
      String visitorMobile = '';
      String visitorEmail = '';
      DateTime selectedDate = DateTime.now();
      String formattedDate = selectedDate.toIso8601String().split('T').first;

      final nameController = TextEditingController();
      final mobileController = TextEditingController();
      final emailController = TextEditingController();

      String? nameError;
      String? mobileError;
      String? emailError;
      String? dateError;

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'Invite Visitor',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enter the visitor details and visit date to claim coins.',
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: visitorNameLabel,
                          hintText: 'e.g. Visitor Test',
                          errorText: nameError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            visitorName = value;
                            if (nameError != null &&
                                visitorName.trim().isNotEmpty) {
                              nameError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: mobileController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: visitorMobileLabel,
                          hintText: 'e.g. 9999999999',
                          errorText: mobileError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            visitorMobile = value;
                            if (mobileError != null &&
                                visitorMobile.trim().isNotEmpty) {
                              mobileError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: visitorEmailLabel,
                          hintText: 'e.g. visitor@test.com',
                          errorText: emailError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            visitorEmail = value;
                            if (emailError != null &&
                                visitorEmail.trim().isNotEmpty) {
                              emailError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        visitDateLabel,
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setStateDialog(() {
                              selectedDate = picked;
                              formattedDate = picked
                                  .toIso8601String()
                                  .split('T')
                                  .first;
                              dateError = null;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: dateError == null
                                  ? Colors.grey.shade300
                                  : AppColor.error,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textPrimary,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColor.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (dateError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          dateError!,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmedName = nameController.text.trim();
                  final trimmedMobile = mobileController.text.trim();
                  final trimmedEmail = emailController.text.trim();

                  bool hasError = false;

                  if (trimmedName.isEmpty) {
                    hasError = true;
                    nameError = 'Visitor name is required';
                  }
                  if (trimmedMobile.isEmpty) {
                    hasError = true;
                    mobileError = 'Visitor mobile is required';
                  }
                  if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
                    hasError = true;
                    emailError = 'Valid email is required';
                  }
                  if (formattedDate.isEmpty) {
                    hasError = true;
                    dateError = 'Visit date is required';
                  }

                  if (hasError) {
                    (dialogContext as Element).markNeedsBuild();
                    return;
                  }

                  visitorName = trimmedName;
                  visitorMobile = trimmedMobile;
                  visitorEmail = trimmedEmail;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {
          'visitor_name': visitorName,
          'visitor_mobile': visitorMobile,
          'visitor_email': visitorEmail,
          'visit_date': formattedDate,
        },
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else if (code == 'new_member_addition') {
      final fields = activity['fields'] as List<dynamic>? ?? [];
      Map<String, dynamic>? nameField;
      Map<String, dynamic>? mobileField;
      Map<String, dynamic>? emailField;
      Map<String, dynamic>? dateField;

      for (final f in fields) {
        final map = f as Map<String, dynamic>?;
        if (map == null) continue;
        final key = map['key']?.toString();
        if (key == 'new_member_name') {
          nameField = map;
        } else if (key == 'new_member_mobile') {
          mobileField = map;
        } else if (key == 'new_member_email') {
          emailField = map;
        } else if (key == 'joining_date') {
          dateField = map;
        }
      }

      final memberNameLabel = _replaceMemberToPeer(nameField != null
          ? (nameField['label']?.toString() ?? 'New Peer Name')
          : 'New Peer Name');
      final memberMobileLabel = _replaceMemberToPeer(mobileField != null
          ? (mobileField['label']?.toString() ?? 'New Peer Mobile')
          : 'New Peer Mobile');
      final memberEmailLabel = _replaceMemberToPeer(emailField != null
          ? (emailField['label']?.toString() ?? 'New Peer Email')
          : 'New Peer Email');
      final joiningDateLabel = dateField != null
          ? (dateField['label']?.toString() ?? 'Joining Date')
          : 'Joining Date';

      String memberName = '';
      String memberMobile = '';
      String memberEmail = '';
      DateTime selectedDate = DateTime.now();
      String formattedDate = selectedDate.toIso8601String().split('T').first;

      final nameController = TextEditingController();
      final mobileController = TextEditingController();
      final emailController = TextEditingController();

      String? nameError;
      String? mobileError;
      String? emailError;
      String? dateError;

      final shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              'New Peer Addition',
              style: AppTypography.title.withColor(AppColor.textHeading),
            ),
            content: StatefulBuilder(
              builder: (context, setStateDialog) {
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enter the details of the new peer you added to claim coins.',
                        style: AppTypography.bodySmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: memberNameLabel,
                          hintText: 'e.g. New Peer Test',
                          errorText: nameError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            memberName = value;
                            if (nameError != null &&
                                memberName.trim().isNotEmpty) {
                              nameError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: mobileController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: memberMobileLabel,
                          hintText: 'e.g. 8888888888',
                          errorText: mobileError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            memberMobile = value;
                            if (mobileError != null &&
                                memberMobile.trim().isNotEmpty) {
                              mobileError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: memberEmailLabel,
                          hintText: 'e.g. newmember@test.com',
                          errorText: emailError,
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            memberEmail = value;
                            if (emailError != null &&
                                memberEmail.trim().isNotEmpty) {
                              emailError = null;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        joiningDateLabel,
                        style: AppTypography.captionSmall.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setStateDialog(() {
                              selectedDate = picked;
                              formattedDate = picked
                                  .toIso8601String()
                                  .split('T')
                                  .first;
                              dateError = null;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: dateError == null
                                  ? Colors.grey.shade300
                                  : AppColor.error,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textPrimary,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                                color: AppColor.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (dateError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          dateError!,
                          style: AppTypography.captionSmall.withColor(
                            AppColor.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final trimmedName = nameController.text.trim();
                  final trimmedMobile = mobileController.text.trim();
                  final trimmedEmail = emailController.text.trim();

                  bool hasError = false;

                  if (trimmedName.isEmpty) {
                    hasError = true;
                    nameError = 'Peer name is required';
                  }
                  if (trimmedMobile.isEmpty) {
                    hasError = true;
                    mobileError = 'Peer mobile is required';
                  }
                  if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
                    hasError = true;
                    emailError = 'Valid email is required';
                  }
                  if (formattedDate.isEmpty) {
                    hasError = true;
                    dateError = 'Joining date is required';
                  }

                  if (hasError) {
                    (dialogContext as Element).markNeedsBuild();
                    return;
                  }

                  memberName = trimmedName;
                  memberMobile = trimmedMobile;
                  memberEmail = trimmedEmail;
                  Navigator.of(dialogContext).pop(true);
                },
                child: const Text('Submit'),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) return;

      setState(() {
        _submittingCode = code;
      });

      final result = await _coinService.submitCoinClaim(
        activityCode: code,
        fields: {
          'new_member_name': memberName,
          'new_member_mobile': memberMobile,
          'new_member_email': memberEmail,
          'joining_date': formattedDate,
        },
      );

      if (!context.mounted) return;

      setState(() {
        _submittingCode = null;
        if (result['success'] == true) {
          _questStatuses[code] = QuestStatus.completed;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ??
                (result['success'] == true
                    ? 'Coin claim submitted successfully.'
                    : 'Failed to submit coin claim.'),
          ),
        ),
      );
    } else {
      // Fallback: local status toggle for other activities.
      _onStartQuest(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final isTablet = width >= 600;

    double scale(double base) =>
        base * (width / 375).clamp(isTablet ? 1.0 : 0.9, isTablet ? 1.3 : 1.1);

    final bool isLoadingStatus =
        _isLoadingPending || _isLoadingApproved || _isLoadingRejected;
    final String? statusError =
        _pendingError ?? _approvedError ?? _rejectedError;
    final List<Map<String, dynamic>> statusItems = [
      ..._pendingClaims.map<Map<String, dynamic>>(
        (e) => {'data': e, 'status': 'pending'},
      ),
      ..._approvedClaims.map<Map<String, dynamic>>(
        (e) => {'data': e, 'status': 'approved'},
      ),
      ..._rejectedClaims.map<Map<String, dynamic>>(
        (e) => {'data': e, 'status': 'rejected'},
      ),
    ];

    statusItems.sort((a, b) {
      final ad = a['data'] as Map<String, dynamic>? ?? {};
      final bd = b['data'] as Map<String, dynamic>? ?? {};
      final aCreated =
          DateTime.tryParse(ad['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bCreated =
          DateTime.tryParse(bd['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return bCreated.compareTo(aCreated);
    });

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6F8),
        appBar: SharedAppBar(
          title: Text('Claim Coins'),
          actions: [
            IconButton(
              icon: Icon(Icons.info_outline, color: AppColor.textSecondary),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Claim coins for eligible activities here.'),
                  ),
                );
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(scale(52)),
            child: Padding(
              padding: EdgeInsets.fromLTRB(scale(16), 0, scale(16), scale(12)),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE3E6EF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: TabBar(
                  padding: const EdgeInsets.all(2),
                  labelStyle: AppTypography.labelMedium,
                  unselectedLabelStyle: AppTypography.labelMedium,
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColor.textSecondary,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  tabs: const [
                    Tab(text: 'Activities'),
                    Tab(text: 'Request Status'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            // Activities tab
            RefreshIndicator(
              onRefresh: _loadActivities,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        scale(20),
                        scale(16),
                        scale(20),
                        scale(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Available Activities',
                                style: AppTypography.title.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              Text(
                                '${_activities.length} items',
                                style: AppTypography.captionSmall.withColor(
                                  AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Select an activity to claim coins for your actions.',
                            style: AppTypography.bodySmall.withColor(
                              AppColor.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  if (_isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF22D3EE),
                          ),
                        ),
                      ),
                    )
                  else if (_error != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: scale(24)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: scale(48),
                                color: Colors.redAccent,
                              ),
                              SizedBox(height: scale(16)),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppTypography.body.withColor(
                                  AppColor.textSecondary,
                                ),
                              ),
                              SizedBox(height: scale(16)),
                              ElevatedButton(
                                onPressed: _loadActivities,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (_activities.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: scale(24)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.hourglass_empty_rounded,
                                size: scale(40),
                                color: AppColor.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No claim activities are available at the moment.',
                                textAlign: TextAlign.center,
                                style: AppTypography.body.withColor(
                                  AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: _activities.length,
                      itemBuilder: (context, index) {
                        final activity =
                            _activities[index] as Map<String, dynamic>;
                        final label = _replaceMemberToPeer(
                            activity['label']?.toString() ?? 'Activity');
                        final coins = activity['coins']?.toString() ?? '0';
                        final code = activity['code']?.toString() ?? '';
                        final status =
                            _questStatuses[code] ?? QuestStatus.notStarted;
                        final isCompleted = status == QuestStatus.completed;
                        final isInProgress = status == QuestStatus.inProgress;
                        final isSubmitting = _submittingCode == code;
                        final scaleFactor = _pressedIndex == index ? 0.96 : 1.0;

                        return Padding(
                          padding: EdgeInsets.fromLTRB(
                            scale(20),
                            index == 0 ? 0 : scale(8),
                            scale(20),
                            scale(8),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(scale(18)),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(scale(18)),
                              splashColor: AppColor.primary.withValues(
                                alpha: 0.06,
                              ),
                              highlightColor: AppColor.primary.withValues(
                                alpha: 0.03,
                              ),
                              onTapDown: (_) {
                                setState(() {
                                  _pressedIndex = index;
                                });
                              },
                              onTapCancel: () {
                                setState(() {
                                  _pressedIndex = null;
                                });
                              },
                              onTap: () {
                                setState(() {
                                  _pressedIndex = null;
                                });
                              },
                              child: AnimatedScale(
                                duration: const Duration(milliseconds: 120),
                                curve: Curves.easeOut,
                                scale: scaleFactor,
                                child: Container(
                                  padding: EdgeInsets.all(scale(16)),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      scale(18),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: scale(40),
                                            height: scale(40),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE8F0FF),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Icon(
                                              Icons.emoji_events_rounded,
                                              color: AppColor.primary,
                                              size: scale(22),
                                            ),
                                          ),
                                          SizedBox(width: scale(12)),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        label,
                                                        style: AppTypography
                                                            .cardTitle
                                                            .withColor(
                                                              AppColor
                                                                  .textHeading,
                                                            ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (isCompleted)
                                                      Padding(
                                                        padding:
                                                            EdgeInsets.only(
                                                              left: scale(8),
                                                            ),
                                                        child: Icon(
                                                          Icons
                                                              .check_circle_rounded,
                                                          color: Colors.green,
                                                          size: scale(20),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                SizedBox(height: scale(4)),
                                                Text(
                                                  'Earn up to $coins coins',
                                                  style: AppTypography.bodySmall
                                                      .withColor(
                                                        AppColor.textSecondary,
                                                      ),
                                                ),
                                                if (isInProgress) ...[
                                                  SizedBox(height: scale(6)),
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          scale(999),
                                                        ),
                                                    child: LinearProgressIndicator(
                                                      value: 0.5,
                                                      minHeight: scale(4),
                                                      backgroundColor: AppColor
                                                          .inputBackground,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(AppColor.primary),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: scale(12)),
                                      Row(
                                        children: [
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: scale(10),
                                              vertical: scale(4),
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFDDEBFF),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    scale(999),
                                                  ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons
                                                      .monetization_on_outlined,
                                                  size: scale(16),
                                                  color: AppColor.primary,
                                                ),
                                                SizedBox(width: scale(4)),
                                                Text(
                                                  '+$coins Coins',
                                                  style: AppTypography
                                                      .labelMedium
                                                      .withColor(
                                                        AppColor.primary,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          TextButton(
                                            onPressed:
                                                isCompleted || isSubmitting
                                                ? null
                                                : () => _onClaimPressed(
                                                    context,
                                                    activity: activity,
                                                  ),
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: scale(16),
                                                vertical: scale(8),
                                              ),
                                              backgroundColor: isCompleted
                                                  ? AppColor.backgroundSecondary
                                                  : AppColor.primary,
                                              foregroundColor: isCompleted
                                                  ? AppColor.textSecondary
                                                  : Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      scale(12),
                                                    ),
                                              ),
                                            ),
                                            child: Text(
                                              isCompleted
                                                  ? 'Completed'
                                                  : isSubmitting
                                                  ? 'Submitting...'
                                                  : 'Claim',
                                              style:
                                                  (isCompleted || isSubmitting
                                                  ? AppTypography.labelMedium
                                                        .withColor(
                                                          AppColor
                                                              .textSecondary,
                                                        )
                                                  : AppTypography.labelMedium
                                                        .withColor(
                                                          Colors.white,
                                                        )),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            // Request Status tab (Pending / Approved / Rejected)
            RefreshIndicator(
              onRefresh: _loadAllRequests,
              child: isLoadingStatus && statusItems.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF22D3EE),
                        ),
                      ),
                    )
                  : statusError != null && statusItems.isEmpty
                  ? ListView(
                      padding: EdgeInsets.all(scale(20)),
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: scale(48),
                                color: Colors.redAccent,
                              ),
                              SizedBox(height: scale(16)),
                              Text(
                                statusError,
                                textAlign: TextAlign.center,
                                style: AppTypography.body.withColor(
                                  AppColor.textSecondary,
                                ),
                              ),
                              SizedBox(height: scale(16)),
                              ElevatedButton(
                                onPressed: _loadAllRequests,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : statusItems.isEmpty
                  ? ListView(
                      padding: EdgeInsets.all(scale(20)),
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.inbox_outlined,
                                size: scale(48),
                                color: AppColor.textSecondary,
                              ),
                              SizedBox(height: scale(12)),
                              Text(
                                'No requests yet',
                                style: AppTypography.title.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scale(4)),
                              Text(
                                'All your pending, approved, and rejected requests will appear here.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySmall.withColor(
                                  AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(scale(20)),
                      itemCount: statusItems.length,
                      itemBuilder: (context, index) {
                        final wrapper = statusItems[index];
                        final item =
                            wrapper['data'] as Map<String, dynamic>? ?? {};
                        final status =
                            (wrapper['status'] as String?) ?? 'pending';

                        final label = _replaceMemberToPeer(item['activity_label']?.toString() ?? '');
                        final coinsAwarded =
                            item['coins_awarded']?.toString() ??
                            item['coins']?.toString() ??
                            '0';
                        final createdAtRaw =
                            item['created_at']?.toString() ?? '';
                        final reviewedAtRaw =
                            item['reviewed_at']?.toString() ?? '';
                        final payload =
                            item['payload'] as Map<String, dynamic>? ?? {};
                        final fields =
                            payload['fields'] as Map<String, dynamic>? ?? {};

                        String subtitle = '';
                        if (fields.containsKey('new_member_name')) {
                          subtitle = 'New peer: ${fields['new_member_name']}';
                        } else if (fields.containsKey('visitor_name')) {
                          subtitle = 'Visitor: ${fields['visitor_name']}';
                        } else if (fields.containsKey('circle_name')) {
                          subtitle = 'Circle: ${fields['circle_name']}';
                        } else if (fields.containsKey('meeting_date')) {
                          subtitle =
                              'Meeting date: ${_formatDateOnly(fields['meeting_date'].toString())}';
                        } else if (fields.containsKey('visit_date')) {
                          subtitle =
                              'Visit date: ${_formatDateOnly(fields['visit_date'].toString())}';
                        } else if (fields.containsKey('joining_date')) {
                          subtitle =
                              'Joining date: ${_formatDateOnly(fields['joining_date'].toString())}';
                        } else if (fields.containsKey('renewal_date')) {
                          subtitle =
                              'Renewal date: ${_formatDateOnly(fields['renewal_date'].toString())}';
                        } else if (fields.containsKey('spotlight_date')) {
                          subtitle =
                              'Spotlight date: ${_formatDateOnly(fields['spotlight_date'].toString())}';
                        } else if (fields.containsKey('story_url')) {
                          subtitle = 'Story: ${fields['story_url']}';
                        }

                        Color pillBg;
                        Color pillText;
                        IconData pillIcon;
                        String pillLabel;

                        if (status == 'approved') {
                          pillBg = const Color(0xFFE6F9F0);
                          pillText = Colors.green.shade800;
                          pillIcon = Icons.check_circle;
                          pillLabel = 'Approved';
                        } else if (status == 'rejected') {
                          pillBg = const Color(0xFFFEE2E2);
                          pillText = Colors.red.shade800;
                          pillIcon = Icons.cancel_rounded;
                          pillLabel = 'Rejected';
                        } else {
                          pillBg = const Color(0xFFF3F4F6);
                          pillText = AppColor.textSecondary;
                          pillIcon = Icons.timelapse_rounded;
                          pillLabel = 'Pending';
                        }

                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == statusItems.length - 1
                                ? 0
                                : scale(12),
                          ),
                          child: Container(
                            padding: EdgeInsets.all(scale(14)),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(scale(14)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: AppTypography.cardTitle
                                            .withColor(AppColor.textHeading),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: pillBg.withValues(alpha: 0.9),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            pillIcon,
                                            size: 14,
                                            color: pillText,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            pillLabel,
                                            style: AppTypography.captionSmall
                                                .withColor(pillText),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.monetization_on_outlined,
                                      size: scale(16),
                                      color: AppColor.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '+$coinsAwarded Coins',
                                      style: AppTypography.bodySmall.withColor(
                                        AppColor.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (subtitle.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      subtitle,
                                      style: AppTypography.captionSmall
                                          .withColor(AppColor.textSecondary),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                if (createdAtRaw.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      'Created: ${_formatDateTime(createdAtRaw)}',
                                      style: AppTypography.captionSmall
                                          .withColor(AppColor.textSecondary),
                                    ),
                                  ),
                                if (reviewedAtRaw.isNotEmpty &&
                                    status != 'pending')
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2.0),
                                    child: Text(
                                      '${status == 'approved' ? 'Approved' : 'Rejected'}: ${_formatDateTime(reviewedAtRaw)}',
                                      style: AppTypography.captionSmall
                                          .withColor(AppColor.textSecondary),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
