import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_event.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_state.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/widgets/user_status_avatar.dart';

import 'package:unity/features/impact/presentation/screens/gratitude_script_history_screen.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';

class GratitudeScriptScreen extends StatefulWidget {
  const GratitudeScriptScreen({super.key});

  @override
  State<GratitudeScriptScreen> createState() => _GratitudeScriptScreenState();
}

class _GratitudeScriptScreenState extends State<GratitudeScriptScreen> {
  bool _isGeneratingPdf = false;
  bool _isGeneratingCard = false;
  final _progressController = TextEditingController();
  final _goalController = TextEditingController();
  final GlobalKey _cardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    context.read<GratitudeScriptBloc>().add(FetchGratitudeScript());
  }

  @override
  void dispose() {
    _progressController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(
        titleText: 'Gratitude Script',
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppColor.textPrimary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const GratitudeScriptHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<GratitudeScriptBloc, GratitudeScriptState>(
        listener: (context, state) {
          if (state is GratitudeScriptError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          if (state is GratitudeScriptLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is GratitudeScriptLoaded) {
            final data = state.scriptModel.data;

            // Initialize controllers if they are empty
            if (_progressController.text.isEmpty &&
                data.formFields.meaningfulProgress != null) {
              _progressController.text = data.formFields.meaningfulProgress!;
            }
            if (_goalController.text.isEmpty &&
                data.formFields.goalForNextMonth != null) {
              _goalController.text = data.formFields.goalForNextMonth!;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // _buildProfileHeader(data),
                  const SizedBox(height: 16),
                  RepaintBoundary(key: _cardKey, child: _buildScriptCard(data)),
                  const SizedBox(height: 24),
                  if (_isGeneratingPdf || _isGeneratingCard)
                    const Center(child: CircularProgressIndicator())
                  else
                    _buildActionButtons(data),
                  const SizedBox(height: 40),
                ],
              ),
            );
          }

          return const Center(child: Text('No script data available'));
        },
      ),
    );
  }

  Widget _buildProfileHeader(ImpactScriptData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primary.withOpacity(0.05), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primary.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          UserStatusAvatar(
            userId: data.user.userId,
            avatarUrl: data.user.profilePhotoUrl ?? '',
            userName: data.user.displayName,
            size: 60,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.user.displayName,
                  style: AppTypography.h3.bold.withColor(AppColor.textHeading),
                ),
                Text(
                  '${data.period.month} ${data.period.year}',
                  style: AppTypography.bodyMedium
                      .withColor(AppColor.primary)
                      .bold,
                ),
                if (data.user.businessName != null)
                  Text(
                    data.user.businessName!,
                    style: AppTypography.bodySmall.withColor(
                      AppColor.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isCategoryPlaceholder(String? category) {
    if (category == null) return true;
    final c = category.trim().toLowerCase();
    return c.isEmpty || 
           c == 'your category' || 
           c == 'general' || 
           c == 'category' || 
           c == 'select category';
  }

  Widget _buildScriptCard(ImpactScriptData data) {
    final user = data.user;
    final summary = data.summary;
    final formFields = data.formFields;
    final dateStr = DateFormat('MMMM dd, yyyy').format(DateTime.now());

    final accomplishments = data.checklistItems
        .where((item) => item.isAvailable)
        .map((item) => item.displayText)
        .toList();

    final businessPeers = data.checklistItems
        .where(
          (item) => item.key.contains('business') || item.key.contains('deal'),
        )
        .expand((item) => item.relatedItems)
        .map((ri) => ri.peerName)
        .whereType<String>()
        .toSet()
        .join(", ");

    final bool showProgress = _progressController.text.trim().isNotEmpty;
    final bool showGoal = _goalController.text.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(color: AppColor.borderLight, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image.asset(
              //   'assets/Peers Global Unity Logo.png',
              //   height: 80,
              //   errorBuilder: (context, error, stackTrace) => const Icon(
              //     Icons.business,
              //     color: AppColor.primary,
              //     size: 40,
              //   ),
              // ),
              Text(
                dateStr,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textTertiary,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Hello Peers,',
            style: AppTypography.h3.bold
                .withColor(AppColor.textHeading)
                .copyWith(letterSpacing: -0.5),
          ),
          const SizedBox(height: 24),
          RichText(
            text: TextSpan(
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textPrimary,
                height: 1.7,
              ),
              children: [
                const TextSpan(text: 'My name is '),
                TextSpan(
                  text: user.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(
                  text:
                      '. I run ${user.businessName ?? 'my business'}${!_isCategoryPlaceholder(user.category) ? ' in the ' : '.'}',
                ),
                if (!_isCategoryPlaceholder(user.category)) ...[
                  TextSpan(
                    text: user.category,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: ' category.'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'This month, I had the privilege of impacting ${summary.monthlyLivesImpacted} lives through various collaborations and support. I am also grateful for the ₹${NumberFormat.currency(symbol: '', decimalDigits: 2).format(summary.monthlyBusinessDone)} business I could generate with my fellow peers.',
            style: AppTypography.bodyLarge.copyWith(
              height: 1.7,
              color: AppColor.textPrimary,
            ),
          ),
          if (accomplishments.isNotEmpty) ...[
            const SizedBox(height: 32),
            Text(
              'KEY ACCOMPLISHMENTS',
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.primary,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            ...accomplishments.map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColor.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        text,
                        style: AppTypography.bodyMedium.copyWith(height: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'So far, the total lives impacted in my Peers Global journey is ${summary.lifetimeLivesImpacted}.',
            style: AppTypography.bodyLarge.copyWith(
              height: 1.7,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Business Deals Done with Peers This Month: I completed business worth ₹${NumberFormat.currency(symbol: '', decimalDigits: 2).format(data.businessDealsThisMonth.totalAmount)}${businessPeers.isNotEmpty ? ' with $businessPeers' : ''}.',
            style: AppTypography.bodyLarge.copyWith(height: 1.7),
          ),
          if (showProgress || !_isGeneratingCard) ...[
            const SizedBox(height: 32),
            _buildUnderlineTextField(
              controller: _progressController,
              label: 'MEANINGFUL PROGRESS',
              hint: 'Describe your progress this month...',
            ),
          ],
          if (showGoal || !_isGeneratingCard) ...[
            const SizedBox(height: 24),
            _buildUnderlineTextField(
              controller: _goalController,
              label: 'NEXT MONTH\'S GOAL',
              hint: 'What do you want to achieve?',
            ),
          ],
          if (formFields.story != null && formFields.story!.isNotEmpty) ...[
            const SizedBox(height: 32),
            Text(
              'PERSONAL STORY',
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              formFields.story!,
              style: AppTypography.bodyLarge.copyWith(
                height: 1.7,
                color: AppColor.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 56),
          Text(
            'Thank you Peers Global',
            style: AppTypography.title.bold.copyWith(
              color: const Color(0xFF2E3A8C),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user.displayName,
            style: AppTypography.h3.bold.withColor(AppColor.textHeading),
          ),
        ],
      ),
    );
  }

  Widget _buildUnderlineTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.bold.copyWith(
            color: AppColor.primary.withOpacity(0.8),
            letterSpacing: 1.2,
          ),
        ),
        TextField(
          controller: controller,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.textPrimary,
            height: 1.6,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.bodyLarge.withColor(AppColor.textTertiary),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.borderLight, width: 0.8),
            ),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.borderLight, width: 0.8),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColor.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _generateAndSharePdf(ImpactScriptData data) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final pdf = pw.Document();
      final user = data.user;
      final summary = data.summary;
      final formFields = data.formFields;
      final dateStr = DateFormat('MMMM dd, yyyy').format(DateTime.now());

      // Load fonts for better typography in PDF
      final regularFont = pw.Font.ttf(
        await rootBundle.load(
          "assets/fonts/Libre_Franklin/static/LibreFranklin-Regular.ttf",
        ),
      );
      final boldFont = pw.Font.ttf(
        await rootBundle.load(
          "assets/fonts/Libre_Franklin/static/LibreFranklin-Bold.ttf",
        ),
      );
      final italicFont = pw.Font.ttf(
        await rootBundle
            .load("assets/fonts/Libre_Franklin/static/LibreFranklin-Italic.ttf")
            .catchError(
              (_) => rootBundle.load(
                "assets/fonts/Libre_Franklin/static/LibreFranklin-Regular.ttf",
              ),
            ),
      );

      // Load logo
      final logoData = await rootBundle.load(
        'assets/Peers Global Unity Logo.png',
      );
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

      final accomplishments = data.checklistItems
          .where((item) => item.isAvailable)
          .map((item) => item.displayText)
          .toList();

      final businessPeers = data.checklistItems
          .where(
            (item) =>
                item.key.contains('business') || item.key.contains('deal'),
          )
          .expand((item) => item.relatedItems)
          .map((ri) => ri.peerName)
          .whereType<String>()
          .toSet()
          .join(", ");

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          theme: pw.ThemeData.withFont(
            base: regularFont,
            bold: boldFont,
            italic: italicFont,
          ),
          build: (pw.Context context) {
            final double fullWidth = PdfPageFormat.a4.availableWidth;
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 48,
                vertical: 60,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Image(logoImage, height: 45),
                      pw.Text(
                        dateStr,
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 60),
                  pw.Text(
                    'Hello Peers,',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.black,
                    ),
                  ),
                  pw.SizedBox(height: 24),
                  pw.Text(
                    'My name is ${user.displayName}. I run ${user.businessName ?? 'my business'}${!_isCategoryPlaceholder(user.category) ? ' in the ${user.category} category.' : '.'}',
                    style: const pw.TextStyle(fontSize: 13, height: 1.7),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'This month, I had the privilege of impacting ${summary.monthlyLivesImpacted} lives through various collaborations and support. I am also grateful for the INR ${NumberFormat.currency(symbol: '', decimalDigits: 2).format(summary.monthlyBusinessDone)} business I could generate with my fellow peers.',
                    style: const pw.TextStyle(fontSize: 13, height: 1.7),
                  ),
                  if (accomplishments.isNotEmpty) ...[
                    pw.SizedBox(height: 32),
                    pw.Text(
                      'KEY ACCOMPLISHMENTS',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.indigo900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    pw.SizedBox(height: 12),
                    ...accomplishments.map(
                      (text) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Text(
                          '• $text',
                          style: const pw.TextStyle(fontSize: 11, height: 1.5),
                        ),
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 24),
                  pw.Text(
                    'So far, the total lives impacted in my Peers Global journey is ${summary.lifetimeLivesImpacted}.',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      height: 1.7,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    'Business Deals Done with Peers This Month: I completed business worth INR ${NumberFormat.currency(symbol: '', decimalDigits: 2).format(data.businessDealsThisMonth.totalAmount)}${businessPeers.isNotEmpty ? ' with $businessPeers' : ''}.',
                    style: const pw.TextStyle(fontSize: 12, height: 1.6),
                  ),
                  if (_progressController.text.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 32),
                    pw.Text(
                      'MEANINGFUL PROGRESS',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Text(
                      _progressController.text,
                      style: const pw.TextStyle(fontSize: 12, height: 1.6),
                    ),
                  ],
                  if (_goalController.text.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 20),
                    pw.Text(
                      'NEXT MONTH\'S GOAL',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Text(
                      _goalController.text,
                      style: const pw.TextStyle(fontSize: 12, height: 1.6),
                    ),
                  ],
                  if (formFields.story != null &&
                      formFields.story!.isNotEmpty) ...[
                    pw.SizedBox(height: 24),
                    pw.Text(
                      'PERSONAL STORY',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      formFields.story!,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontStyle: pw.FontStyle.italic,
                        height: 1.6,
                        color: PdfColors.grey800,
                      ),
                    ),
                  ],
                  pw.SizedBox(height: 60),
                  pw.Divider(color: PdfColors.grey300, thickness: 0.5),
                  pw.SizedBox(height: 24),
                  pw.Text(
                    'Thank you Peers Global',
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo900,
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text(
                    user.displayName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File(
        "${output.path}/Gratitude_Script_${user.displayName.replaceAll(' ', '_')}.pdf",
      );
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'My Monthly Gratitude Script');
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error generating PDF: $e');
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _generateAndShareCard() async {
    setState(() => _isGeneratingCard = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();

      if (pngBytes != null) {
        final output = await getTemporaryDirectory();
        final file = File(
          "${output.path}/Gratitude_Card_${DateTime.now().millisecondsSinceEpoch}.png",
        );
        await file.writeAsBytes(pngBytes);
        await Share.shareXFiles([
          XFile(file.path),
        ], text: 'My Monthly Gratitude Card');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error sharing card: $e');
      }
    } finally {
      if (mounted) setState(() => _isGeneratingCard = false);
    }
  }

  Widget _buildActionButtons(ImpactScriptData data) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _generateAndSharePdf(data),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Share as PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _generateAndShareCard,
                icon: const Icon(Icons.style_outlined),
                label: const Text('Share as Card'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColor.primary,
                  side: const BorderSide(color: AppColor.primary),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
