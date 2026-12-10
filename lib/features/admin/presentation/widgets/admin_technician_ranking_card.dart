import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
import '../models/admin_models.dart';

/// Kartu Ranking Teknisi Bulanan — menampilkan peringkat teknisi
/// berdasarkan jumlah komplain selesai terhadap target bulanan (60).
class AdminTechnicianRankingCard extends StatelessWidget {
  const AdminTechnicianRankingCard({
    super.key,
    required this.isDark,
    required this.bulanLabel,
    required this.rows,
    this.targetPerTeknisi = 60,
  });

  final bool isDark;
  final String bulanLabel;
  final List<TechnicianPerfRow> rows;
  final int targetPerTeknisi;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);

    // Urutkan berdasarkan totalSelesai descending untuk ranking
    final sorted = List<TechnicianPerfRow>.from(rows)
      ..sort((a, b) => b.totalSelesai.compareTo(a.totalSelesai));

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Ranking Teknisi Bulanan - $bulanLabel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  children: [
                    const TextSpan(text: 'Target: '),
                    TextSpan(
                      text: '$targetPerTeknisi komplain selesai',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const TextSpan(text: ' per teknisi per bulan'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (sorted.isEmpty)
            // Empty state
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 36,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada data untuk ranking bulan ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 46,
                dataRowMinHeight: 46,
                dataRowMaxHeight: 60,
                columnSpacing: 14,
                horizontalMargin: 6,
                headingTextStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                dataTextStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                columns: const [
                  DataColumn(label: Text('Rank')),
                  DataColumn(label: Text('Nama Teknisi')),
                  DataColumn(label: Text('Total\nSelesai'), numeric: true),
                  DataColumn(label: Text('Target'), numeric: true),
                  DataColumn(label: Text('Persentase'), numeric: true),
                  DataColumn(label: Text('Capaian')),
                  DataColumn(label: Text('Progress')),
                ],
                rows: List.generate(sorted.length, (index) {
                  final row = sorted[index];
                  final pct = targetPerTeknisi > 0
                      ? (row.totalSelesai / targetPerTeknisi * 100)
                      : 0.0;
                  final pctClamped = pct.clamp(0.0, 100.0);
                  final capaianLabel = pct >= 100
                      ? 'Tercapai'
                      : pct >= 75
                          ? 'Hampir'
                          : pct >= 50
                              ? 'Sedang'
                              : 'Kurang';
                  final capaianColor = pct >= 100
                      ? const Color(0xFF15803D)
                      : pct >= 75
                          ? DashboardV2Tokens.statusInfo
                          : pct >= 50
                              ? const Color(0xFF92400E)
                              : const Color(0xFFB91C1C);
                  final capaianBg = pct >= 100
                      ? const Color(0xFFDCFCE7)
                      : pct >= 75
                          ? DashboardV2Tokens.statusInfoBackground
                          : pct >= 50
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFFEE2E2);
                  final barColor = pct >= 100
                      ? const Color(0xFF16A34A)
                      : pct >= 75
                          ? LiquidGlassTokens.brandTurquoise
                          : pct >= 50
                              ? const Color(0xFFD97706)
                              : const Color(0xFFDC2626);

                  // Rank medal emoji for top 3
                  final rankLabel = switch (index) {
                    0 => '🥇',
                    1 => '🥈',
                    2 => '🥉',
                    _ => '${index + 1}',
                  };

                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          rankLabel,
                          style: TextStyle(
                            fontSize: index < 3 ? 16 : 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      DataCell(
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(
                            row.namaTeknisi,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${row.totalSelesai}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                      DataCell(Text('$targetPerTeknisi')),
                      DataCell(
                        Text(
                          '${pct.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: capaianColor,
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: capaianBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            capaianLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: capaianColor,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        SizedBox(
                          width: 72,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: pctClamped / 100,
                                  minHeight: 7,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.12)
                                      : const Color(0xFFE2E8F0),
                                  color: barColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${row.totalSelesai}/$targetPerTeknisi',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: DashboardV2Tokens.subtitleText(
                                      context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
