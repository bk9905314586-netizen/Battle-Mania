import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/constants.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

/* ------------------------------------------------------------------ */
/* Formatting helpers                                                  */
/* ------------------------------------------------------------------ */
String fmtCoins(dynamic v) => NumberFormat('#,##0.##').format(toD(v));
DateTime? parseDt(dynamic v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
String fmtDate(dynamic v) {
  final d = parseDt(v);
  return d == null ? '-' : DateFormat('dd MMM yyyy').format(d);
}

String fmtTime(dynamic v) {
  final d = parseDt(v);
  return d == null ? '-' : DateFormat('hh:mm a').format(d);
}

String fmtDateTime(dynamic v) {
  final d = parseDt(v);
  return d == null ? '-' : DateFormat('dd MMM yyyy, hh:mm a').format(d);
}

void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFF5A1B1B) : AppColors.card,
    ));
}

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    );

Route<T> slideRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: FadeTransition(opacity: anim, child: child),
      ),
    );

/// Shows the BATTLE MANIA rotating-logo loader while [task] runs. One loader for the whole app.
Future<T> withLoader<T>(BuildContext context, Future<T> Function() task) async {
  final nav = Navigator.of(context, rootNavigator: true);
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withOpacity(0.82),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, __, ___) => PopScope(
      canPop: false,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const RotatingLogo(size: 84),
          const SizedBox(height: 18),
          Material(
            color: Colors.transparent,
            child: Text(L.t('please_wait'), style: const TextStyle(color: AppColors.textDim, fontSize: 13, letterSpacing: 1)),
          ),
        ]),
      ),
    ),
  );
  try {
    return await task();
  } finally {
    nav.pop();
  }
}

/* ------------------------------------------------------------------ */
/* Logo + loader                                                       */
/* ------------------------------------------------------------------ */
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    final url = AppConfig.logoUrl;
    final fallback = Icon(Icons.sports_esports_rounded, size: size * 0.5, color: Colors.white);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: url == null ? AppColors.grad : null,
        boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.55), blurRadius: size * 0.4, spreadRadius: size * 0.02)],
      ),
      child: url == null
          ? fallback
          : ClipOval(
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(decoration: const BoxDecoration(gradient: AppColors.grad), child: fallback),
              ),
            ),
    );
  }
}

class RotatingLogo extends StatefulWidget {
  final double size;
  const RotatingLogo({super.key, this.size = 72});
  @override
  State<RotatingLogo> createState() => _RotatingLogoState();
}

class _RotatingLogoState extends State<RotatingLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = widget.size * 1.4;
    return SizedBox(
      width: box,
      height: box,
      child: Stack(alignment: Alignment.center, children: [
        RotationTransition(turns: ReverseAnimation(_c), child: CustomPaint(size: Size.square(box), painter: _RingPainter())),
        RotationTransition(turns: _c, child: BrandLogo(size: widget.size)),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Offset.zero & s;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [Colors.transparent, AppColors.blue, AppColors.purple]).createShader(rect);
    canvas.drawArc(rect.deflate(3), 0, math.pi * 1.6, false, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/* ------------------------------------------------------------------ */
/* Buttons, cards, fields                                              */
/* ------------------------------------------------------------------ */
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Gradient? gradient;
  const GradientButton({super.key, required this.label, this.onPressed, this.icon, this.height = 52, this.gradient});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: gradient ?? AppColors.grad,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.purple.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 8)],
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.5, color: Colors.white)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class OutlineBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  const OutlineBtn({super.key, required this.label, required this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 18),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withOpacity(0.18)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final double radius;
  final bool blur;
  final VoidCallback? onTap;
  final Gradient? gradient;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.radius = 18,
    this.blur = false,
    this.onTap,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    Widget w = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient ??
            LinearGradient(
              colors: [Colors.white.withOpacity(0.08), Colors.white.withOpacity(0.03)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: child,
    );
    if (blur) {
      w = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: w),
      );
    }
    if (onTap != null) w = GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: w);
    return margin == null ? w : Padding(padding: margin!, child: w);
  }
}

