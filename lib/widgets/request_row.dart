import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/requests_feed.dart';
import '../utils/theme.dart';
import 'paper.dart';

Color stampToneColor(PaperColors p, StampTone t) => switch (t) {
      StampTone.approve => p.approve,
      StampTone.reject => p.reject,
      StampTone.pending => p.pending,
      StampTone.print => p.print,
      StampTone.faint => p.faint,
      StampTone.muted => p.muted,
    };

/// One request on a ruled sheet: kind label, title, sub line, and either the
/// approver's dotted signature line or the decision stamp.
class RequestRow extends StatelessWidget {
  final RequestItem item;
  final bool last;
  final bool showKind;
  final VoidCallback? onTap;
  const RequestRow(
      {super.key,
      required this.item,
      this.last = false,
      this.showKind = true,
      this.onTap});

  static String kindLabel(AppLocalizations l, RequestKind k) => switch (k) {
        RequestKind.leave => l.t('tc.tLeave'),
        RequestKind.expense => l.t('tc.tExpense'),
        RequestKind.advance => l.t('tc.tAdvance'),
        RequestKind.overtime => l.t('tc.tOvertime'),
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = Paper.of(context);
    final r = item;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: p.rule))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (showKind) PrintLabel(kindLabel(l, r.kind), size: 12),
              Text(r.title,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
              if (r.sub.isNotEmpty)
                Text(r.sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          if (r.pending)
            SignatureLine(name: r.signer!, caption: l.t('tc.awaitingSignature'))
          else if (r.stampLabel != null)
            InkStamp(r.stampLabel!,
                color: stampToneColor(p, r.tone), tilt: inkTilt(r.name, max: 4)),
        ]),
      ),
    );
  }
}
