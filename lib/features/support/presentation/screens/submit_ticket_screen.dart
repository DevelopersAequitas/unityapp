import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/support/presentation/bloc/submit_ticket_cubit.dart';
import 'package:unity/features/support/presentation/bloc/tickets_cubit.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/support_service.dart';

class SubmitTicketScreen extends StatefulWidget {
  const SubmitTicketScreen({super.key});

  @override
  State<SubmitTicketScreen> createState() => _SubmitTicketScreenState();
}

class _SubmitTicketScreenState extends State<SubmitTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descController = TextEditingController();

  late final SubmitTicketCubit _cubit;
  late final TicketsCubit _ticketsCubit;

  @override
  void initState() {
    super.initState();
    _cubit = SubmitTicketCubit(SupportService());
    _ticketsCubit = TicketsCubit(SupportService());
    _prefillFromProfile();
    _ticketsCubit.loadTickets();
  }

  Future<void> _prefillFromProfile() async {
    try {
      final profileService = ProfileService();
      final res = await profileService.getProfile();
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map<String, dynamic>) {
        final data = res['data'] as Map<String, dynamic>;
        String name = '';
        if (data['display_name'] != null && data['display_name'].toString().trim().isNotEmpty) {
          name = data['display_name'].toString().trim();
        } else {
          final first = data['first_name']?.toString() ?? '';
          final last = data['last_name']?.toString() ?? '';
          name = ('$first $last').trim();
        }

        final email = data['email']?.toString() ?? '';

        setState(() {
          if (name.isNotEmpty) _nameController.text = name;
          if (email.isNotEmpty) _emailController.text = email;
        });
      }
    } catch (_) {
      // ignore errors; leave fields empty
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _descController.dispose();
    _cubit.close();
    _ticketsCubit.close();
    super.dispose();
  }

  void _onSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final payload = {
      'contact_name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'subject': _subjectController.text.trim(),
      'description': _descController.text.trim(),
    };

    _cubit.submit(payload);
  }

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF5F7FA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColor.borderLight)),
      );

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColor.buttonbackgroundcolor,
          title: const Text('Submit a ticket'),
          centerTitle: true,
          elevation: 0,
        ),
        body: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: _cubit),
            BlocProvider.value(value: _ticketsCubit),
          ],
          child: BlocListener<SubmitTicketCubit, dynamic>(
            listener: (context, state) {
              if (state is SubmitTicketSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket submitted successfully')));
                // clear form and refresh list
                _subjectController.clear();
                _descController.clear();
                _ticketsCubit.loadTickets();
              } else if (state is SubmitTicketError) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
              }
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text('Request Information', style: AppTypography.title),
                  const SizedBox(height: 16),

                  // Contact Name
                  Text('Contact Name *', style: AppTypography.body),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    decoration: _fieldDecoration(''),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter contact name' : null,
                  ),
                  const SizedBox(height: 16),

                  // Email
                  Text('Email *', style: AppTypography.body),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _fieldDecoration(''),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Enter email';
                      if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+").hasMatch(v.trim())) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Subject
                  Text('Subject *', style: AppTypography.body),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _subjectController,
                    decoration: _fieldDecoration(''),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter subject' : null,
                  ),
                  const SizedBox(height: 16),

                  // Description
                  Text('Description', style: AppTypography.body),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descController,
                    decoration: _fieldDecoration(''),
                    maxLines: 8,
                  ),
                  const SizedBox(height: 24),

                  BlocBuilder<SubmitTicketCubit, dynamic>(
                    builder: (context, state) {
                      final isLoading = state is SubmitTicketLoading;
                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _onSubmit,
                          style: ElevatedButton.styleFrom(backgroundColor: AppColor.buttonbackgroundcolor, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          child: isLoading ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Submit', style: AppTypography.button),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  Text('Submitted Tickets', style: AppTypography.title),
                  const SizedBox(height: 12),
                  BlocBuilder<TicketsCubit, dynamic>(builder: (context, state) {
                    if (state is TicketsLoading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is TicketsError) {
                      return Text('Error: ${state.message}');
                    } else if (state is TicketsSuccess) {
                      final tickets = state.tickets;
                      if (tickets.isEmpty) return const Text('No tickets submitted yet.');
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: tickets.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final t = tickets[idx] as Map<String, dynamic>;
                          final subject = t['subject']?.toString() ?? 'No subject';
                          final status = t['status']?.toString() ?? '';
                          final created = t['created_at']?.toString() ?? t['created']?.toString() ?? '';
                          return ListTile(
                            tileColor: const Color(0xFFFFFFFF),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            title: Text(subject, style: AppTypography.bodyMedium),
                            subtitle: Text(status + (created.isNotEmpty ? ' • $created' : '')),
                          );
                        },
                      );
                    }

                    return const SizedBox.shrink();
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
  }
}
