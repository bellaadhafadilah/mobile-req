import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/components/components.dart';

class TechnicianNotification {
  const TechnicianNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.icon,
    required this.ticketNumber,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final String timeLabel;
  final IconData icon;
  final String ticketNumber;
  final bool isRead;

  factory TechnicianNotification.fromJson(Map<String, dynamic> json) {
    final values = <String, dynamic>{};
    final data = json['data'];
    if (data is Map) values.addAll(Map<String, dynamic>.from(data));
    values.addAll(json);

    String readText(List<String> keys) {
      for (final key in keys) {
        final value = values[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return '';
    }

    final id = readText(const ['id', 'notification_id']);
    final title = readText(const ['title', 'judul', 'subject']);
    final message = readText(const [
      'message',
      'body',
      'description',
      'keterangan',
      'content',
    ]);
    if (id.isEmpty || title.isEmpty || message.isEmpty) {
      throw const FormatException(
        'Notifikasi harus memiliki id, judul, dan pesan.',
      );
    }

    final timestamp = readText(const [
      'created_at',
      'createdAt',
      'time',
      'time_label',
    ]);
    final type = readText(const ['type', 'event']).toLowerCase();
    final searchableText = '$type $title $message'.toLowerCase();
    final readValue = values['is_read'] ?? values['read'];
    final readAt = values['read_at'];

    return TechnicianNotification(
      id: id,
      title: title,
      message: message,
      timeLabel: _notificationTimeLabel(timestamp),
      icon: _notificationIcon(searchableText),
      ticketNumber: readText(const ['ticket_no', 'ticketNumber', 'no_tiket']),
      isRead: _notificationRead(readValue, readAt),
    );
  }

  TechnicianNotification copyWith({bool? isRead}) {
    return TechnicianNotification(
      id: id,
      title: title,
      message: message,
      timeLabel: timeLabel,
      icon: icon,
      ticketNumber: ticketNumber,
      isRead: isRead ?? this.isRead,
    );
  }

  static bool _notificationRead(dynamic value, dynamic readAt) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == '1' || normalized == 'true' || normalized == 'yes') {
      return true;
    }
    if (readAt != null && readAt.toString().trim().isNotEmpty) return true;
    return false;
  }

  static IconData _notificationIcon(String value) {
    if (value.contains('assign') || value.contains('tugas')) {
      return Icons.assignment_rounded;
    }
    if (value.contains('selesai') || value.contains('complete')) {
      return Icons.task_alt_rounded;
    }
    if (value.contains('proses') || value.contains('progress')) {
      return Icons.engineering_rounded;
    }
    return Icons.notifications_active_rounded;
  }

  static String _notificationTimeLabel(String value) {
    if (value.isEmpty) return 'Waktu tidak tersedia';
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    final localDate = date.toLocal();
    final now = DateTime.now();
    final time =
        '${localDate.hour.toString().padLeft(2, '0')}:${localDate.minute.toString().padLeft(2, '0')}';
    if (localDate.year == now.year &&
        localDate.month == now.month &&
        localDate.day == now.day) {
      return 'Hari ini • $time';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${localDate.day} ${months[localDate.month - 1]} ${localDate.year} • $time';
  }
}

class TechnicianNotificationsPage extends StatefulWidget {
  const TechnicianNotificationsPage({
    super.key,
    required this.notifications,
    required this.onNotificationsChanged,
  });

  final List<TechnicianNotification> notifications;
  final ValueChanged<List<TechnicianNotification>> onNotificationsChanged;

