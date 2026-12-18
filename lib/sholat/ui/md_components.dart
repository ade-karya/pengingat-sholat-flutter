import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Palet My Diary (biru, putih, abu lembut) dengan aksen tambahan untuk
/// konten shalat. Semua teks tetap kontras di atas permukaannya.
class MdColors {
  MdColors._();

  static const Color blue = Color(0xFF2633C5);
  static const Color blueDark = Color(0xFF1B248F);
  static const Color blueDeep = Color(0xFF111761);
  static const Color blueSoft = Color(0xFFE7E9FB);
  static const Color green = Color(0xFF168447);
  static const Color greenSoft = Color(0xFFDCF5E4);
  static const Color gold = Color(0xFFF5B301);
  static const Color goldSoft = Color(0xFFFFF1C2);
  static const Color orange = Color(0xFFF97316);
  static const Color orangeSoft = Color(0xFFFFE8D8);
  static const Color coral = Color(0xFFFF6B5E);
  static const Color coralSoft = Color(0xFFFFE4DF);
  static const Color lavender = Color(0xFF7C6AE8);
  static const Color lavenderSoft = Color(0xFFECE8FF);
  static const Color teal = Color(0xFF1F8A8A);
  static const Color tealSoft = Color(0xFFDDF3F3);
  static const Color ink = Color(0xFF17262A);
  static const Color muted = Color(0xFF4A6572);
  static const Color line = Color(0xFFE0E4F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF4F6FB);
  static const Color background = Color(0xFFF2F3F8);
}

class MdText {
  MdText._();

  static const String font = 'Roboto';

  static const TextStyle display = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w900,
    fontSize: 27,
    height: 1.1,
    letterSpacing: -0.6,
    color: MdColors.ink,
  );
  static const TextStyle headline = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 21,
    height: 1.2,
    letterSpacing: -0.3,
    color: MdColors.ink,
  );
  static const TextStyle title = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 16,
    height: 1.25,
    color: MdColors.ink,
  );
  static const TextStyle subtitle = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w700,
    fontSize: 13.5,
    height: 1.3,
    color: MdColors.ink,
  );
  static const TextStyle body = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w400,
    fontSize: 13.5,
    height: 1.45,
    color: MdColors.ink,
  );
  static const TextStyle small = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w400,
    fontSize: 12,
    height: 1.4,
    color: MdColors.muted,
  );
  static const TextStyle label = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 11,
    height: 1.25,
    letterSpacing: 0.4,
    color: MdColors.muted,
  );
  static const TextStyle tiny = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w700,
    fontSize: 10,
    height: 1.2,
    letterSpacing: 0.3,
    color: MdColors.muted,
  );
  static const TextStyle mono = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    fontSize: 13,
    height: 1.2,
    letterSpacing: 0.2,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
    color: MdColors.ink,
  );
}

/// Kartu tebal khas My Diary: putih, sudut membulat, bayangan lembut.
class MdCard extends StatelessWidget {
  const MdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color = MdColors.surface,
    this.radius = 20,
    this.shadow = true,
    this.onTap,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color color;
  final double radius;
  final bool shadow;
  final VoidCallback? onTap;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: border,
      boxShadow: shadow
          ? <BoxShadow>[
              BoxShadow(
                color: MdColors.blueDeep.withValues(alpha: 0.07),
                offset: const Offset(0, 7),
                blurRadius: 18,
              ),
            ]
          : null,
    );
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: decoration,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                splashColor: MdColors.blue.withValues(alpha: 0.06),
                highlightColor: Colors.transparent,
                onTap: onTap,
                child: content,
              ),
            ),
    );
  }
}

class MdSectionHeader extends StatelessWidget {
  const MdSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: MdText.title),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: MdText.small),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class MdPageHeader extends StatelessWidget {
  const MdPageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(child: Text(eyebrow.toUpperCase(), style: MdText.label)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 6),
          Text(title, style: MdText.display),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(subtitle!, style: MdText.body.copyWith(color: MdColors.muted)),
          ],
        ],
      ),
    );
  }
}

class MdPill extends StatelessWidget {
  const MdPill(
    this.text, {
    super.key,
    this.icon,
    this.container = MdColors.blueSoft,
    this.contentColor = MdColors.blue,
    this.onTap,
    this.border,
  });

  final String text;
  final IconData? icon;
  final Color container;
  final Color contentColor;
  final VoidCallback? onTap;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: contentColor),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: MdText.label.copyWith(
              color: contentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    return Material(
      color: container,
      shape: StadiumBorder(
        side: border == null ? BorderSide.none : border!.top,
      ),
      child: onTap == null
          ? child
          : InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: child,
            ),
    );
  }
}

class MdTag extends StatelessWidget {
  const MdTag(
    this.text, {
    super.key,
    required this.container,
    required this.contentColor,
  });

  final String text;
  final Color container;
  final Color contentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text.toUpperCase(),
        style: MdText.tiny.copyWith(color: contentColor),
      ),
    );
  }
}

class MdIconBadge extends StatelessWidget {
  const MdIconBadge({
    super.key,
    required this.icon,
    this.size = 40,
    this.container = MdColors.blueSoft,
    this.color = MdColors.blue,
  });

  final IconData icon;
  final double size;
  final Color container;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: container,
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.12), width: 1.5),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }
}

