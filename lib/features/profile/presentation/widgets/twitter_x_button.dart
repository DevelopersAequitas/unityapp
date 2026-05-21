import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:url_launcher/url_launcher.dart';

class TwitterXButton extends StatelessWidget {
  final String url;
  final double Function(double) scaleFor;

  const TwitterXButton({
    super.key,
    required this.url,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Open Twitter / X',
      child: GestureDetector(
        onTap: () => _launchUrl(context, url),
        child: Container(
          width: scaleFor(48),
          height: scaleFor(48),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(10)),
            border: Border.all(color: AppColor.borderLight),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: FaIcon(
            FontAwesomeIcons.xTwitter,
            color: Colors.black,
            size: scaleFor(22),
          ),
        ),
      )
      .animate(onPlay: (controller) => controller.repeat(reverse: true))
      .scale(
        begin: const Offset(1.0, 1.0),
        end: const Offset(1.03, 1.03),
        duration: 2000.ms,
        curve: Curves.easeInOut,
      ),
    );
  }

  Future<void> _launchUrl(BuildContext context, String urlString) async {
    try {
      final url = Uri.parse(urlString);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $urlString';
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Twitter / X Profile'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}
