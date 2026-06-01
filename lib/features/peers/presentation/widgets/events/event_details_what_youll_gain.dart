import 'package:flutter/material.dart';

class EventDetailsWhatYoullGain extends StatelessWidget {
  final List<String> whatYoullGain;

  const EventDetailsWhatYoullGain({super.key, required this.whatYoullGain});

  @override
  Widget build(BuildContext context) {
    if (whatYoullGain.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "What You'll Gain",
            style: TextStyle(
              color: Color(0xFF111827),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...whatYoullGain.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6.0),
                      child: Icon(Icons.circle, color: Color(0xFF6366F1), size: 6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        g,
                        style: const TextStyle(
                          color: Color(0xFF4B5563),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
