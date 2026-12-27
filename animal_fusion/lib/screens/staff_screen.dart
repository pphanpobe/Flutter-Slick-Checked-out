import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../zoo/park.dart';
import '../zoo/pix_cache.dart';
import '../zoo/pixel_ui.dart';
import '../zoo/scenery.dart';
import '../zoo/staff.dart';
import '../zoo/walker.dart';
import '../zoo/zoo.dart';
import 'plot_view.dart';

/// Who works at the zoo, and who else could.
class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key, required this.park, required this.onVisit});

  final Park park;

  /// Shows the zone that is chosen in the park.
  final VoidCallback onVisit;

  @override
  Widget build(BuildContext context) {
    final zoo = park.zoo, text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: zoo,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [Text('พนักงาน', style: text.headlineSmall), CoinCount(zoo.coins, size: 20)],
          ),
          Text(
              zoo.staff.isEmpty
                  ? 'ยังไม่มีพนักงาน จ้างคนมาเก็บขยะและขายของได้เลย'
                  : 'มี ${zoo.staff.length} คน จ่ายค่าจ้างวันละ ${withCommas(zoo.wageBill)} เหรียญ ตอนเปิดวันใหม่',
              style: text.bodyMedium),
          const SizedBox(height: 6),
          for (final person in zoo.staff)
            StaffRow(park, person, onVisit: () {
              park.shown.value = park.team.whereIs(person) ?? park.shown.value;
              onVisit();
            }),
          const Heading('จ้างเพิ่ม', 'จ่ายค่าจ้างของวันนี้เลย'),
          for (final job in Job.values) Padding(padding: const EdgeInsets.only(bottom: 6), child: HireRow(zoo, job)),
        ],
      ),
    );
  }
}

/// Somebody in uniform.
class Portrait extends StatelessWidget {
  const Portrait(this.look, {super.key, this.scale = 3});

  final VisitorLook look;
  final double scale;

  @override
  Widget build(BuildContext context) => PixImage(13, look.child ? 17 : 18,
      () => PixCache.instance.image((look, 'portrait'), () => paintVisitor(look, Facing.front, 0)), scale: scale);
}

/// One employee, with what they are up to.
class StaffRow extends StatelessWidget {
  const StaffRow(this.park, this.person, {super.key, this.onVisit});

  final Park park;
  final Employee person;

  /// Goes to where they are.
  final VoidCallback? onVisit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, zoo = park.zoo, visit = park.team.whereIs(person) == null ? null : onVisit;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: PixelBox(
        color: person.paid ? paper : const Color(0xFFE9E2EC),
        onTap: () => showStaffCard(context, park, person, onVisit: visit),
        child: Row(
          children: [
            Portrait(person.look, scale: 2.6),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(TextSpan(text: person.name, style: text.titleMedium, children: [
                    TextSpan(text: '  ${person.job.label}', style: text.bodySmall!.copyWith(color: quiet)),
                  ])),
                  Text(park.team.doing(person),
                      style: person.paid
                          ? text.bodySmall
                          : text.bodySmall!.copyWith(color: redInk, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (person.paid) Text('${person.job.wage}/วัน', style: text.titleMedium) else _PayButton(zoo, person),
          ],
        ),
      ),
    );
  }
}

class _PayButton extends StatelessWidget {
  const _PayButton(this.zoo, this.person);

  final Zoo zoo;
  final Employee person;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(56, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
        onPressed: () {
          if (!zoo.payWage(person)) say(context, 'เหรียญไม่พอ ต้องมี ${person.job.wage} เหรียญ');
        },
        child: Text('จ่าย ${person.job.wage}'),
      );
}

/// A job that somebody can be hired for.
class HireRow extends StatelessWidget {
  const HireRow(this.zoo, this.job, {super.key});

  final Zoo zoo;
  final Job job;

  static final _models = {for (final j in Job.values) j: VisitorLook.decode(j, [j.index, j.index * 2, j.index, j.index % 2])};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, obstacle = zoo.hiringObstacle(job);
    void hire() {
      final person = zoo.hire(job);
      if (person != null) say(context, '${person.name}มาเป็น${job.label}แล้ว');
    }

    return PixelBox(
      child: Row(
        children: [
          Opacity(opacity: obstacle == null ? 1 : .55, child: Portrait(_models[job]!, scale: 2.6)),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(TextSpan(text: job.label, style: text.titleMedium, children: [
              TextSpan(
                  text: '\n${obstacle ?? job.about}',
                  style: text.bodySmall!.copyWith(color: obstacle == null ? quiet : redInk)),
            ])),
          ),
          const SizedBox(width: 8),
          Semantics(
            container: true,
            label: 'จ้าง${job.label} วันละ ${job.wage} เหรียญ',
            button: true,
            enabled: obstacle == null,
            onTap: obstacle == null ? hire : null,
            excludeSemantics: true,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(72, 48), padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
              onPressed: obstacle == null ? hire : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('จ้าง', style: TextStyle(fontSize: 15, height: 1.3)),
                  Text('${job.wage}/วัน', style: const TextStyle(fontSize: 12, height: 1.3)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What there is to know about [person], with a way to let them go.
Future<void> showStaffCard(BuildContext context, Park park, Employee person, {VoidCallback? onVisit}) => showDialog<void>(
      context: context,
      builder: (context) {
        final text = Theme.of(context).textTheme, job = person.job, done = withCommas(person.done);
        return Dialog(
          insetPadding: const EdgeInsets.all(18),
          backgroundColor: paper,
          shape: goldFrame,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Portrait(person.look, scale: 4),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(person.name, style: text.headlineSmall),
                            Text(job.label, style: text.bodyMedium!.copyWith(color: quiet)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(park.team.doing(person), style: text.titleMedium),
                  Text(
                      job.shop == null
                          ? 'วันนี้เก็บขยะและล้างห้องน้ำ $done ครั้ง'
                          : 'วันนี้ขายได้ $done คน ได้เงิน ${withCommas(person.takings)} เหรียญ',
                      style: text.bodyMedium),
                  Text('ค่าจ้างวันละ ${job.wage} เหรียญ', style: text.bodyMedium),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            if (!await confirm(context, 'เลิกจ้าง${person.name}ไหม', 'ค่าจ้างของวันนี้ไม่ได้คืน', 'เลิกจ้าง')) return;
                            park.zoo.dismiss(person);
                            if (context.mounted) Navigator.pop(context);
                          },
                          child: const Text('เลิกจ้าง', textAlign: TextAlign.center),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(context);
                            onVisit?.call();
                          },
                          child: Text(onVisit == null ? 'ปิด' : 'ไปหา'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

/// Asks before something that cannot be undone.
Future<bool> confirm(BuildContext context, String question, String detail, String yes) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: paper,
        shape: goldFrame,
        title: Text(question, style: Theme.of(context).textTheme.titleMedium),
        content: Text(detail, style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('ไม่')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;
