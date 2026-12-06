import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/genealogy/tree_layout_engine.dart';
import '../../../domain/models/family_graph.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class FamilyGraphCanvas extends StatefulWidget {
  const FamilyGraphCanvas({
    super.key,
    required this.layout,
    required this.focusMemberId,
    required this.onSelectNode,
  });

  final TreeLayoutResult layout;
  final int? focusMemberId;
  final ValueChanged<FamilyGraphNode> onSelectNode;

  @override
  State<FamilyGraphCanvas> createState() => _FamilyGraphCanvasState();
}

class _FamilyGraphCanvasState extends State<FamilyGraphCanvas> {
  final TransformationController _transform = TransformationController();
  double _currentScale = 1.0;
  bool _centeredOnce = false;
  Size? _lastViewport;

  @override
  void didUpdateWidget(covariant FamilyGraphCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout ||
        oldWidget.focusMemberId != widget.focusMemberId) {
      _centeredOnce = false;
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _centerOnTarget(Size viewport, {bool fitAll = false}) {
    final target = widget.layout.focusNode ??
        (widget.layout.nodes.isNotEmpty ? widget.layout.nodes.first : null);
    if (target == null) {
      return;
    }
    final fitScale = math.min(
      1.0,
      math.min(
        viewport.width / math.max(widget.layout.width, 1),
        viewport.height / math.max(widget.layout.height, 1),
      ),
    );
    final scale = fitAll
        ? fitScale.clamp(0.15, 1.0).toDouble()
        : fitScale.clamp(0.85, 1.0).toDouble();
    final dx = viewport.width / 2 -
        (fitAll ? widget.layout.width / 2 : target.centerX) * scale;
    final dy = fitAll
        ? (viewport.height - widget.layout.height * scale) / 2
        : viewport.height * 0.18 - target.y * scale;
    _currentScale = scale;
    _transform.value = Matrix4.translationValues(dx, dy, 0)
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  void _zoomBy(double factor) {
    final nextScale = (_currentScale * factor).clamp(0.15, 2.2);
    final viewport = _lastViewport ?? const Size(360, 480);
    final current = _transform.value;
    final currentTx = current.storage[12];
    final currentTy = current.storage[13];
    final currentS = current.getMaxScaleOnAxis();
    final safeScale = currentS <= 0 ? 1.0 : currentS;
    final focalX = (viewport.width / 2 - currentTx) / safeScale;
    final focalY = (viewport.height / 2 - currentTy) / safeScale;
    final nextTx = viewport.width / 2 - focalX * nextScale;
    final nextTy = viewport.height / 2 - focalY * nextScale;
    setState(() {
      _currentScale = nextScale;
      _transform.value = Matrix4.translationValues(nextTx, nextTy, 0)
        ..multiply(Matrix4.diagonal3Values(nextScale, nextScale, 1));
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 360,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 480,
        );
        _lastViewport = viewport;
        if (!_centeredOnce && widget.layout.nodes.isNotEmpty) {
          _centeredOnce = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _centerOnTarget(viewport);
            }
          });
        }
        return Stack(
          children: [
            Container(
              color: AppColors.paper,
              child: InteractiveViewer(
                transformationController: _transform,
                constrained: false,
                minScale: 0.15,
                maxScale: 2.2,
                boundaryMargin: const EdgeInsets.all(140),
                onInteractionEnd: (_) {
                  _currentScale = _transform.value.getMaxScaleOnAxis();
                },
                child: SizedBox(
                  width: widget.layout.width,
                  height: widget.layout.height,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _TreeConnectorsPainter(widget.layout),
                        ),
                      ),
                      for (final placed in widget.layout.nodes)
                        Positioned(
                          left: placed.x,
                          top: placed.y,
                          width: placed.width,
                          height: placed.height,
                          child: _GraphNodeCard(
                            placed: placed,
                            focused: placed.node.id == widget.focusMemberId,
                            onTap: () => widget.onSelectNode(placed.node),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: AppSizes.gap,
              bottom: AppSizes.gap,
              child: Card(
                elevation: 2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: AppStrings.zoomInTooltip,
                      icon: const Icon(AppAssets.zoomInIcon),
                      onPressed: () => _zoomBy(1.25),
                    ),
                    IconButton(
                      tooltip: AppStrings.zoomOutTooltip,
                      icon: const Icon(AppAssets.zoomOutIcon),
                      onPressed: () => _zoomBy(0.8),
                    ),
                    IconButton(
                      tooltip: AppStrings.graphFitAll,
                      icon: const Icon(AppAssets.fitScreenIcon),
                      onPressed: () {
                        setState(() {
                          _centerOnTarget(viewport, fitAll: true);
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GraphNodeCard extends StatelessWidget {
  const _GraphNodeCard({
    required this.placed,
    required this.focused,
    required this.onTap,
  });

  final LayoutNode placed;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final node = placed.node;
    final deceased = node.lifeStatus == 'DECEASED';
    final accent = switch (node.gender) {
      'MALE' => AppColors.green,
      'FEMALE' => AppColors.heritageRed,
      _ => AppColors.gold,
    };
    final bg = focused
        ? AppColors.goldSoft
        : (deceased ? AppColors.paper : AppColors.surface);
    final borderColor = focused
        ? AppColors.gold
        : (deceased ? AppColors.controlBorder : AppColors.border);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppSizes.radius),
        elevation: focused ? 3 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radius),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radius),
              border: Border.all(
                color: borderColor,
                width: focused ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(AppSizes.radius - 1),
                      bottomLeft: Radius.circular(AppSizes.radius - 1),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.small,
                      vertical: AppSizes.tiny,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          node.fullName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                    fontSize: 13,
                                    height: 1.2,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              AppStrings.generationTitle(placed.generation),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.goldText,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                            ),
                            if (node.lifespanLabel.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  node.lifespanLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.secondaryText,
                                        fontSize: 11,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TreeConnectorsPainter extends CustomPainter {
  _TreeConnectorsPainter(this.layout);

  final TreeLayoutResult layout;

  @override
  void paint(Canvas canvas, Size size) {
    final parentPaint = Paint()
      ..color = AppColors.green.withValues(alpha: 0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final adoptivePaint = Paint()
      ..color = AppColors.secondaryText
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final spousePaint = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final endedSpousePaint = Paint()
      ..color = AppColors.controlBorder
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final conn in layout.parentChildConnectors) {
      if (conn.points.length < 2) {
        continue;
      }
      if (conn.isAdoptive) {
        for (var i = 0; i < conn.points.length - 1; i++) {
          _drawDashedLine(
            canvas,
            Offset(conn.points[i].x, conn.points[i].y),
            Offset(conn.points[i + 1].x, conn.points[i + 1].y),
            adoptivePaint,
          );
        }
      } else {
        final path = Path()..moveTo(conn.points.first.x, conn.points.first.y);
        for (var i = 1; i < conn.points.length; i++) {
          path.lineTo(conn.points[i].x, conn.points[i].y);
        }
        canvas.drawPath(path, parentPaint);
      }
    }

    for (final spouse in layout.spouseConnectors) {
      final a = Offset(spouse.from.x, spouse.from.y);
      final b = Offset(spouse.to.x, spouse.to.y);
      if (spouse.isEnded) {
        _drawDashedLine(canvas, a, b, endedSpousePaint);
      } else {
        canvas.drawLine(a, b, spousePaint);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 6.0;
    const gap = 4.0;
    final total = (b - a).distance;
    if (total <= 0) {
      return;
    }
    final dir = (b - a) / total;
    var dist = 0.0;
    while (dist < total) {
      final next = math.min(dist + dash, total);
      canvas.drawLine(a + dir * dist, a + dir * next, paint);
      dist += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _TreeConnectorsPainter oldDelegate) =>
      oldDelegate.layout != layout;
}
