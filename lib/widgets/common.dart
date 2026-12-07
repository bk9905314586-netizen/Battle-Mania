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

/* ================= formatting ================= */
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
      content: Row(children: [
        Icon(error ? Icons.error_rounded : Icons.check_circle_rounded, color: error ? const Color(0xFFFF8A8A) : const Color(0xFF6EE7A8), size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
    ));
}

void copyText(BuildContext context, String text) {
  Clipboard.setData(ClipboardData(text: text));
  toast(context, L.t('copied'));
}

/* ================= routes ================= */
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    );

Route<T> slideRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.12, 0), end: Offset.zero).animate(curved), child: child),
        );
      },
    );

/* ================= motion helpers ================= */
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null ? null : () {
        HapticFeedback.selectionClick();
        widget.onTap!();
      },
      child: AnimatedScale(scale: _down ? widget.scale : 1, duration: const Duration(milliseconds: 110), child: widget.child),
    );
  }
}

class FadeSlide extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlide({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final i = index < 0 ? 0 : (index > 8 ? 8 : index);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + i * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: c)),
      child: child,
    );
  }
}

class Shimmer extends StatefulWidget {
  final Widget child;
  const Shimmer({super.key, required this.child});
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) {
        final t = _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(-1.6 + 3.2 * t, -0.3),
            end: Alignment(-0.6 + 3.2 * t, 0.3),
            colors: const [Color(0xFFDDE9F7), Color(0xFFF8FBFF), Color(0xFFDDE9F7)],
          ).createShader(r),
          child: child,
        );
      },
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, this.height = 16, this.radius = 12});
  @override
  Widget build(BuildContext context) => Container(width: width, height: height, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius)));
}

class SkeletonList extends StatelessWidget {
  final int count;
  final double height;
  const SkeletonList({super.key, this.count = 3, this.height = 130});
  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          for (int i = 0; i < count; i++) Padding(padding: const EdgeInsets.only(bottom: 14), child: SkeletonBox(height: height, radius: 24)),
        ]),
      ),
    );
  }
}

/* ================= logo, coin ================= */
class BrandLogo extends StatelessWidget {
  final double size;
  final bool glow;
  const BrandLogo({super.key, this.size = 80, this.glow = true});

  @override
  Widget build(BuildContext context) {
    final url = AppConfig.logoUrl;
    final fallback = Container(
      decoration: const BoxDecoration(gradient: AppColors.grad),
      child: Icon(Icons.sports_esports_rounded, size: size * 0.52, color: Colors.white),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: glow ? [BoxShadow(color: AppColors.blue.withOpacity(0.45), blurRadius: size * 0.35, spreadRadius: size * 0.01)] : null,
      ),
      padding: EdgeInsets.all(size * 0.045),
      child: ClipOval(
        child: url == null ? fallback : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover, placeholder: (_, __) => fallback, errorWidget: (_, __, ___) => fallback),
      ),
    );
  }
}

/// Spinning logo. Used ONLY on the splash screen and the welcome screen after registration.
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
      ..shader = const SweepGradient(colors: [Colors.transparent, Colors.white, Color(0xFF9AD4FF)]).createShader(rect);
    canvas.drawArc(rect.deflate(3), 0, math.pi * 1.6, false, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(colors: [Color(0xFFFFE27A), Color(0xFFFFA81C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: const Color(0xFFFFF1B0), width: size * 0.07),
        boxShadow: [BoxShadow(color: const Color(0xFFFFA81C).withOpacity(0.45), blurRadius: size * 0.35)],
      ),
      child: Center(
        child: Container(
          width: size * 0.58,
          height: size * 0.58,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFD98200).withOpacity(0.55), width: size * 0.06)),
          child: Center(child: Icon(Icons.star_rounded, size: size * 0.4, color: const Color(0xFFC77700))),
        ),
      ),
    );
  }
}

class CoinText extends StatelessWidget {
  final dynamic value;
  final double size;
  final Color? color;
  final FontWeight weight;
  const CoinText(this.value, {super.key, this.size = 14, this.color, this.weight = FontWeight.w800});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      CoinIcon(size: size + 5),
      const SizedBox(width: 5),
      Text(fmtCoins(value), style: TextStyle(fontSize: size, fontWeight: weight, color: color ?? AppColors.ink)),
    ]);
  }
}

