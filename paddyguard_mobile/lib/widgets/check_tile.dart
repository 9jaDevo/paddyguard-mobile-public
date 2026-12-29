import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/check_record.dart';
import '../screens/result_screen.dart';
import 'ui.dart';

/// One past check: photo, disease name, date and a status chip.
class CheckTile extends StatelessWidget {
  final CheckRecord record;

  const CheckTile({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final unsure = record.isUncertain;
    final tone = unsure
        ? Tone.gold
        : record.isHealthy
            ? Tone.green
            : Tone.red;

    return PgCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ResultScreen(record: record, fromCamera: false),
      )),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 52,
              height: 52,
              child: Image.file(
                File(record.imagePath),
                fit: BoxFit.cover,
                cacheWidth: 156,
                errorBuilder: (_, _, _) =>
                    IconBox.tone(Icons.eco_outlined, tone, size: 52, radius: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FutureBuilder(
                  future: context.read<DiseaseRepository>().byLabel(record.label),
                  builder: (context, snap) => Text(
                    // A low-confidence result is not shown as a diagnosis.
                    unsure
                        ? t.notRecognised
                        : snap.data?.name.of(lang) ?? record.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatCheckDate(record.createdAt, lang),
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip(
              unsure
                  ? t.notSureChip
                  : record.isHealthy
                      ? t.healthyChip
                      : t.diseaseChip,
              tone: tone),
        ],
      ),
    );
  }
}

String formatCheckDate(DateTime d, String lang) {
  try {
    return DateFormat('d MMM · h:mm a', lang).format(d);
  } catch (_) {
    return DateFormat('d MMM · h:mm a').format(d);
  }
}