  @override
  State<TechnicianNotificationsPage> createState() =>
      _TechnicianNotificationsPageState();
}

class _TechnicianNotificationsPageState
    extends State<TechnicianNotificationsPage> {
  late List<TechnicianNotification> _notifications;

  int get _unreadCount =>
      _notifications.where((notification) => !notification.isRead).length;

  @override
  void initState() {
    super.initState();
    _notifications = List.of(widget.notifications);
  }

  void _markAllAsRead() {
    if (_unreadCount == 0) return;
    final updated = _notifications
        .map((notification) => notification.copyWith(isRead: true))
        .toList();
    setState(() => _notifications = updated);
    widget.onNotificationsChanged(updated);
  }

  Future<void> _openNotification(TechnicianNotification notification) async {
    final updatedNotification = notification.copyWith(isRead: true);
    final updated = _notifications
        .map((item) => item.id == notification.id ? updatedNotification : item)
        .toList();
    setState(() => _notifications = updated);
    widget.onNotificationsChanged(updated);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final accent = DashboardV2Tokens.primaryIcon(dialogContext);
        final mediaQuery = MediaQuery.of(dialogContext);
        return Dialog(
          key: const ValueKey('technician-notification-detail-dialog'),
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: mediaQuery.size.height * 0.78,
            ),
            child: GlassSurface(
              variant: GlassSurfaceVariant.frosted,
              tier: GlassSurfaceTier.simulated,
              borderRadius: BorderRadius.circular(24),
              borderColor: accent.withValues(alpha: isDark ? 0.34 : 0.24),
              padding: EdgeInsets.zero,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            updatedNotification.icon,
                            color: accent,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Detail notifikasi',
                            style: TextStyle(
                              color: DashboardV2Tokens.primaryText(
                                dialogContext,
                              ),
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey(
                            'technician-notification-detail-close-icon',
                          ),
                          tooltip: 'Tutup detail notifikasi',
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: DashboardV2Tokens.subtitleText(
                              dialogContext,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      updatedNotification.title,
                      style: TextStyle(
                        color: DashboardV2Tokens.primaryText(dialogContext),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      updatedNotification.message,
                      style: TextStyle(
                        color: DashboardV2Tokens.subtitleText(dialogContext),
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    if (updatedNotification.ticketNumber.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nomor tiket',
                              style: TextStyle(
                                color: DashboardV2Tokens.subtitleText(
                                  dialogContext,
                                ),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              updatedNotification.ticketNumber,
                              style: TextStyle(
                                color: DashboardV2Tokens.primaryText(
                                  dialogContext,
                                ),
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(Icons.schedule_rounded, color: accent, size: 16),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            updatedNotification.timeLabel,
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey(
                          'technician-notification-detail-close',
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('Tutup'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [
                        Color(0xFF071B1E),
                        Color(0xFF0B1725),
                        Color(0xFF0C231D),
                      ]
                    : const [
                        Color(0xFFE9F8F6),
                        Color(0xFFF6FBF8),
                        Color(0xFFF1F8E9),
                      ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Kembali ke Dashboard Teknisi',
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notifikasi',
                                  style: TextStyle(
                                    color: DashboardV2Tokens.primaryText(
                                      context,
                                    ),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '$_unreadCount belum dibaca',
                                  style: TextStyle(
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_unreadCount > 0)
                            TextButton.icon(
                              onPressed: _markAllAsRead,
                              icon: Icon(
                                Icons.done_all_rounded,
                                size: 18,
                                color: accent,
                              ),
                              label: Text(
                                'Baca semua',
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _notifications.isEmpty
                          ? _buildEmptyState(context)
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _notifications.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) =>
                                  _buildNotificationCard(
                                    context,
                                    _notifications[index],
                                    accent: accent,
                                    isDark: isDark,
                                  ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    TechnicianNotification notification, {
    required Color accent,
    required bool isDark,
  }) {
    final foreground = notification.isRead
        ? DashboardV2Tokens.subtitleText(context)
        : DashboardV2Tokens.primaryText(context);

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(20),
      borderColor: notification.isRead
          ? DashboardV2Tokens.chevronColor(context).withValues(alpha: 0.18)
          : accent.withValues(alpha: 0.30),
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openNotification(notification),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(notification.icon, color: accent, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                color: foreground,
                                fontSize: 14,
                                fontWeight: notification.isRead
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!notification.isRead) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notification.message,
                        style: TextStyle(
                          color: DashboardV2Tokens.subtitleText(context),
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        notification.timeLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                color: accent,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada notifikasi',
              style: TextStyle(
                color: DashboardV2Tokens.primaryText(context),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Notifikasi penugasan akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: DashboardV2Tokens.subtitleText(context),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
