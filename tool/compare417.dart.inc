// This file is appended only in the emulator's disposable checkout.
// The workflow extracts _OriginalActionButton from the unmodified base.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTranslation.init();
  appdata.settings['language'] = 'zh-CN';
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(body: SafeArea(child: _LayoutProbe())),
  ));
}

class _LayoutProbe extends StatefulWidget {
  const _LayoutProbe();
  @override
  State<_LayoutProbe> createState() => _LayoutProbeState();
}

class _LayoutProbeState extends State<_LayoutProbe> {
  final measure = GlobalKey();
  final markers = List.generate(8, (_) => GlobalKey());
  final values = [-1, 9, 10, 99, 100];
  double? width;
  int step = 0;

  List<Widget> buttons(bool fixed, int pct) => [
    for (var i = 0; i < 2; i++)
      SizedBox(
        key: width == null ? null : markers[(fixed ? 6 : 4) + i],
        child: fixed
            ? _ActionButton(
                icon: Icon(i == 0 ? Icons.bookmark_border_rounded : Icons.schedule_rounded),
                text: (i == 0 ? 'Favorite' : 'Read Later').tl,
                onPressed: () {},
              )
            : _OriginalActionButton(
                icon: Icon(i == 0 ? Icons.bookmark_border_rounded : Icons.schedule_rounded),
                text: (i == 0 ? 'Favorite' : 'Read Later').tl,
                onPressed: () {},
              ),
      ),
    if (fixed)
      SizedBox(
        key: markers[2],
        child: ComicPreTranslationButton(
          running: pct >= 0,
          progress: pct < 0 ? null : pct / 100,
          onPressed: () {},
          onLongPressed: () {},
        ),
      )
    else
      SizedBox(
        key: width == null ? null : markers[0],
        child: _OriginalActionButton(
          icon: const Icon(Icons.translate_rounded),
          isActive: pct >= 0,
          text: pct < 0 ? 'Pre-translate'.tl : '${'Translating'.tl} $pct%',
          onPressed: () {},
        ),
      ),
  ];

  List<Widget> section(bool fixed) => [
    Text(fixed ? '修复后' : '修复前', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 12),
    DecoratedBox(
      decoration: BoxDecoration(border: Border.all(color: Colors.black12)),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: buttons(fixed, values[step])),
            const SizedBox(height: 12),
            Container(
              key: markers[fixed ? 3 : 1],
              color: const Color(0xFFEFF2F5),
              padding: const EdgeInsets.all(10),
              width: double.infinity,
              child: const Text('阅读记录'),
            ),
          ],
        ),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    if (viewport.width < 390 || viewport.height < 660) {
      return const SizedBox.shrink();
    }
    if (width == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || width != null) return;
        final measured = measure.currentContext?.size?.width ?? 0;
        if (measured > 200 && measured < viewport.width) {
          setState(() => width = measured + 0.5);
        } else {
          print('Measurement not ready: $measured / $viewport');
          setState(() {});
        }
      });
      final row = buttons(false, 9);
      return Center(child: Row(
        key: measure,
        mainAxisSize: MainAxisSize.min,
        children: [row[0], const SizedBox(width: 8), row[1], const SizedBox(width: 8), row[2]],
      ));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || markers.any((key) => key.currentContext == null)) return;
      final points = markers.map((key) {
        final box = key.currentContext!.findRenderObject()! as RenderBox;
        final origin = box.localToGlobal(Offset.zero);
        return [origin.dx, origin.dy, box.size.width, box.size.height];
      }).toList();
      if (points.every((p) => p[2] > 50 && p[3] > 10)) {
        print('PROBE417 ${values[step]} $width $points');
      }
    });
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => step = (step + 1) % values.length),
      child: Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chinese and Latin titles have different line metrics. Keep the
          // test header independent of the action rows under observation.
          SizedBox(
            width: width,
            height: 42,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                values[step] < 0
                    ? 'VeneraX   /   #417     ·     待机'
                    : 'VeneraX   /   #417     ·     ${values[step]}%',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          const SizedBox(height: 26),
          SizedBox(height: 215, child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: section(false))),
          SizedBox(height: 215, child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: section(true))),
          SizedBox(
            width: width,
            height: 52,
            child: FilledButton(
              onPressed: () => setState(() => step = (step + 1) % values.length),
              child: const Text('下一组'),
            ),
          ),
        ],
      )),
    );
  }
}
