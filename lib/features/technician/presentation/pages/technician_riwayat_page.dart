import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/features/technician/data/technician_repository.dart';

class TechnicianRiwayatPage extends StatelessWidget {
  const TechnicianRiwayatPage({
    super.key,
    required this.tickets,
    required this.isLoading,
    required this.error,
    required this.selectedDateFilter,
    required this.customDateRange,
    required this.onRetry,
    required this.onTicketTap,
    required this.onDateFilterChanged,
    required this.onCustomDateRangeChanged,
  });

  final List<TechnicianTicket> tickets;
  final bool isLoading;
  final String? error;
  final String selectedDateFilter;
  final DateTimeRange? customDateRange;
  final VoidCallback onRetry;
  final ValueChanged<TechnicianTicket> onTicketTap;
  final ValueChanged<String> onDateFilterChanged;
  final ValueChanged<DateTimeRange> onCustomDateRangeChanged;

  static const Color _green = Color(0xFF007A3D);
  static const Color _lightGreen = Color(0xFFEAF4EC);

  List<TechnicianTicket> _filteredTickets() {
    final now = DateTime.now();
    final DateTimeRange? range = switch (selectedDateFilter) {
      '7 hari' => DateTimeRange(
        start: DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 6)),
        end: DateTime(now.year, now.month, now.day),
      ),
      'Bulan ini' => DateTimeRange(
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month, now.day),
      ),
      'Pilih tanggal' => customDateRange,
      _ => null,
    };
    if (range == null) return tickets;

    return tickets.where((ticket) {
      final completionDate = _parseCompletionDate(ticket.completedAt);
      if (completionDate == null) return false;
      final date = DateTime(
        completionDate.year,
        completionDate.month,
        completionDate.day,
      );
      final start = DateTime(
        range.start.year,
        range.start.month,
        range.start.day,
      );
      final end = DateTime(range.end.year, range.end.month, range.end.day);
      return !date.isBefore(start) && !date.isAfter(end);
    }).toList();
  }

  Future<void> _selectCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: customDateRange,
      helpText: 'Pilih rentang tanggal selesai',
      confirmText: 'Terapkan',
      saveText: 'Terapkan',
    );
    if (range == null) return;
    LiquidHaptics.selection();
    onCustomDateRangeChanged(range);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF55C27A) : _green;
    final visibleTickets = _filteredTickets();
    final contentText = DashboardV2Tokens.primaryText(context);
    final subtitleText = DashboardV2Tokens.subtitleText(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Riwayat pengerjaan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: contentText,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
                ),
              ),
              child: Text(
                '${visibleTickets.length} dari ${tickets.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Tiket yang sudah selesai ditangani.',
          style: TextStyle(fontSize: 12, color: subtitleText),
        ),
        const SizedBox(height: 14),
        _buildSummaryCard(
          context,
          accent: accent,
          isDark: isDark,
          visibleCount: visibleTickets.length,
        ),
        const SizedBox(height: 16),
        _buildDateFilters(context, accent: accent, isDark: isDark),
        const SizedBox(height: 12),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null)
          _buildMessage(
            context,
            icon: Icons.cloud_off_rounded,
            message: error!,
            actionLabel: 'Coba lagi',
            onAction: onRetry,
          )
        else if (tickets.isEmpty)
          _buildMessage(
            context,
            icon: Icons.history_rounded,
            message: 'Belum ada tiket yang selesai ditangani.',
          )
        else if (visibleTickets.isEmpty)
          _buildMessage(
            context,
            icon: Icons.event_busy_rounded,
            message: 'Tidak ada tiket selesai pada rentang tanggal ini.',
            actionLabel: 'Reset filter',
            onAction: () => onDateFilterChanged('Semua'),
          )
        else
          for (var index = 0; index < visibleTickets.length; index++) ...[
            _HistoryTicketCard(
              ticket: visibleTickets[index],
              onTap: () => onTicketTap(visibleTickets[index]),
            ),
            if (index < visibleTickets.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required Color accent,
    required bool isDark,
    required int visibleCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12271B) : _lightGreen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.28 : 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.task_alt_rounded, color: accent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Penyelesaian tiket',
                  style: TextStyle(
                    color: DashboardV2Tokens.subtitleText(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    '$visibleCount tiket ditampilkan',
                    key: ValueKey(visibleCount),
                    style: TextStyle(
                      color: DashboardV2Tokens.primaryText(context),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_outline_rounded, color: accent),
        ],
      ),
    );
  }

  Widget _buildDateFilters(
    BuildContext context, {
    required Color accent,
    required bool isDark,
  }) {
    final customLabel = customDateRange == null
        ? 'Pilih tanggal'
        : _formatRange(customDateRange!);
    const presets = ['Semua', '7 hari', 'Bulan ini'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.date_range_rounded, size: 17, color: accent),
            const SizedBox(width: 7),
            Text(
              'Filter tanggal selesai',
              style: TextStyle(
                color: DashboardV2Tokens.primaryText(context),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final preset in presets)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: _buildFilterChip(
                    context,
                    label: preset,
                    selected: selectedDateFilter == preset,
                    accent: accent,
                    isDark: isDark,
                    onTap: () {
                      LiquidHaptics.selection();
                      onDateFilterChanged(preset);
                    },
                  ),
                ),
              _buildFilterChip(
                context,
                label: customLabel,
                selected: selectedDateFilter == 'Pilih tanggal',
                accent: accent,
                isDark: isDark,
                icon: Icons.calendar_month_rounded,
                onTap: () => _selectCustomRange(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required Color accent,
    required bool isDark,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    final surface = isDark ? const Color(0xFF15251B) : Colors.white;
    return LiquidTapScale(
      child: Material(
        color: selected
            ? accent.withValues(alpha: isDark ? 0.22 : 0.12)
            : surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(
            color: selected
                ? accent.withValues(alpha: 0.45)
                : Colors.black.withValues(alpha: isDark ? 0.12 : 0.08),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: accent),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? accent
                        : DashboardV2Tokens.primaryText(context),
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessage(
    BuildContext context, {
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final accent = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF55C27A)
        : _green;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 36, color: accent.withValues(alpha: 0.75)),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onAction,
              icon: Icon(Icons.refresh_rounded, size: 17, color: accent),
              label: Text(actionLabel, style: TextStyle(color: accent)),
            ),
          ],
        ],
      ),
    );
  }

  DateTime? _parseCompletionDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = value.trim();
    final parsed = DateTime.tryParse(normalized);
    if (parsed != null) return parsed;

    final dayFirst = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})')
        .firstMatch(normalized);
    if (dayFirst != null) {
      return DateTime(
        int.parse(dayFirst.group(3)!),
        int.parse(dayFirst.group(2)!),
        int.parse(dayFirst.group(1)!),
      );
    }

    final namedMonth = RegExp(r'^(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})')
        .firstMatch(normalized);
    if (namedMonth == null) return null;
    const months = {
      'jan': 1,
      'january': 1,
      'feb': 2,
      'february': 2,
      'mar': 3,
      'march': 3,
      'apr': 4,
      'april': 4,
      'may': 5,
      'mei': 5,
      'jun': 6,
      'june': 6,
      'jul': 7,
      'july': 7,
      'aug': 8,
      'agustus': 8,
      'sep': 9,
      'september': 9,
      'oct': 10,
      'okt': 10,
      'october': 10,
      'oktober': 10,
      'nov': 11,
      'november': 11,
      'dec': 12,
      'des': 12,
      'december': 12,
      'desember': 12,
    };
    final month = months[namedMonth.group(2)!.toLowerCase()];
    if (month == null) return null;
    return DateTime(
      int.parse(namedMonth.group(3)!),
      month,
      int.parse(namedMonth.group(1)!),
    );
  }

  String _formatRange(DateTimeRange range) {
    String format(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-${date.year}';
    return '${format(range.start)} – ${format(range.end)}';
  }
}

