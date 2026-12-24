import 'package:flutter/material.dart';
import '../../../domain/entities/discussion_guest_entity.dart';
import '../../discussion_colors.dart';
import 'guest_card.dart';

class SelectedGuests extends StatelessWidget {
  const SelectedGuests(this.guests, {super.key});
  final Iterable<DiscussionGuestEntity> guests;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: colors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Selected Peers',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  '${guests.length}',
                  style: TextStyle(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.builder(
              shrinkWrap: true,
              primary: false,
              itemCount: guests.length,
              itemBuilder: (_, index) {
                final guest = guests.elementAt(index);
                return GuestCard(guest.peer, role: guest.role);
              },
            ),
          ),
        ],
      ),
    );
  }
}
