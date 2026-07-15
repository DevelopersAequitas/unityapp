import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_event.dart';
import 'package:unity/features/impact/presentation/bloc/gratitude_script_state.dart';
import 'package:unity/features/impact/presentation/widgets/gratitude_script_card.dart';
import 'package:unity/features/impact/presentation/widgets/gratitude_script_form.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/constants/app_assets.dart';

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
    _progressController.addListener(_onTextChanged);
    _goalController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _progressController.removeListener(_onTextChanged);
    _goalController.removeListener(_onTextChanged);
    _progressController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SharedAppBar(titleText: 'Gratitude Script', centerTitle: true),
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

            if (_progressController.text.isEmpty &&
                data.formFields.meaningfulProgress != null) {
              _progressController.text = data.formFields.meaningfulProgress!;
            }
            if (_goalController.text.isEmpty &&
                data.formFields.goalForNextMonth != null) {
              _goalController.text = data.formFields.goalForNextMonth!;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RepaintBoundary(
                    key: _cardKey,
                    child: GratitudeScriptCard(
                      data: data,
                      oneWord: _progressController.text,
                      nextMonthGoal: _goalController.text,
                    ),
                  ),
                  const SizedBox(height: 32),
                  GratitudeScriptForm(
                    progressController: _progressController,
                    goalController: _goalController,
                  ),
                  const SizedBox(height: 32),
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

  Future<void> _generateAndSharePdf(ImpactScriptData data) async {
    setState(() => _isGeneratingPdf = true);
    try {
      final pdf = pw.Document();
      final user = data.user;
      final summary = data.summary;
      final dateStr = DateFormat('MMMM dd, yyyy').format(DateTime.now());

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

      final logoData = await rootBundle.load(
        AppAssets.peersGlobalLogo,
      );
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

      // Get accomplishments directly from API data
      final List<String> accomplishments = [];
      for (var item in data.script.checklistItems) {
        if (item.isAvailable) {
          if (item.relatedItems.isNotEmpty) {
            for (var ri in item.relatedItems) {
              if (ri.displayText != null && ri.displayText!.isNotEmpty) {
                accomplishments.add(ri.displayText!);
              }
            }
          } else if (item.displayText.isNotEmpty) {
            accomplishments.add(item.displayText);
          }
        }
      }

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
                  pw.RichText(
                    text: pw.TextSpan(
                      style: const pw.TextStyle(fontSize: 13, height: 1.7),
                      children: [
                        const pw.TextSpan(text: 'My name is '),
                        pw.TextSpan(
                          text: user.displayName,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.TextSpan(
                          text:
                              '. I run ${user.businessName ?? 'my business'}.',
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'This month I impacted ${summary.monthlyLivesImpacted} lives through Peers Global.',
                    style: const pw.TextStyle(fontSize: 13, height: 1.7),
                  ),
                  if (accomplishments.isNotEmpty) ...[
                    pw.SizedBox(height: 16),
                    ...accomplishments.map(
                      (text) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Bullet(
                          text: text,
                          style: const pw.TextStyle(fontSize: 12, height: 1.5),
                        ),
                      ),
                    ),
                  ],
                  if (summary.monthlyBusinessDone > 0) ...[
                    pw.SizedBox(height: 16),
                    pw.Text(
                      'I also did business worth ${NumberFormat.currency(symbol: "\$", decimalDigits: 2).format(summary.monthlyBusinessDone)}${businessPeers.isNotEmpty ? ' with $businessPeers' : ''} this month.',
                      style: const pw.TextStyle(fontSize: 13, height: 1.7),
                    ),
                  ],
                  if (_progressController.text.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 24),
                    pw.Text(
                      'One word for my month is— ${_progressController.text}.',
                      style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        height: 1.7,
                      ),
                    ),
                  ],
                  if (_goalController.text.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'My goal for next month is— ${_goalController.text}.',
                      style: const pw.TextStyle(fontSize: 13, height: 1.7),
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

      await SharePlus.instance.share(
        ShareParams(
          text: 'My Monthly Gratitude Script',
          files: [XFile(file.path)],
        ),
      );
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Error generating PDF: $e');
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
        await SharePlus.instance.share(
          ShareParams(
            text: 'My Monthly Gratitude Card',
            files: [XFile(file.path)],
          ),
        );
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Error sharing card: $e');
    } finally {
      if (mounted) setState(() => _isGeneratingCard = false);
    }
  }
}