class _HistoryTicketCard extends StatelessWidget {
  const _HistoryTicketCard({required this.ticket, required this.onTap});

  final TechnicianTicket ticket;
  final VoidCallback onTap;

  static const Color _green = Color(0xFF007A3D);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF55C27A) : _green;
    final background = isDark ? const Color(0xFF10231A) : Colors.white;

    return LiquidTapScale(
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () {
            LiquidHaptics.tap();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.28 : 0.16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.035),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.assignment_turned_in_rounded,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 7,
                        runSpacing: 4,
                        children: [
                          Text(
                            '#${ticket.ticketNo}',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          _StatusBadge(accent: accent, isDark: isDark),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        ticket.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: DashboardV2Tokens.primaryText(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _TicketMeta(
                        icon: Icons.location_on_outlined,
                        text: ticket.unit,
                      ),
                      if (ticket.completedAt?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 4),
                        _TicketMeta(
                          icon: Icons.schedule_rounded,
                          text: _formatTicketDate(ticket.completedAt!),
                        ),
                      ],
                      const SizedBox(height: 7),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lihat detail',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: accent,
                            size: 14,
                          ),
                        ],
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
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.accent, required this.isDark});

  final Color accent;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Selesai',
        style: TextStyle(
          color: accent,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TicketMeta extends StatelessWidget {
  const _TicketMeta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: DashboardV2Tokens.subtitleText(context)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: DashboardV2Tokens.subtitleText(context),
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

String _formatTicketDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(.*)$')
      .firstMatch(value.trim());
  if (match == null) return value;
  final suffix = match.group(4)!.replaceFirst('T', ' ');
  return '${match.group(3)}-${match.group(2)}-${match.group(1)}$suffix';
}
