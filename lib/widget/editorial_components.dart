import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/app_theme.dart';

/// Constrains editorial reading views on tablets/desktops so line lengths stay comfortable.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 680,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Tactile pressable wrapper with 0.96 interruptible press scale, ripple, and optional haptics.
class EditorialTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color? backgroundColor;
  final BorderSide? borderSide;
  final bool enableHaptics;
  final String? semanticLabel;

  const EditorialTap({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.backgroundColor,
    this.borderSide,
    this.enableHaptics = true,
    this.semanticLabel,
  });

  @override
  State<EditorialTap> createState() => _EditorialTapState();
}

class _EditorialTapState extends State<EditorialTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;

    Widget content = Material(
      color: widget.backgroundColor ?? Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: widget.borderRadius,
        side: widget.borderSide ?? BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled
            ? () {
                if (widget.enableHaptics) {
                  HapticFeedback.lightImpact();
                }
                widget.onTap!();
              }
            : null,
        onHighlightChanged: enabled ? _setPressed : null,
        borderRadius: widget.borderRadius,
        child: widget.child,
      ),
    );

    if (!disableAnim && enabled) {
      content = AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: content,
      );
    }

    if (widget.semanticLabel != null) {
      content = Semantics(
        button: true,
        enabled: enabled,
        label: widget.semanticLabel,
        child: content,
      );
    }

    return content;
  }
}

/// Icon button enforcing a minimum 44x44 touch target and accessible tooltip/label.
class EditorialIconButton extends StatelessWidget {
  final Widget icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? backgroundColor;
  final Color? borderColor;

  const EditorialIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        enabled: onPressed != null,
        child: EditorialTap(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          backgroundColor: backgroundColor,
          borderSide: borderColor != null
              ? BorderSide(color: borderColor!, width: 1)
              : null,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// Smoothly cross-fades between two icon states (scale 0.25 -> 1.0, 300ms, zero overshoot)
/// and skips animation on initial paint.
class CrossFadeIcon extends StatefulWidget {
  final bool isActive;
  final Widget activeIcon;
  final Widget inactiveIcon;

  const CrossFadeIcon({
    super.key,
    required this.isActive,
    required this.activeIcon,
    required this.inactiveIcon,
  });

  @override
  State<CrossFadeIcon> createState() => _CrossFadeIconState();
}

class _CrossFadeIconState extends State<CrossFadeIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.isActive ? 1.0 : 0.0,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant CrossFadeIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = widget.isActive ? 1.0 : 0.0;
      } else if (widget.isActive) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final t = _curved.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 1.0 - t,
              child: Transform.scale(
                scale: 1.0 - (0.75 * t),
                child: widget.inactiveIcon,
              ),
            ),
            Opacity(
              opacity: t,
              child: Transform.scale(
                scale: 0.25 + (0.75 * t),
                child: widget.activeIcon,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Traditional octagonal Islamic verse marker rendered with assets/images/no.svg.
class VerseNumberBadge extends StatelessWidget {
  final String number;
  final double size;
  final bool highlighted;

  const VerseNumberBadge({
    super.key,
    required this.number,
    this.size = 40,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tint = highlighted ? c.accent : c.primary;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SvgPicture.asset(
            'assets/images/no.svg',
            width: size,
            height: size,
            colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                number,
                style: AppTypography.body(
                  context,
                  fontSize: size * 0.32,
                  fontWeight: FontWeight.w700,
                  color: tint,
                  height: 1.0,
                  tabular: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent loading, empty, and error state view with cause and next action.
class EditorialStateView extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isLoading;

  const EditorialStateView._({
    this.icon,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.isLoading = false,
  });

  factory EditorialStateView.loading({
    String message = 'Memuat data...',
  }) {
    return EditorialStateView._(
      title: message,
      isLoading: true,
    );
  }

  factory EditorialStateView.empty({
    IconData icon = Icons.search_off_rounded,
    required String title,
    required String description,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return EditorialStateView._(
      icon: icon,
      title: title,
      description: description,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  factory EditorialStateView.error({
    IconData icon = Icons.wifi_off_rounded,
    required String title,
    required String description,
    required VoidCallback onRetry,
    String actionLabel = 'Coba Lagi',
  }) {
    return EditorialStateView._(
      icon: icon,
      title: title,
      description: description,
      actionLabel: actionLabel,
      onAction: onRetry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: c.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppTypography.body(
                  context,
                  fontSize: 14,
                  color: c.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: c.subtleSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.border, width: 1),
                ),
                child: Icon(icon, size: 28, color: c.primary),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              title,
              style: AppTypography.heading(context, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: AppTypography.body(
                  context,
                  fontSize: 14,
                  color: c.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onAction!();
                },
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
