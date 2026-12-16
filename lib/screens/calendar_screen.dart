import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/section_card.dart';
import 'day_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month, 1);
  }

  void _shift(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta, 1));

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final first = _month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final lead = first.weekday - 1;
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    final todayKey = dateKey(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: const Text('Takvim')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Text('${trMonths[_month.month - 1]} ${_month.year}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: trWeekdaysShort
                  .map((e) => Expanded(child: Center(child: Text(e, style: Theme.of(context).textTheme.labelMedium))))
                  .toList(),
            ),
            const SizedBox(height: 6),
            for (var r = 0; r < rows; r++)
              Row(
                children: List.generate(7, (c) {
                  final dayNum = r * 7 + c - lead + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) return const Expanded(child: SizedBox(height: 52));
                  final d = DateTime(first.year, first.month, dayNum);
                  final k = app.dayKind(d);
                  final color = AppColors.forKind(k);
                  final filled = k != DayKind.planned && k != DayKind.rest;
                  final isToday = dateKey(d) == todayKey;
                  final hasSwimToo = k != DayKind.swim && app.logsOn(d).any((l) => l.isSwim);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => DayDetailScreen(date: d))),
                      child: Container(
                        height: 48,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: filled ? color : color.withOpacity(k == DayKind.rest ? 0.08 : 0.0),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isToday ? Theme.of(context).colorScheme.onSurface : color.withOpacity(0.6),
                              width: isToday ? 2.5 : 1),
                        ),
                        child: Stack(alignment: Alignment.center, children: [
                          Text('$dayNum',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: filled ? Colors.white : Theme.of(context).colorScheme.onSurface)),
                          if (hasSwimToo)
                            const Positioned(
                              right: 4,
                              top: 4,
                              child: CircleAvatar(radius: 4, backgroundColor: AppColors.swim),
                            ),
                        ]),
                      ),
                    ),
                  );
                }),
              ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Renkler',
              child: Wrap(
                spacing: 14,
                runSpacing: 8,
                children: DayKind.values
                    .map((k) => Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: (k == DayKind.planned || k == DayKind.rest) ? Colors.transparent : AppColors.forKind(k),
                              border: Border.all(color: AppColors.forKind(k), width: 1.5),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(AppColors.labelForKind(k)),
                        ]))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
