/// Kinds of step in a treatment plan. The text is not stored: it is built
/// from the disease advice and the app language when shown, so switching
/// language also changes the plan.
enum StepKind {
  /// "What to do now" item [TreatmentStep.index] from diseases.json.
  todo,

  /// Chemical control item [TreatmentStep.index], only if still spreading.
  chemical,

  /// Day 7: check the field again and scan a leaf.
  recheck,

  /// Day 14: final check; contact the Agrarian Service Centre if needed.
  finalCheck,
}

class TreatmentStep {
  final int id;
  final int planId;

  /// Days after the plan started (0 = the day of the scan).
  final int day;
  final StepKind kind;
  final int index;
  final bool done;
  final DateTime? doneAt;

  const TreatmentStep({
    required this.id,
    required this.planId,
    required this.day,
    required this.kind,
    required this.index,
    required this.done,
    required this.doneAt,
  });

  factory TreatmentStep.fromMap(Map<String, Object?> m) => TreatmentStep(
        id: m['id'] as int,
        planId: m['plan_id'] as int,
        day: m['day'] as int,
        kind: StepKind.values.byName(m['kind'] as String),
        index: m['idx'] as int,
        done: (m['done'] as int) == 1,
        doneAt: m['done_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(m['done_at'] as int),
      );
}

/// A treatment started from a diagnosis: a checklist spread over two weeks.
class TreatmentPlan {
  final int id;

  /// The saved check (scan) the plan was started from.
  final int checkId;

  /// Model label, e.g. "rice_blast".
  final String label;
  final DateTime startedOn;
  final DateTime? endedAt;
  final List<TreatmentStep> steps;

  const TreatmentPlan({
    required this.id,
    required this.checkId,
    required this.label,
    required this.startedOn,
    required this.endedAt,
    required this.steps,
  });

  bool get active => endedAt == null;
  int get doneCount => steps.where((s) => s.done).length;
  bool get allDone => steps.isNotEmpty && doneCount == steps.length;
  double get progress => steps.isEmpty ? 0 : doneCount / steps.length;

  /// First step not yet done (by day), or null.
  TreatmentStep? get nextStep {
    final open = steps.where((s) => !s.done).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    return open.isEmpty ? null : open.first;
  }

  DateTime dateOf(TreatmentStep s) => startedOn.add(Duration(days: s.day));
}
