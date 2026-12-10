import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/support_models.dart';
import '../../providers/support_provider.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/product_image.dart';

/// Chat with the support team about one ticket. New replies are fetched by
/// polling (the backend's SSE stream is not used).
class SupportThreadScreen extends StatefulWidget {
  final String ticketId;
  const SupportThreadScreen({super.key, required this.ticketId});

  /// How often the open thread is refreshed (tests shorten it).
  static Duration pollEvery = const Duration(seconds: 8);

  @override
  State<SupportThreadScreen> createState() => _SupportThreadScreenState();
}

class _SupportThreadScreenState extends State<SupportThreadScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<String> _images = [];
  Timer? _poll;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final sp = context.read<SupportProvider>();
    sp.loadThread(widget.ticketId);
    _poll = Timer.periodic(SupportThreadScreen.pollEvery, (_) {
      if (mounted && !_sending) sp.loadThread(widget.ticketId);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final files = await ImagePicker().pickMultiImage(limit: 5);
    if (!mounted || files.isEmpty) return;
    setState(() {
      _images
        ..clear()
        ..addAll(files.take(5).map((f) => f.path));
    });
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _input.text;
    setState(() {
      _sending = true;
      _error = null;
    });
    final err = await context.read<SupportProvider>().send(
      widget.ticketId,
      text: text,
      imagePaths: List.of(_images),
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = err;
      if (err == null) {
        _input.clear();
        _images.clear();
      }
    });
    if (err == null) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    }
  }

  String _time(DateTime? d) => d == null
      ? ''
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} '
            '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SupportProvider>();
    final ticket = sp.byId(widget.ticketId);
    return Scaffold(
      appBar: const NexstyloAppBar(showBack: true),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              12,
              AppSizes.screenPadding,
              8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ticket == null
                        ? 'Support chat'
                        : '#${ticket.ticketNo} · ${ticket.topicLabel}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (ticket != null)
                  Text(
                    ticket.statusLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.secondaryText,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ticket == null || ticket.thread.isEmpty
                ? Center(
                    child: sp.error != null
                        ? Text(
                            sp.error!,
                            style: const TextStyle(
                              color: AppColors.discountRed,
                            ),
                          )
                        : const CircularProgressIndicator(),
                  )
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(AppSizes.screenPadding),
                    children: [for (final m in ticket.thread) _bubble(m)],
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.discountRed,
                  fontSize: 13,
                ),
              ),
            ),
          if (ticket?.isFinished ?? false)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(
                'This ticket is closed. Replying will reopen it.',
                style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                8,
                12,
                8 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Attach images',
                    onPressed: _sending ? null : _pick,
                    icon: Badge(
                      isLabelVisible: _images.isNotEmpty,
                      label: Text('${_images.length}'),
                      child: const Icon(Icons.attach_file_rounded),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Type your message',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Send',
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(TicketMessage m) {
    final mine = m.fromUser;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.primaryBlack : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine && m.senderName.isNotEmpty)
              Text(
                m.senderName,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondaryText,
                ),
              ),
            if (m.text.isNotEmpty)
              Text(
                m.text,
                style: TextStyle(
                  fontSize: 14,
                  color: mine ? AppColors.white : AppColors.primaryText,
                ),
              ),
            if (m.imageKeys.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final k in m.imageKeys)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ProductImage(assetPath: k, width: 90, height: 90),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 3),
            Text(
              _time(m.createdAt),
              style: TextStyle(
                fontSize: 10.5,
                color: mine ? AppColors.white : AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
