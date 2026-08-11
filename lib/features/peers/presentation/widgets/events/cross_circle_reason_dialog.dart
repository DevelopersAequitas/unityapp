import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

class CrossCircleReasonDialog extends StatefulWidget {
  final String eventTitle;
  final ValueChanged<String> onSubmit;
  final ValueChanged<String>? onSubmitCoupon;
  final bool hideCoupon;
  final bool allowCouponOnly;

  const CrossCircleReasonDialog({
    super.key,
    required this.eventTitle,
    required this.onSubmit,
    this.onSubmitCoupon,
    this.hideCoupon = false,
    this.allowCouponOnly = false,
  });

  static Future<void> show(
    BuildContext context, {
    required String eventTitle,
    required ValueChanged<String> onSubmit,
    ValueChanged<String>? onSubmitCoupon,
    bool hideCoupon = false,
    bool allowCouponOnly = false,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cross Circle Reason',
      barrierColor: Colors.black.withValues(alpha: 0.6),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (ctx, anim1, anim2) {
        return CrossCircleReasonDialog(
          eventTitle: eventTitle,
          onSubmit: onSubmit,
          onSubmitCoupon: onSubmitCoupon,
          hideCoupon: hideCoupon,
          allowCouponOnly: allowCouponOnly,
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return ScaleTransition(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  @override
  State<CrossCircleReasonDialog> createState() => _CrossCircleReasonDialogState();
}

class _CrossCircleReasonDialogState extends State<CrossCircleReasonDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();
  bool _canSubmitReason = false;
  bool _canSubmitCoupon = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.hideCoupon || widget.allowCouponOnly ? 1 : 2,
      vsync: this,
    );
    _reasonController.addListener(_onReasonChanged);
    _couponController.addListener(_onCouponChanged);
  }

  void _onReasonChanged() {
    final text = _reasonController.text.trim();
    final isValid = text.isNotEmpty && text.length >= 10;
    if (isValid != _canSubmitReason) {
      setState(() {
        _canSubmitReason = isValid;
      });
    }
  }

  void _onCouponChanged() {
    final text = _couponController.text.trim();
    final isValid = text.isNotEmpty;
    if (isValid != _canSubmitCoupon) {
      setState(() {
        _canSubmitCoupon = isValid;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reasonController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Icon and Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Iconsax.security_safe,
                    color: Color(0xFF6366F1),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'Request Entry',
                    style: TextStyle(
                      color: Color(0xFF1E293B),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Title & Description
            Text(
              'You are requesting entry for:',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.eventTitle,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),

            if (!widget.hideCoupon && !widget.allowCouponOnly) ...[
              Container(
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: const Color(0xFF6366F1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: const Color(0xFF64748B),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(text: 'Request Reason'),
                    Tab(text: 'Coupon Code'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (widget.hideCoupon)
              _buildReasonInputView()
            else if (widget.allowCouponOnly)
              _buildCouponInputView()
            else
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  if (_tabController.index == 0) {
                    return _buildReasonInputView();
                  } else {
                    return _buildCouponInputView();
                  }
                },
              ),

            const SizedBox(height: 20),
            // Action Buttons
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 46,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 46,
                    child: AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, _) {
                        final isCouponTab = widget.allowCouponOnly || (!widget.hideCoupon && _tabController.index == 1);
                        final isEnabled = widget.allowCouponOnly || (isCouponTab ? _canSubmitCoupon : _canSubmitReason);

                        return ElevatedButton(
                          onPressed: isEnabled
                              ? () {
                                  Navigator.pop(context);
                                  if (widget.allowCouponOnly) {
                                    final coupon = _couponController.text.trim();
                                    if (coupon.isNotEmpty && widget.onSubmitCoupon != null) {
                                      widget.onSubmitCoupon!(coupon);
                                    } else {
                                      widget.onSubmit('');
                                    }
                                  } else if (isCouponTab) {
                                    if (widget.onSubmitCoupon != null) {
                                      widget.onSubmitCoupon!(_couponController.text.trim());
                                    } else {
                                      widget.onSubmit(_couponController.text.trim());
                                    }
                                  } else {
                                    widget.onSubmit(_reasonController.text.trim());
                                  }
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1),
                            disabledBackgroundColor: Colors.grey.shade200,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.allowCouponOnly
                                  ? (_couponController.text.trim().isNotEmpty
                                      ? 'Apply & Register'
                                      : 'Register without Coupon')
                                  : (isCouponTab ? 'Apply & Register' : 'Submit Request'),
                              style: TextStyle(
                                color: isEnabled ? Colors.white : Colors.grey.shade400,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReasonInputView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Reason for attending (Min 10 characters)',
          style: TextStyle(
            color: Color(0xFF475569),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reasonController,
          maxLines: 3,
          maxLength: 250,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: 'e.g., I want to attend this event to connect with peers and share collaboration ideas.',
            hintStyle: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 13,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            counterText: '',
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
              borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _reasonController.text.length < 10
                  ? 'Type ${10 - _reasonController.text.length} more characters'
                  : 'Good to go!',
              style: TextStyle(
                color: _reasonController.text.length < 10
                    ? Colors.red.shade400
                    : const Color(0xFF10B981),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              '${_reasonController.text.length}/250',
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCouponInputView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Enter Pass / Coupon Code',
          style: TextStyle(
            color: Color(0xFF475569),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _couponController,
          maxLines: 1,
          style: const TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            hintText: 'e.g., VIPPASS2026',
            hintStyle: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 13,
              letterSpacing: 0,
              fontWeight: FontWeight.normal,
            ),
            prefixIcon: const Icon(
              Iconsax.ticket,
              color: Color(0xFF6366F1),
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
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
              borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.allowCouponOnly
              ? 'Enter a coupon code to apply discounts, or proceed directly to register.'
              : 'Entering a valid coupon code bypasses approval and immediately generates your QR code ticket.',
          style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 11,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

