// import 'package:flutter/material.dart';
// import 'package:sizer/sizer.dart';
// import 'package:unity/models/profile_model.dart';
// import 'package:unity/theme/color/app_color.dart';
// import 'package:unity/theme/typography/app_typography.dart';
// import 'package:url_launcher/url_launcher.dart';

// /// Compact “card” profile preview — matches shared design (gradient header,
// /// initials avatar, work row, contact circles).
// class ProfilePreviewScreen extends StatelessWidget {
//   final UserProfile profile;
//   final String? phone;
//   final String? email;

//   const ProfilePreviewScreen({
//     super.key,
//     required this.profile,
//     this.phone,
//     this.email,
//   });

//   static const Color _initialsNavy = Color(0xFF2E3A8C);
//   static const Color _badgeOrange = Color(0xFFFF5722);
//   static const Color _contactBlue = Color(0xFF007AFF);
//   static const Color _whatsappGreen = Color(0xFF25D366);
//   static const Color _mutedGrey = Color(0xFF808080);
//   static const Color _workIconGrey = Color(0xFFE8E8E8);
//   static const Color _briefcaseGrey = Color(0xFF424242);

//   @override
//   Widget build(BuildContext context) {
//     final fullName = _displayFullName();
//     final initials = _initials();
//     final location = _locationLine();
//     final bio = _bioLine(fullName);
//     final designation = (profile.designation ?? '').trim();
//     final company = (profile.companyName ?? '').trim();
//     final membershipLabel = _membershipStatusDisplay();

