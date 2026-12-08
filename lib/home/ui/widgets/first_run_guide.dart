import 'package:flutter/material.dart';

import '../../../constants/constants.dart';

class _GuideStep {
  final String? target;
  final IconData icon;
  final String title;
  final String body;

  const _GuideStep({
    this.target,
    required this.icon,
    required this.title,
    required this.body,
  });
}

class FirstRunGuide extends StatefulWidget {
  final Map<String, GlobalKey> targets;
  final String userName;
  final VoidCallback onFinished;

  const FirstRunGuide({
    super.key,
    required this.targets,
    required this.userName,
    required this.onFinished,
  });

  @override
  State<FirstRunGuide> createState() => _FirstRunGuideState();
}

class _FirstRunGuideState extends State<FirstRunGuide> {
  int _step = 0;
  bool _ready = false;

  List<_GuideStep> get _steps => [
    _GuideStep(
      icon: Icons.waving_hand_rounded,
      title: widget.userName.isEmpty
          ? 'Welcome!'
          : 'Welcome, ${widget.userName}!',
      body:
          'This is your expense diary. Here is a quick tour of where to start.',
    ),
    const _GuideStep(
      target: 'accounts',
      icon: Icons.account_balance_wallet_outlined,
      title: '1. Add your accounts',
      body:
          'Start here. Add the cash, bank or wallet accounts you use. Deposits, '
          'transfers and reports need at least one account.',
    ),
    const _GuideStep(
      target: 'add_expense',
      icon: Icons.add_circle_outline,
      title: '2. Record expenses',
      body:
          'Tap here to log daily spending and pick a category like Food, Bills '
          'or Room Renovation.',
    ),
    const _GuideStep(
      target: 'expenses',
      icon: Icons.receipt_long_outlined,
      title: '3. See your history',
      body:
          'All saved expenses appear here. Statements and Analytics turn them '
          'into monthly reports and charts.',
    ),
    const _GuideStep(
      icon: Icons.check_circle_outline,
      title: "You're all set",
      body:
          'One last tip: use Backup on the home screen so your diary is saved '
          'to the cloud and moves with you to a new phone.',
    ),
  ];

  bool get _isLast => _step == _steps.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  Rect? _targetRect(_GuideStep step, BuildContext overlayContext) {
    if (step.target == null) return null;
    final key = widget.targets[step.target];
    final keyContext = key?.currentContext;
    final overlayBox = overlayContext.findRenderObject();
    if (keyContext == null || overlayBox is! RenderBox) return null;
    final box = keyContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    // Painted coordinates are local to this overlay, not the screen.
    final topLeft = overlayBox.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  void _next() {
    if (_isLast) {
      widget.onFinished();
      return;
    }
    setState(() => _step++);
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_step];

    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hole = _ready ? _targetRect(step, context) : null;
          final screenHeight = constraints.maxHeight;
          const gap = 18.0;
          const estimatedCardHeight = 260.0;

          Widget? positionedCard;
          if (hole != null) {
            if (screenHeight - hole.bottom >
                estimatedCardHeight + gap + 24) {
              positionedCard = Positioned(
                left: 20,
                right: 20,
                top: hole.bottom + gap,
                child: Center(child: _card(step)),
              );
            } else if (hole.top > estimatedCardHeight + gap + 80) {
              positionedCard = Positioned(
                left: 20,
                right: 20,
                bottom: screenHeight - hole.top + gap,
                child: Center(child: _card(step)),
              );
            } else {
              positionedCard = Positioned(
                left: 20,
                right: 20,
                bottom: 24,
                child: Center(child: _card(step)),
              );
            }
          }

          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(
                    painter: _CutoutPainter(hole),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              if (positionedCard != null)
                positionedCard
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _card(step),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _card(_GuideStep step) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, color: primaryColor, size: 21),
              ),
              const Spacer(),
              Text(
                '${_step + 1} of ${_steps.length}',
                style: TextStyle(
                  color: grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            step.title,
            style: TextStyle(
              color: primaryColor,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            step.body,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_steps.length, (index) {
              final active = index == _step;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 5),
                width: active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? primaryColor : grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!_isLast)
                TextButton(
                  onPressed: widget.onFinished,
                  child: Text(
                    'Skip',
                    style: TextStyle(
                      color: grey,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              ElevatedButton(
                onPressed: _next,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _isLast ? 'Start' : 'Next',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CutoutPainter extends CustomPainter {
  final Rect? hole;

  const _CutoutPainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = Path()..addRect(Offset.zero & size);
    var path = overlay;
    RRect? highlight;

    if (hole != null) {
      highlight = RRect.fromRectAndRadius(
        hole!.inflate(10),
        const Radius.circular(22),
      );
      path = Path.combine(
        PathOperation.difference,
        overlay,
        Path()..addRRect(highlight),
      );
    }

    canvas.drawPath(path, Paint()..color = const Color(0xE0000000));

    if (highlight != null) {
      canvas.drawRRect(
        highlight,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_CutoutPainter oldDelegate) => oldDelegate.hole != hole;
}
