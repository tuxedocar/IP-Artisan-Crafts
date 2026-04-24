import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../services/inquiry_service.dart';

class InquiriesScreen extends StatefulWidget {
  const InquiriesScreen({super.key});

  @override
  State<InquiriesScreen> createState() => _InquiriesScreenState();
}

class _InquiriesScreenState extends State<InquiriesScreen> {
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  late Future<List<Map<String, dynamic>>> _inquiriesFuture;
  List<Map<String, dynamic>> _craftOptions = const <Map<String, dynamic>>[];
  String? _selectedCraftId;
  bool _isSending = false;
  RealtimeChannel? _craftsChannel;

  @override
  void initState() {
    super.initState();
    _inquiriesFuture = inquiryService.fetchUserInquiries();
    _loadCraftOptions();
    _subscribeToCraftChanges();
  }

  void _subscribeToCraftChanges() {
    _craftsChannel = supabase
        .channel('public:crafts:inquiries')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'crafts',
          callback: (_) {
            _loadCraftOptions();
          },
        )
        .subscribe();
  }

  Future<void> _loadCraftOptions() async {
    try {
      final options = await inquiryService.fetchCraftOptions();
      if (!mounted) {
        return;
      }
      setState(() {
        _craftOptions = options;
        if (options.isNotEmpty && _selectedCraftId == null) {
          _selectedCraftId = options.first['id']?.toString();
        }
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load craft options right now.')),
      );
    }
  }

  Future<void> _reloadInquiries() async {
    setState(() {
      _inquiriesFuture = inquiryService.fetchUserInquiries();
    });
  }

  Future<void> _sendInquiry() async {
    if (_isSending) {
      return;
    }

    final craftId = _selectedCraftId;
    if (craftId == null || craftId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a craft before sending inquiry.')),
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    final result = await inquiryService.sendInquiry(
      craftId: craftId,
      message: _messageController.text,
      budget: _budgetController.text,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSending = false;
    });

    if (result.status == InquiryActionStatus.sent) {
      _messageController.clear();
      _budgetController.clear();
      await _reloadInquiries();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inquiry sent successfully.')),
      );
      return;
    }

    String message = 'Failed to send inquiry.';
    if (result.status == InquiryActionStatus.needsAuth) {
      message = 'Please sign in first to send an inquiry.';
    } else if (result.status == InquiryActionStatus.invalidMessage) {
      message = 'Inquiry message cannot be empty.';
    } else if (result.error != null) {
      message = 'Failed to send inquiry: ${result.error}';
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _cancelInquiry(String inquiryId) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Cancel Inquiry',
            style: TextStyle(
              fontFamily: 'serif',
              color: AppColors.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'This will remove your inquiry thread from the app and database. Continue?',
            style: TextStyle(fontFamily: 'sans-serif', color: AppColors.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
              ),
              child: const Text('Cancel Inquiry', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (approved != true) {
      return;
    }

    final result = await inquiryService.cancelInquiry(inquiryId);
    if (!mounted) {
      return;
    }

    if (result.status == InquiryActionStatus.canceled) {
      await _reloadInquiries();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inquiry canceled successfully.')),
      );
      return;
    }

    String message = 'Failed to cancel inquiry.';
    if (result.status == InquiryActionStatus.needsAuth) {
      message = 'Please sign in first to cancel an inquiry.';
    } else if (result.error != null) {
      message = 'Failed to cancel inquiry: ${result.error}';
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _resolveImageUrl(dynamic imageUrls) {
    if (imageUrls is List && imageUrls.isNotEmpty) {
      final first = imageUrls.first;
      if (first is String && first.trim().isNotEmpty) {
        return first;
      }
    }
    return 'https://picsum.photos/200/200?seed=inquiry-craft';
  }

  String _formatCreatedAt(String? raw) {
    if (raw == null || raw.isEmpty) {
      return 'Just now';
    }

    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) {
      return raw;
    }

    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final month = months[dt.month - 1];
    final minute = dt.minute.toString().padLeft(2, '0');
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final suffix = dt.hour >= 12 ? 'PM' : 'AM';
    return '$month ${dt.day} • $hour:$minute $suffix';
  }

  Map<String, dynamic>? _extractCraft(Map<String, dynamic> inquiry) {
    final raw = inquiry['crafts'];
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    return null;
  }

  @override
  void dispose() {
    if (_craftsChannel != null) {
      supabase.removeChannel(_craftsChannel!);
    }
    _messageController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface.withAlpha(240),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.primaryContainer),
          onPressed: () {},
        ),
        title: const Text(
          'UGMAD',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryContainer,
            letterSpacing: 2.0,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.15,
              child: CustomPaint(painter: MotifPainter(spacing: 50)),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: AppColors.primaryContainer,
              onRefresh: () async {
                await _reloadInquiries();
              },
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                children: [
                  const Text(
                    'Inquiry Threads',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 38,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Send custom requests and cancel threads if your plans change.',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 14,
                      color: AppColors.onSurface.withAlpha(180),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _inquiriesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryContainer,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Failed to load inquiries: ${snapshot.error}',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              color: AppColors.onSurface.withAlpha(190),
                            ),
                          ),
                        );
                      }

                      final inquiries = snapshot.data ?? const [];
                      if (inquiries.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'No inquiries yet. Start a new thread below to message an artisan.',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              height: 1.5,
                              color: AppColors.onSurface.withAlpha(190),
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: inquiries.map((inquiry) {
                          final inquiryId = inquiry['id']?.toString() ?? '';
                          final craft = _extractCraft(inquiry);
                          final craftName = craft?['name']?.toString() ?? 'Craft item';
                          final material =
                              craft?['material']?.toString() ?? 'Heritage craft';

                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.onSurface.withAlpha(10),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        _resolveImageUrl(craft?['image_urls']),
                                        width: 58,
                                        height: 58,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) {
                                          return Container(
                                            width: 58,
                                            height: 58,
                                            color: AppColors.surfaceContainerHighest,
                                            child: const Icon(
                                              Icons.image_not_supported,
                                              color: AppColors.primaryContainer,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            craftName,
                                            style: const TextStyle(
                                              fontFamily: 'serif',
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            material.toUpperCase(),
                                            style: const TextStyle(
                                              fontFamily: 'sans-serif',
                                              fontSize: 10,
                                              letterSpacing: 1.3,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.tertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    inquiry['message']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontSize: 14,
                                      height: 1.5,
                                      color: AppColors.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Text(
                                      _formatCreatedAt(
                                        inquiry['created_at']?.toString(),
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'sans-serif',
                                        fontSize: 11,
                                        letterSpacing: 0.8,
                                        color: AppColors.onSurface.withAlpha(140),
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton.icon(
                                      onPressed: inquiryId.isEmpty
                                          ? null
                                          : () => _cancelInquiry(inquiryId),
                                      icon: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      label: const Text(
                                        'CANCEL',
                                        style: TextStyle(
                                          fontFamily: 'sans-serif',
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Start a new thread',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'CRAFT',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: AppColors.onSurface.withAlpha(190),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        DropdownButtonFormField<String>(
                          value: _selectedCraftId,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: _craftOptions.map((craft) {
                            final id = craft['id']?.toString() ?? '';
                            final name = craft['name']?.toString() ?? 'Craft';
                            return DropdownMenuItem<String>(
                              value: id,
                              child: Text(name, overflow: TextOverflow.ellipsis),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedCraftId = value;
                            });
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'MESSAGE',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: AppColors.onSurface.withAlpha(190),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextField(
                          controller: _messageController,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Describe your custom request...',
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'OPTIONAL BUDGET (PHP)',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: AppColors.onSurface.withAlpha(190),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextField(
                          controller: _budgetController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '5000',
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.primaryContainer],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.onSurface.withAlpha(15),
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _isSending ? null : _sendInquiry,
                            icon: _isSending
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send, color: Colors.white, size: 18),
                            label: Text(
                              _isSending ? 'SENDING...' : 'SEND INQUIRY',
                              style: const TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