//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Material(
//             color: Colors.white,
//             elevation: 0,
//             child: SafeArea(
//               bottom: false,
//               child: Padding(
//                 padding: EdgeInsets.fromLTRB(0.5.w, 0, 2.w, 0.8.h),
//                 child: Row(
//                   children: [
//                     IconButton(
//                       icon: Icon(
//                         Icons.arrow_back_ios_new_rounded,
//                         color: AppColor.black,
//                         size: 20,
//                       ),
//                       padding: EdgeInsets.zero,
//                       constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
//                       onPressed: () => Navigator.pop(context),
//                     ),
//                     Text(
//                       'Profile',
//                       style: AppTypography.headingLarge.copyWith(
//                         fontSize: 18.sp,
//                         fontWeight: FontWeight.w700,
//                         color: AppColor.black,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//           Expanded(
//             child: SingleChildScrollView(
//               padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 4.h),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Stack(
//                     clipBehavior: Clip.none,
//                     children: [
//                       Positioned.fill(
//                         child: Align(
//                           alignment: Alignment.topCenter,
//                           child: SizedBox(
//                             height: 22.h,
//                             width: double.infinity,
//                             child: DecoratedBox(
//                               decoration: BoxDecoration(
//                                 gradient: LinearGradient(
//                                   begin: Alignment.centerLeft,
//                                   end: Alignment.centerRight,
//                                   colors: [
//                                     const Color(0xFFE8E4F5),
//                                     const Color(0xFFFFF4DC),
//                                   ],
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                       Padding(
//                         padding: EdgeInsets.only(top: 1.5.h, bottom: 2.h),
//                         child: Transform.translate(
//                           offset: Offset(0, -0.8.h),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               _avatar(initials),
//                               SizedBox(height: 1.2.h),
//                               _membershipBadge(membershipLabel),
//                               SizedBox(height: 1.5.h),
//                               Text(
//                                 fullName.toUpperCase(),
//                                 textAlign: TextAlign.left,
//                                 style: AppTypography.headingMedium.copyWith(
//                                   fontSize: 16.sp,
//                                   fontWeight: FontWeight.w800,
//                                   color: AppColor.black,
//                                   letterSpacing: 0.5,
//                                 ),
//                               ),
//                               if (location.isNotEmpty) ...[
//                                 SizedBox(height: 0.8.h),
//                                 Text(
//                                   location,
//                                   textAlign: TextAlign.left,
//                                   style: AppTypography.bodyMedium.copyWith(
//                                     color: _mutedGrey,
//                                     fontWeight: FontWeight.w400,
//                                   ),
//                                 ),
//                               ],
//                               SizedBox(height: 1.h),
//                               Text(
//                                 bio,
//                                 textAlign: TextAlign.left,
//                                 style: AppTypography.bodyMedium.copyWith(
//                                   color: _mutedGrey.withValues(alpha: 0.95),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: 2.h),
//                   Text(
//                     'Work Details',
//                     style: AppTypography.titleSmall.bold.copyWith(
//                       color: AppColor.black,
//                       fontSize: 14.sp,
//                     ),
//                   ),
//                   SizedBox(height: 1.5.h),
//                   _workRow(designation, company),
//                   SizedBox(height: 3.h),
//                   Text(
//                     'Contact',
//                     style: AppTypography.titleSmall.bold.copyWith(
//                       color: AppColor.black,
//                       fontSize: 14.sp,
//                     ),
//                   ),
//                   SizedBox(height: 2.h),
//                   _contactRow(context),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _avatar(String initialsText) {
//     final url = profile.avatar.trim();
//     final hasPhoto = url.isNotEmpty && url.startsWith('http');

//     return Container(
//       width: 28.w,
//       height: 28.w,
//       constraints: const BoxConstraints(maxWidth: 120, maxHeight: 120),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.06),
//             blurRadius: 16,
//             offset: const Offset(0, 6),
//           ),
//         ],
//       ),
//       clipBehavior: Clip.antiAlias,
//       child: hasPhoto
//           ? Image.network(url, fit: BoxFit.cover)
//           : Center(
//               child: Text(
//                 initialsText,
//                 style: TextStyle(
//                   fontSize: 22.sp,
//                   fontWeight: FontWeight.w800,
//                   color: _initialsNavy,
//                   height: 1,
//                 ),
//               ),
//             ),
//     );
//   }

//   /// Orange pill — shows API `membership_status` (e.g. `free_peer`, `Unity Peer`).
//   Widget _membershipBadge(String membershipStatusText) {
//     return Container(
//       padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
//       decoration: BoxDecoration(
//         color: _badgeOrange,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(Icons.perm_identity, color: Colors.white, size: 15.sp),
//           SizedBox(width: 1.5.w),
//           Flexible(
//             child: Text(
//               membershipStatusText,
//               maxLines: 2,
//               overflow: TextOverflow.ellipsis,
//               style: AppTypography.caption.copyWith(
//                 color: Colors.white,
//                 fontWeight: FontWeight.w600,
//                 fontSize: 11.sp,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _workRow(String designation, String company) {
//     return Container(
//       padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 1.w),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 48,
//             height: 48,
//             decoration: BoxDecoration(
//               color: _workIconGrey,
//               borderRadius: BorderRadius.circular(12),
//             ),
//             alignment: Alignment.center,
//             child: Icon(Icons.work_rounded, color: _briefcaseGrey, size: 26),
//           ),
//           SizedBox(width: 3.w),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   designation.isEmpty ? '—' : designation.toUpperCase(),
//                   style: AppTypography.caption.copyWith(
//                     color: _mutedGrey,
//                     fontWeight: FontWeight.w500,
//                     letterSpacing: 0.6,
//                   ),
//                 ),
//                 SizedBox(height: 0.4.h),
//                 Text(
//                   company.isEmpty ? '—' : company.toUpperCase(),
//                   style: AppTypography.bodyMedium.copyWith(
//                     fontWeight: FontWeight.w700,
//                     color: AppColor.black,
//                     height: 1.25,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           Container(
//             width: 32,
//             height: 32,
//             decoration: const BoxDecoration(
//               color: Color(0xFFF0F0F0),
//               shape: BoxShape.circle,
//             ),
//             child: Icon(
//               Icons.arrow_forward_ios_rounded,
//               size: 13,
//               color: AppColor.black,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _contactRow(BuildContext context) {
//     final p = _digitsOnly(phone);
//     final em = (email ?? '').trim();

//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//       children: [
//         _contactOrb(
//           color: _contactBlue,
//           icon: Icons.phone_rounded,
//           onTap: p.isEmpty ? () => _toast(context, 'No phone on profile') : () => _launchUri(Uri.parse('tel:$p')),
//         ),
//         _contactOrb(
//           color: _whatsappGreen,
//           icon: Icons.chat_rounded,
//           onTap: p.isEmpty ? () => _toast(context, 'No phone for WhatsApp') : () => _launchUri(Uri.parse('https://wa.me/$p')),
//         ),
//         _contactOrb(
//           color: _contactBlue,
//           icon: Icons.mail_rounded,
//           onTap: em.isEmpty ? () => _toast(context, 'No email on profile') : () => _launchUri(Uri.parse('mailto:$em')),
//         ),
//       ],
//     );
//   }

//   Widget _contactOrb({
//     required Color color,
//     required IconData icon,
//     required VoidCallback onTap,
//   }) {
//     return Material(
//       color: Colors.transparent,
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(40),
//         child: Container(
//           width: 56,
//           height: 56,
//           decoration: BoxDecoration(
//             color: color,
//             shape: BoxShape.circle,
//             boxShadow: [
//               BoxShadow(
//                 color: color.withValues(alpha: 0.35),
//                 blurRadius: 8,
//                 offset: const Offset(0, 3),
//               ),
//             ],
//           ),
//           alignment: Alignment.center,
//           child: Icon(icon, color: Colors.white, size: 26),
//         ),
//       ),
//     );
//   }

//   String _displayFullName() {
//     final fn = (profile.firstName ?? '').trim();
//     final ln = (profile.lastName ?? '').trim();
//     if (fn.isNotEmpty || ln.isNotEmpty) {
//       return '$fn $ln'.trim();
//     }
//     return profile.fullName.trim().isEmpty ? '—' : profile.fullName.trim();
//   }

//   String _initials() {
//     final fn = (profile.firstName ?? '').trim();
//     final ln = (profile.lastName ?? '').trim();
//     if (fn.isNotEmpty && ln.isNotEmpty) {
//       return '${fn[0]}${ln[0]}'.toUpperCase();
//     }
//     final full = profile.fullName.trim();
//     if (full.length >= 2) {
//       final parts = full.split(RegExp(r'\s+'));
//       if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
//         return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
//       }
//       return full.substring(0, 2).toUpperCase();
//     }
//     if (full.length == 1) return full.toUpperCase();
//     return '—';
//   }

//   String _locationLine() {
//     final parts = [
//       (profile.city ?? '').trim(),
//       (profile.state ?? '').trim(),
//       (profile.country ?? '').trim(),
//     ].where((s) => s.isNotEmpty).toList();
//     if (parts.isEmpty && (profile.location ?? '').trim().isNotEmpty) {
//       return profile.location!.trim();
//     }
//     return parts.join(', ');
//   }

//   String _bioLine(String name) {
//     final about = (profile.about ?? '').trim();
//     if (about.isNotEmpty) return about;
//     if (name != '—') return 'Hello, I am $name.';
//     return 'Hello, I am…';
//   }

//   /// Raw `membership_status` from profile (trimmed); em dash if missing.
//   String _membershipStatusDisplay() {
//     final raw = (profile.membershipStatus ?? '').trim();
//     if (raw.isEmpty) return '—';
//     return raw;
//   }

//   String _digitsOnly(String? raw) {
//     if (raw == null || raw.trim().isEmpty) return '';
//     return raw.replaceAll(RegExp(r'[^\d]'), '');
//   }

//   Future<void> _launchUri(Uri uri) async {
//     if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {}
//   }

//   void _toast(BuildContext context, String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
//   }
// }