/* ================= cards, buttons, fields ================= */
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets? margin;
  final double radius;
  final Color color;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final List<BoxShadow>? shadow;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin, this.radius = 24, this.color = Colors.white, this.gradient, this.onTap, this.shadow});

  @override
  Widget build(BuildContext context) {
    Widget w = Container(
      padding: padding,
      decoration: BoxDecoration(color: gradient == null ? color : null, gradient: gradient, borderRadius: BorderRadius.circular(radius), boxShadow: shadow ?? AppColors.shadowSm),
      child: child,
    );
    if (onTap != null) w = Pressable(onTap: onTap, scale: 0.975, child: w);
    return margin == null ? w : Padding(padding: margin!, child: w);
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Gradient? gradient;
  final bool loading;
  const GradientButton({super.key, required this.label, this.onPressed, this.icon, this.height = 54, this.gradient, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Pressable(
        onTap: enabled ? onPressed : null,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            gradient: gradient ?? AppColors.grad,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: (gradient == AppColors.goldGrad ? AppColors.gold : AppColors.blue).withOpacity(0.38), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Center(
            child: loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0.4, color: Colors.white))),
                  ]),
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final Color color;
  const SoftButton({super.key, required this.label, this.icon, this.onPressed, this.height = 48, this.color = AppColors.blue});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Pressable(
        onTap: onPressed,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(16)),
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[Icon(icon, size: 19, color: color), const SizedBox(width: 7)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color))),
            ]),
          ),
        ),
      ),
    );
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

  OutlineInputBorder _b(Color c, [double w = 1.2]) => OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: c, width: w));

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
        style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          prefixIcon: icon == null ? null : Icon(icon, size: 21, color: AppColors.blue),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          labelStyle: const TextStyle(color: AppColors.dim, fontWeight: FontWeight.w500),
          border: _b(AppColors.line),
          enabledBorder: _b(AppColors.line),
          disabledBorder: _b(AppColors.line),
          focusedBorder: _b(AppColors.blue, 1.8),
          errorBorder: _b(AppColors.red),
          focusedErrorBorder: _b(AppColors.red, 1.8),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  static const Map<String, Color> _c = {
    'pending': AppColors.orange, 'processing': AppColors.blue, 'approved': AppColors.green, 'completed': AppColors.green,
    'rejected': AppColors.red, 'upcoming': AppColors.blue, 'ongoing': AppColors.orange, 'cancelled': AppColors.red,
    'result_pending': AppColors.orange, 'success': AppColors.green, 'failed': AppColors.red, 'refunded': AppColors.blue,
    'joined': AppColors.green, 'open': AppColors.orange, 'in_progress': AppColors.blue, 'resolved': AppColors.green, 'closed': AppColors.dim,
  };

  @override
  Widget build(BuildContext context) {
    final color = _c[status] ?? AppColors.dim;
    var label = context.tr('st_$status');
    if (label == 'st_$status') label = status.replaceAll('_', ' ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.13), borderRadius: BorderRadius.circular(99)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800)),
    );
  }
}

class Badge2 extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  final bool solid;
  const Badge2(this.text, {super.key, this.color = AppColors.blue, this.icon, this.solid = false});
  @override
  Widget build(BuildContext context) {
    final fg = solid ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: solid ? color : color.withOpacity(0.13), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
        Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class Img extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final double radius;
  final IconData placeholder;
  const Img(this.url, {super.key, this.width, this.height, this.radius = 16, this.placeholder = Icons.sports_esports_rounded});

  Widget _ph() => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF8CC8FF), Color(0xFF3A86F0)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Center(child: Icon(placeholder, color: Colors.white.withOpacity(0.7), size: (height ?? 80) * 0.38)),
      );

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (url == null || url!.isEmpty)
          ? _ph()
          : CachedNetworkImage(imageUrl: url!, width: width, height: height, fit: BoxFit.cover, fadeInDuration: const Duration(milliseconds: 300), placeholder: (_, __) => _ph(), errorWidget: (_, __, ___) => _ph()),
    );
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
        backgroundColor: const Color(0xFFDCEBFF),
        backgroundImage: url != null ? CachedNetworkImageProvider(url!) : null,
        child: url == null ? Text(letter, style: TextStyle(fontWeight: FontWeight.w900, fontSize: radius * 0.8, color: AppColors.deep)) : null,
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
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;
  const InfoRow(this.label, this.value, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: Text(label, style: const TextStyle(color: AppColors.dim, fontSize: 13))),
        Expanded(flex: 6, child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ]),
    );
  }
}

class SlotsBar extends StatelessWidget {
  final int joined;
  final int max;
  const SlotsBar({super.key, required this.joined, required this.max});

