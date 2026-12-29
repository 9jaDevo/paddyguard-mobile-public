import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../data/disease_repository.dart';
import '../data/treatment_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/disease_info.dart';
import '../models/treatment_plan.dart';
import '../widgets/listen_button.dart';
import '../widgets/ui.dart';

/// Text of one step, built from the advice in the app language.
String treatmentStepText(AppLocalizations t, TreatmentStep s,
    DiseaseInfo? info, String lang) {
  String item(List<String> list) =>
      s.index < list.length ? list[s.index] : '';
  return switch (s.kind) {
    StepKind.todo => item(info?.treatment.of(lang) ?? const []),
    StepKind.chemical =>
      t.stepChemical(item(info?.chemical.of(lang) ?? const [])),
    StepKind.recheck => t.stepRecheck,
    StepKind.finalCheck => t.stepFinal,
  };
}

/// Checklist and progress for one treatment plan.
class TreatmentPlanScreen extends StatelessWidget {
  final int planId;

  const TreatmentPlanScreen({super.key, required this.planId});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final repo = context.watch<TreatmentRepository>();

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.treatmentPlan,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: FutureBuilder(
                  future: repo.byId(planId),
                  builder: (context, snap) {
                    final plan = snap.data;
                    if (plan == null) {
                      return snap.connectionState == ConnectionState.done
                          ? Center(child: Text(t.errorGeneric))
                          : const Center(child: CircularProgressIndicator());
                    }
                    return FutureBuilder(
                      future: context
                          .read<DiseaseRepository>()
                          .byLabel(plan.label),
                      builder: (context, info) =>
                          _PlanBody(plan: plan, info: info.data),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanBody extends StatelessWidget {
  final TreatmentPlan plan;
  final DiseaseInfo? info;

  const _PlanBody({required this.plan, required this.info});

  Future<void> _stop(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final repo = context.read<TreatmentRepository>();
    if (plan.allDone) {
      await repo.end(plan);
      return;
    }
    final ok = await showPgConfirm(
      context,
      icon: Icons.stop_circle_outlined,
      title: t.stopPlan,
      body: t.stopPlanBody,
      cancel: t.cancel,
      confirm: t.stopPlan,
    );
    if (ok) await repo.end(plan);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat.MMMd(lang);
    final today = DateUtils.dateOnly(DateTime.now());
    final name = info?.name.of(lang) ?? plan.label;
    final days = {for (final s in plan.steps) s.day}.toList()..sort();
    final openLines = [
      for (final s in plan.steps)
        if (!s.done) treatmentStepText(t, s, info, lang),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(name,
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w700)),
                  ),
                  if (!plan.active)
                    StatusChip(t.planFinished, icon: Icons.check_rounded),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: plan.progress,
                  minHeight: 10,
                  backgroundColor: AppColors.track,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plan.allDone
                          ? t.allStepsDone
                          : t.stepsDone(plan.doneCount, plan.steps.length),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted),
                    ),
                  ),
                  if (openLines.isNotEmpty)
                    ListenButton(
                        speechKey: 'plan/${plan.id}',
                        lines: [name, ...openLines]),
                ],
              ),
            ],
          ),
        ),
        for (final day in days) ...[
          const SizedBox(height: 16),
          Builder(builder: (context) {
            final date = plan.startedOn.add(Duration(days: day));
            final isToday = DateUtils.isSameDay(date, today);
            final label = isToday
                ? '${t.today} · ${fmt.format(date)}'
                : t.treatmentDayLabel(day, fmt.format(date));
            final due = !date.isAfter(today) &&
                plan.active &&
                plan.steps.any((s) => s.day == day && !s.done);
            return Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                if (due) StatusChip(t.due, tone: Tone.gold),
              ],
            );
          }),
          const SizedBox(height: 8),
          for (final s in plan.steps.where((s) => s.day == day)) ...[
            _StepTile(
              text: treatmentStepText(t, s, info, lang),
              done: s.done,
              enabled: plan.active,
              onChanged: (v) =>
                  context.read<TreatmentRepository>().setDone(s, v),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (plan.active) ...[
          const SizedBox(height: 16),
          PgButton(
            plan.allDone ? t.finishPlan : t.stopPlan,
            kind: plan.allDone ? BtnKind.primary : BtnKind.light,
            icon: plan.allDone ? Icons.check_rounded : Icons.stop_rounded,
            onPressed: () => _stop(context),
          ),
        ],
        if (info != null && !info!.verified) ...[
          const SizedBox(height: 12),
          Text(t.contentNotVerified,
              style: TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ],
    );
  }
}

class _StepTile extends StatelessWidget {
  final String text;
  final bool done;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _StepTile({
    required this.text,
    required this.done,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => PgCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        color: done ? AppColors.primarySoft : null,
        onTap: enabled ? () => onChanged(!done) : null,
        child: Row(
          children: [
            Checkbox(
              value: done,
              onChanged: enabled ? (v) => onChanged(v ?? false) : null,
              activeColor: AppColors.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: done ? AppColors.muted : AppColors.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
