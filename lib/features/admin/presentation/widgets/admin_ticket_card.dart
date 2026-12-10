import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../models/admin_models.dart';

/// Kartu tiket Permintaan / Komplain untuk daftar antrean Admin IT.
class AdminTicketCard extends StatelessWidget {
  const AdminTicketCard({
    super.key,
    required this.ticket,
    required this.statusBgColor,
    required this.statusTextColor,
    required this.priorityBgColor,
    required this.priorityTextColor,
    required this.onTindakLanjut,
    required this.onDetailHistori,
    this.primaryActionLabel = 'Tindak Lanjut',
    this.statusLabel,
    this.showPrimaryAction = true,
    this.showPetugasAction = false,
    this.onPetugas,
  });

  final AdminTicket ticket;
  final Color statusBgColor;
  final Color statusTextColor;
  final Color priorityBgColor;
  final Color priorityTextColor;
  final VoidCallback onTindakLanjut;
  final VoidCallback onDetailHistori;
  final String primaryActionLabel;
  final String? statusLabel;
  final bool showPrimaryAction;
  final bool showPetugasAction;
  final VoidCallback? onPetugas;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isPermintaan = ticket.jenis == 'Permintaan';
    final typeAccent = isPermintaan
        ? accent
        : (isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E));

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      borderColor: statusTextColor.withValues(alpha: isDark ? 0.38 : 0.24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [statusTextColor, typeAccent]),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      (isPermintaan
                              ? DashboardV2Tokens.iconPrimary
                              : typeAccent)
                          .withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.jenis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPermintaan ? accent : typeAccent,
                  ),
                ),
              ),
              Text(
                '#${ticket.ticketNo}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: priorityBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.prioritas,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: priorityTextColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel ?? ticket.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            ticket.judul,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ticket.keterangan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: DashboardV2Tokens.subtitleText(context),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _MetaChip(
                icon: Icons.person_outline_rounded,
                text: ticket.pelapor,
                accentColor: isDark
                    ? const Color(0xFF93C5FD)
                    : const Color(0xFF1D4ED8),
              ),
              _MetaChip(
                icon: Icons.apartment_rounded,
                text: ticket.unitKerja,
                accentColor: isDark
                    ? const Color(0xFFC4B5FD)
                    : const Color(0xFF6D28D9),
              ),
              _MetaChip(
                icon: Icons.schedule_rounded,
                text: ticket.tanggal,
                accentColor: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
              if (showPetugasAction)
                _MetaChip(
                  icon: Icons.engineering_outlined,
                  text: ticket.teknisi == null
                      ? 'Menunggu penugasan teknisi'
                      : 'Teknisi: ${ticket.teknisi}',
                  highlighted: ticket.teknisi != null,
                )
              else
                _MetaChip(
                  icon: Icons.engineering_outlined,
                  text: 'Teknisi: ${ticket.teknisi ?? 'Belum Ditugaskan'}',
                  highlighted: ticket.teknisi != null,
                ),
            ],
          ),
          if (showPetugasAction) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GlassButton(
                variant: GlassButtonVariant.primary,
                icon: Icons.people_alt_outlined,
                label: 'Petugas',
                onPressed: onPetugas,
              ),
            ),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              if (!showPrimaryAction) {
                return SizedBox(
                  width: double.infinity,
                  child: GlassButton(
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.history_rounded,
                    label: 'Detail & Histori',
                    onPressed: onDetailHistori,
                  ),
                );
              }

              final largeText =
                  MediaQuery.textScalerOf(context).scale(14) > 17.5;
              if (constraints.maxWidth < 300 || largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.edit_note_rounded,
                      label: primaryActionLabel,
                      onPressed: onTindakLanjut,
                    ),
                    const SizedBox(height: 8),
                    GlassButton(
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.history_rounded,
                      label: 'Detail & Histori',
                      onPressed: onDetailHistori,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.edit_note_rounded,
                      label: primaryActionLabel,
                      onPressed: onTindakLanjut,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.history_rounded,
                      label: 'Detail & Histori',
                      onPressed: onDetailHistori,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.text,
    this.accentColor,
    this.highlighted = false,
  });

  final IconData icon;
  final String text;
  final Color? accentColor;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color =
        accentColor ??
        (highlighted
            ? DashboardV2Tokens.primaryIcon(context)
            : DashboardV2Tokens.subtitleText(context));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