class MdButton extends StatelessWidget {
  const MdButton({
    super.key,
    required this.text,
    required this.onTap,
    this.icon,
    this.color = MdColors.blue,
    this.contentColor = Colors.white,
    this.enabled = true,
    this.height = 52,
  });

  final String text;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;
  final Color contentColor;
  final bool enabled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            top: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: enabled
                    ? color.withValues(alpha: 0.45)
                    : MdColors.line,
                borderRadius: radius,
              ),
            ),
          ),
          Material(
            color: enabled ? color : MdColors.surfaceVariant,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: enabled ? onTap : null,
              child: SizedBox(
                height: height,
                width: double.infinity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(
                        icon,
                        size: 19,
                        color: enabled ? contentColor : MdColors.muted,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: MdText.font,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: enabled ? contentColor : MdColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MdProgressRing extends StatelessWidget {
  const MdProgressRing({
    super.key,
    required this.progress,
    this.size = 58,
    this.strokeWidth = 7,
    this.color = MdColors.blue,
    this.trackColor = MdColors.blueSoft,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(
            progress: value,
            strokeWidth: strokeWidth,
            color: color,
            trackColor: trackColor,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, track);
    if (progress > 0) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

class MdInfoNote extends StatelessWidget {
  const MdInfoNote(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: MdColors.surfaceVariant,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: MdColors.line, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: MdColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: MdText.small,
            ),
          ),
        ],
      ),
    );
  }
}

class MdDivider extends StatelessWidget {
  const MdDivider({super.key, this.height = 20});

  final double height;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: height / 2),
        child: const Divider(height: 1, thickness: 1, color: MdColors.line),
      );
}

class MdSwitchRow extends StatelessWidget {
  const MdSwitchRow({
    super.key,
    required this.title,
    required this.checked,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool checked;
  final ValueChanged<bool> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            MdIconBadge(
              icon: icon!,
              size: 36,
              container: checked ? MdColors.blueSoft : MdColors.surfaceVariant,
              color: checked ? MdColors.blue : MdColors.muted,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: MdText.subtitle),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: 1),
                  Text(subtitle!, style: MdText.small),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: checked,
            onChanged: onChanged,
            activeThumbColor: MdColors.blue,
          ),
        ],
      ),
    );
  }
}

class MdChoiceChip extends StatelessWidget {
  const MdChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? MdColors.blue : MdColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? MdColors.blue : MdColors.line,
          width: 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Text(
            label,
            maxLines: 1,
            style: MdText.label.copyWith(
              color: selected ? Colors.white : MdColors.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class MdArabicText extends StatelessWidget {
  const MdArabicText(this.text, {super.key, this.fontSize = 21});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Text(
        text,
        textAlign: TextAlign.end,
        style: TextStyle(
          fontFamily: 'serif',
          fontWeight: FontWeight.w500,
          fontSize: fontSize,
          height: 1.8,
          color: MdColors.ink,
        ),
      ),
    );
  }
}

class MdQuoteBlock extends StatelessWidget {
  const MdQuoteBlock(this.text, {super.key, this.italic = true});

  final String text;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MdColors.surfaceVariant,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: MdColors.line, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 4,
            height: 20,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: MdColors.blue.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '“$text”',
              style: MdText.body.copyWith(
                color: MdColors.muted,
                fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MdExpandChevron extends StatelessWidget {
  const MdExpandChevron({super.key, required this.expanded, this.size = 22});

  final bool expanded;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: expanded ? 0.5 : 0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: Icon(
        Icons.keyboard_arrow_down,
        size: size,
        color: MdColors.blue,
      ),
    );
  }
}

class MdStatCard extends StatelessWidget {
  const MdStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = MdColors.blue,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MdCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          MdIconBadge(
            icon: icon,
            size: 36,
            container: color.withValues(alpha: 0.12),
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MdText.tiny,
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MdText.title.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MdEmptyState extends StatelessWidget {
  const MdEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 46, color: MdColors.muted),
          const SizedBox(height: 10),
          Text(title, style: MdText.title),
          if (message != null) ...<Widget>[
            const SizedBox(height: 3),
            Text(message!, textAlign: TextAlign.center, style: MdText.small),
          ],
        ],
      ),
    );
  }
}

/// Ledakan kecil saat misi harian selesai. Ringan, satu kali, tanpa aset.
class MdConfetti extends StatefulWidget {
  const MdConfetti({super.key, required this.trigger});

  final int trigger;

  @override
  State<MdConfetti> createState() => _MdConfettiState();
}

class _MdConfettiState extends State<MdConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.trigger > 0) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(MdConfetti oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_controller.value),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress);

  final double progress;

  static const List<Color> _colors = <Color>[
    MdColors.blue,
    MdColors.green,
    MdColors.gold,
    MdColors.coral,
    MdColors.lavender,
    MdColors.teal,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress;
    if (p <= 0 || p >= 1) return;
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final paint = Paint();
    for (var i = 0; i < 22; i++) {
      final angle = (i * 360 / 22 + 11) * math.pi / 180;
      final spread = size.shortestSide * (0.10 + 0.42 * p);
      final x = center.dx + math.cos(angle) * spread;
      final y = center.dy + math.sin(angle) * spread + p * p * 54;
      paint.color = _colors[i % _colors.length].withValues(alpha: 1 - p);
      canvas.drawCircle(Offset(x, y), 4.2 - p * 1.8, paint);
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
