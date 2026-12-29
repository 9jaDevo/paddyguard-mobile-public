import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../data/treatment_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/disease_info.dart';
import '../models/treatment_plan.dart';
import '../screens/treatment_plan_screen.dart';
import 'ui.dart';

void openTreatmentPlan(BuildContext context, int planId) =>
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TreatmentPlanScreen(planId: planId),
    ));

/// On the Result screen: start a treatment plan for this diagnosis, or
/// show its progress if one exists.
class StartTreatmentCard extends StatelessWidget {
  final int checkId;
  final DiseaseInfo info;

  const StartTreatmentCard(
      {super.key, required this.checkId, required this.info});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final repo = context.watch<TreatmentRepository>();

    return FutureBuilder(
      future: repo.forCheck(checkId),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(height: 60);
        }
        final plan = snap.data;
        return PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconBox.tone(Icons.checklist_rounded, Tone.green,
                      size: 36, iconSize: 20, radius: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t.treatmentPlan,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (plan == null) ...[
                Text(t.treatmentPlanHint,
                    style: TextStyle(
                        fontSize: 14, height: 1.4, color: AppColors.muted)),
                const SizedBox(height: 12),
                PgButton(
                  t.startTreatment,
                  icon: Icons.playlist_add_check_rounded,
                  height: 50,
                  onPressed: () async {
                    final p = await context
                        .read<TreatmentRepository>()
                        .start(checkId: checkId, info: info);
                    if (context.mounted) openTreatmentPlan(context, p.id);
                  },
                ),
              ] else ...[
                PlanProgress(plan: plan),
                const SizedBox(height: 12),
                PgButton(
                  t.openPlan,
                  kind: BtnKind.outline,
                  icon: Icons.checklist_rounded,
                  height: 50,
                  onPressed: () => openTreatmentPlan(context, plan.id),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Progress bar + "3 of 6 done · Next: 4 Dec".
class PlanProgress extends StatelessWidget {
  final TreatmentPlan plan;

  const PlanProgress({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final next = plan.nextStep;
    final parts = [
      plan.allDone
          ? t.allStepsDone
          : t.stepsDone(plan.doneCount, plan.steps.length),
      if (next != null && plan.active)
        t.nextStepOn(DateFormat.MMMd(lang).format(plan.dateOf(next))),
      if (!plan.active) t.planFinished,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: plan.progress,
            minHeight: 8,
            backgroundColor: AppColors.track,
          ),
        ),
        const SizedBox(height: 6),
        Text(parts.join(' · '),
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.muted)),
      ],
    );
  }
}

/// Home: treatments in progress (hidden when there are none).
class ActiveTreatmentsCard extends StatelessWidget {
  const ActiveTreatmentsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final repo = context.watch<TreatmentRepository>();
    final diseases = context.read<DiseaseRepository>();

    return FutureBuilder(
      future: repo.active(),
      builder: (context, snap) {
        final plans = snap.data ?? const <TreatmentPlan>[];
        if (plans.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: PgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconBox.tone(Icons.checklist_rounded, Tone.green,
                        size: 36, iconSize: 20, radius: 10),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(t.activeTreatments,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted)),
                    ),
                  ],
                ),
                for (final p in plans)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => openTreatmentPlan(context, p.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FutureBuilder(
                            future: diseases.byLabel(p.label),
                            builder: (context, info) => Text(
                              info.data?.name.of(lang) ?? p.label,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 6),
                          PlanProgress(plan: p),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