  @override
  Widget build(BuildContext context) {
    final v = max <= 0 ? 0.0 : (joined / max).clamp(0.0, 1.0).toDouble();
    final left = max - joined < 0 ? 0 : max - joined;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('$joined/$max ${context.tr('joined')}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        const Spacer(),
        Text('$left ${context.tr('slots_left')}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: left == 0 ? AppColors.red : AppColors.green)),
      ]),
      const SizedBox(height: 6),
      Container(
        height: 8,
        decoration: BoxDecoration(color: const Color(0xFFE3EEFB), borderRadius: BorderRadius.circular(99)),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(widthFactor: v == 0 ? 0.0 : (v < 0.04 ? 0.04 : v), child: Container(decoration: BoxDecoration(gradient: left == 0 ? const LinearGradient(colors: [Color(0xFFFF8A8A), AppColors.red]) : AppColors.grad, borderRadius: BorderRadius.circular(99)))),
        ),
      ),
    ]);
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.text, this.icon = Icons.inbox_rounded});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 82, height: 82, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppColors.shadowSm), child: Icon(icon, size: 38, color: AppColors.blue.withOpacity(0.55))),
          const SizedBox(height: 14),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.dim, height: 1.4)),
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
          Container(width: 82, height: 82, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppColors.shadowSm), child: const Icon(Icons.wifi_off_rounded, size: 36, color: AppColors.red)),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.dim, height: 1.4)),
          const SizedBox(height: 16),
          SizedBox(width: 170, child: GradientButton(label: context.tr('retry'), height: 46, onPressed: onRetry, icon: Icons.refresh_rounded)),
        ]),
      ),
    );
  }
}

/// Loads data, shows skeleton placeholders (no spinning logo), an error with Retry, or the content.
class AsyncBody<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final Widget? skeleton;
  const AsyncBody({super.key, required this.load, required this.builder, this.skeleton});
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
        if (s.connectionState != ConnectionState.done) return widget.skeleton ?? const SkeletonList();
        if (s.hasError) {
          final e = s.error;
          return ErrorState(message: e is ApiException ? e.text : L.t('err_generic'), onRetry: reload);
        }
        return widget.builder(c, s.data as T);
      },
    );
  }
}

/* ================= layout ================= */
class GradientBg extends StatelessWidget {
  final Widget child;
  const GradientBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.bg, AppColors.bg2], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
      child: Stack(children: [
        Positioned(top: -90, right: -70, child: Container(width: 260, height: 260, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [AppColors.sky.withOpacity(0.28), Colors.transparent])))),
        Positioned(bottom: 80, left: -110, child: Container(width: 280, height: 280, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [AppColors.blue.withOpacity(0.13), Colors.transparent])))),
        child,
      ]),
    );
  }
}

class AppScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? bottom;
  const AppScaffold({super.key, required this.title, required this.body, this.actions, this.bottom});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: bottom,
      body: GradientBg(
        child: SafeArea(
          bottom: bottom == null,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Row(children: [
                if (Navigator.of(context).canPop())
                  Pressable(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: AppColors.shadowSm), child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.ink)),
                  )
                else
                  const SizedBox(width: 44),
                Expanded(child: Text(title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink))),
                if (actions != null) Row(mainAxisSize: MainAxisSize.min, children: actions!) else const SizedBox(width: 44),
              ]),
            ),
            Expanded(child: body),
          ]),
        ),
      ),
    );
  }
}

/* ================= popups & busy ================= */
Future<bool?> showPopup(
  BuildContext context, {
  required String title,
  String? message,
  IconData icon = Icons.info_rounded,
  Color color = AppColors.blue,
  String? primary,
  String? secondary,
  Widget? content,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'popup',
    barrierColor: Colors.black.withOpacity(0.45),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (c, a, b) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 26),
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x332F8CFF), blurRadius: 40, offset: Offset(0, 16))]),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12)),
                child: Center(child: Container(width: 50, height: 50, decoration: BoxDecoration(shape: BoxShape.circle, color: color), child: Icon(icon, color: Colors.white, size: 28))),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.ink)),
              if (message != null) ...[const SizedBox(height: 8), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.dim, height: 1.45, fontSize: 14))],
              if (content != null) ...[const SizedBox(height: 14), content],
              const SizedBox(height: 20),
              Row(children: [
                if (secondary != null) ...[Expanded(child: SoftButton(label: secondary, height: 50, onPressed: () => Navigator.of(c).pop(false))), const SizedBox(width: 10)],
                Expanded(child: GradientButton(label: primary ?? L.t('ok'), height: 50, onPressed: () => Navigator.of(c).pop(true))),
              ]),
            ]),
          ),
        ),
      ),
    ),
    transitionBuilder: (c, a, b, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child)),
  );
}

/// Blocks taps while an action runs and shows a small spinner card (no spinning logo).
Future<T> withLoader<T>(BuildContext context, Future<T> Function() task) async {
  final nav = Navigator.of(context, rootNavigator: true);
  showGeneralDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withOpacity(0.3),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, __, ___) => PopScope(
      canPop: false,
      child: Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: AppColors.shadow),
          child: const Center(child: SizedBox(width: 34, height: 34, child: CircularProgressIndicator(strokeWidth: 3.4, color: AppColors.blue))),
        ),
      ),
    ),
  );
  try {
    return await task();
  } finally {
    nav.pop();
  }
}