class AppField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboard;
  final String? Function(String?)? validator;
  final Widget? suffix;
  final int? maxLength;
  final int maxLines;
  final bool enabled;
  final String? hint;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  const AppField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.obscure = false,
    this.keyboard,
    this.validator,
    this.suffix,
    this.maxLength,
    this.maxLines = 1,
    this.enabled = true,
    this.hint,
    this.formatters,
    this.capitalization = TextCapitalization.none,
  });

  OutlineInputBorder _b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c, width: w));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        validator: validator,
        maxLength: maxLength,
        maxLines: obscure ? 1 : maxLines,
        enabled: enabled,
        inputFormatters: formatters,
        textCapitalization: capitalization,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          prefixIcon: icon == null ? null : Icon(icon, size: 20, color: AppColors.textDim),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white.withOpacity(0.06),
          labelStyle: const TextStyle(color: AppColors.textDim),
          border: _b(Colors.white12),
          enabledBorder: _b(Colors.white12),
          disabledBorder: _b(Colors.white10),
          focusedBorder: _b(AppColors.purple, 1.6),
          errorBorder: _b(AppColors.red),
          focusedErrorBorder: _b(AppColors.red, 1.6),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  static const Map<String, Color> _c = {
    'pending': AppColors.orange,
    'processing': AppColors.blue,
    'approved': AppColors.green,
    'completed': AppColors.green,
    'rejected': AppColors.red,
    'upcoming': AppColors.blue,
    'ongoing': AppColors.orange,
    'cancelled': AppColors.red,
    'result_pending': AppColors.orange,
    'success': AppColors.green,
    'failed': AppColors.red,
    'refunded': AppColors.blue,
    'joined': AppColors.green,
    'open': AppColors.orange,
    'in_progress': AppColors.blue,
    'resolved': AppColors.green,
    'closed': AppColors.textDim,
  };

  @override
  Widget build(BuildContext context) {
    final color = _c[status] ?? AppColors.textDim;
    var label = context.tr('st_$status');
    if (label == 'st_$status') label = status.replaceAll('_', ' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.16), borderRadius: BorderRadius.circular(99)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class CoinText extends StatelessWidget {
  final dynamic value;
  final double size;
  final Color? color;
  const CoinText(this.value, {super.key, this.size = 14, this.color});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.monetization_on_rounded, size: size + 2, color: AppColors.gold),
      const SizedBox(width: 4),
      Text(fmtCoins(value), style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: color ?? Colors.white)),
    ]);
  }
}

class Img extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final double radius;
  final IconData placeholder;
  const Img(this.url, {super.key, this.width, this.height, this.radius = 12, this.placeholder = Icons.image_rounded});

  Widget _ph() => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF241F4A), Color(0xFF10223F)])),
        child: Icon(placeholder, color: Colors.white24),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? _ph()
          : CachedNetworkImage(
              imageUrl: url!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              placeholder: (_, __) => _ph(),
              errorWidget: (_, __, ___) => _ph(),
            ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
      child: Row(children: [
        Container(width: 4, height: 18, decoration: BoxDecoration(gradient: AppColors.grad, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.text, this.icon = Icons.inbox_rounded});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 52, color: Colors.white24),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
        ]),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 52, color: Colors.white30),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
          const SizedBox(height: 14),
          SizedBox(width: 160, child: GradientButton(label: context.tr('retry'), height: 44, onPressed: onRetry, icon: Icons.refresh_rounded)),
        ]),
      ),
    );
  }
}

/// Loads data, shows the rotating-logo loader, an error with Retry, or the content.
class AsyncBody<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final bool compact;
  const AsyncBody({super.key, required this.load, required this.builder, this.compact = false});

  @override
  State<AsyncBody<T>> createState() => AsyncBodyState<T>();
}

class AsyncBodyState<T> extends State<AsyncBody<T>> {
  late Future<T> _f;

  @override
  void initState() {
    super.initState();
    _f = widget.load();
  }

  void reload() {
    setState(() {
      _f = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _f,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(widget.compact ? 24 : 60),
              child: RotatingLogo(size: widget.compact ? 36 : 60),
            ),
          );
        }
        if (s.hasError) {
          final e = s.error;
          return ErrorState(message: e is ApiException ? e.text : L.t('err_generic'), onRetry: reload);
        }
        return widget.builder(c, s.data as T);
      },
    );
  }
}

/// Reusable "label : value" row used in detail cards.
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;
  const InfoRow(this.label, this.value, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: Text(label, style: const TextStyle(color: AppColors.textDim, fontSize: 13))),
        Expanded(flex: 6, child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        if (trailing != null) ...[const SizedBox(width: 6), trailing!],
      ]),
    );
  }
}

void copyText(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  toast(context, L.t('copied'));
}

class SlotsBar extends StatelessWidget {
  final int joined;
  final int max;
  const SlotsBar({super.key, required this.joined, required this.max});

  @override
  Widget build(BuildContext context) {
    final v = max <= 0 ? 0.0 : (joined / max).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: Colors.white12, color: v >= 1 ? AppColors.red : AppColors.blue),
      ),
      const SizedBox(height: 4),
      Text('$joined/$max ${context.tr('joined')}  •  ${(max - joined).clamp(0, 1 << 30)} ${context.tr('slots_left')}',
          style: const TextStyle(color: AppColors.textDim, fontSize: 11)),
    ]);
  }
}

class Avatar extends StatelessWidget {
  final String? url;
  final String name;
  final double radius;
  final Color? ring;
  const Avatar({super.key, this.url, required this.name, this.radius = 22, this.ring});

  @override
  Widget build(BuildContext context) {
    final letter = name.isEmpty ? '?' : name[0].toUpperCase();
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: ring == null ? AppColors.grad : LinearGradient(colors: [ring!, ring!.withOpacity(0.5)])),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.card,
        backgroundImage: url != null ? CachedNetworkImageProvider(url!) : null,
        child: url == null ? Text(letter, style: TextStyle(fontWeight: FontWeight.w800, fontSize: radius * 0.8)) : null,
      ),
    );
  }
}
