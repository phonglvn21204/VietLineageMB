import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/genealogy/tree_layout_engine.dart';
import '../../../domain/models/family_graph.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

/// Smallest zoom at which node names (13 sp) stay readable on a phone.
const double minReadableTreeScale = 0.85;

/// First view of the tree must be readable: show the whole tree only when it
/// already fits at a readable zoom, otherwise start at 100% around the target
/// node/couple and let the user pinch or tap "Thu nhỏ" to see more.
@visibleForTesting
double initialTreeScale(
    Size viewport, double layoutWidth, double layoutHeight) {
  final fitScale = math.min(
    viewport.width / math.max(layoutWidth, 1),
    viewport.height / math.max(layoutHeight, 1),
  );
  return fitScale >= minReadableTreeScale ? math.min(1.0, fitScale) : 1.0;
}

/// Web-parity Vietnamese initials helper: strips parenthetical notes, keeps
/// alphabetic words, and takes the last two initials (e.g. "Trần Văn Đức" -> "VĐ").
@visibleForTesting
String memberInitials(String fullName) {
  final cleaned = fullName.replaceAll(RegExp(r'\([^)]*\)'), ' ');
  final parts = cleaned
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) =>
          part.isNotEmpty && RegExp(r'^\p{L}', unicode: true).hasMatch(part))
      .toList();
  if (parts.isEmpty) {
    final trimmed = fullName.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }
  final tail = parts.length > 2 ? parts.sublist(parts.length - 2) : parts;
  return tail.map((part) => part[0].toUpperCase()).join();
}

const Color _lineageInk = Color(0xFF567360);
const Color _marriageGold = Color(0xFF9A6A2F);
const Color _endedStroke = Color(0xFFA59F90);
const Color _coParentInk = Color(0xFF8F8673);
const Color _referenceBorder = Color(0xFFB9AB8F);
const Color _maleAvatarBg = Color(0xFFDDE6D9);
const Color _femaleAvatarBg = Color(0xFFF1E2D6);
const Color _femaleAvatarFg = Color(0xFF7A3F1D);
const Color _deceasedDot = Color(0xFFA5A49A);
const Color _metaInk = Color(0xFF667067);
const Color _canvasDot = Color(0x4DB8BDA9);

typedef CanvasBranchAction = ({
  String name,
  bool expanded,
  VoidCallback? onPressed,
});

class FamilyGraphCanvas extends StatefulWidget {
  const FamilyGraphCanvas({
    super.key,
    required this.layout,
    required this.focusMemberId,
    required this.onSelectNode,
    this.branchAnchorMemberId,
    this.branchActions = const {},
  });

  final TreeLayoutResult layout;
  final int? focusMemberId;
  final ValueChanged<FamilyGraphNode> onSelectNode;
  final int? branchAnchorMemberId;
  final Map<int, CanvasBranchAction> branchActions;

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
        oldWidget.focusMemberId != widget.focusMemberId ||
        oldWidget.branchAnchorMemberId != widget.branchAnchorMemberId) {
      _centeredOnce = false;
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Set<int> _relatedToFocus() {
    final focusId = widget.focusMemberId;
    if (focusId == null) return const <int>{};
    final ids = <int>{};
    for (final line in widget.layout.familyLines) {
      if (line.parentIds.contains(focusId) || line.childIds.contains(focusId)) {
        ids.addAll(line.parentIds);
        ids.addAll(line.childIds);
      }
    }
    for (final spouse in widget.layout.spouseConnectors) {
      if (spouse.fromMemberId == focusId || spouse.toMemberId == focusId) {
        ids.add(spouse.fromMemberId);
        ids.add(spouse.toMemberId);
      }
    }
    for (final cp in widget.layout.coParentConnectors) {
      if (cp.leftMemberId == focusId || cp.rightMemberId == focusId) {
        ids.add(cp.leftMemberId);
        ids.add(cp.rightMemberId);
      }
    }
    ids.remove(focusId);
    return ids;
  }

  void _centerOnPoint(
    Size viewport,
    double targetX,
    double targetY, {
    double? overrideScale,
    double verticalAnchor = 0.24,
  }) {
    final scale = overrideScale ??
        initialTreeScale(viewport, widget.layout.width, widget.layout.height);
    final scaledW = widget.layout.width * scale;
    final scaledH = widget.layout.height * scale;
    final dx = scaledW <= viewport.width
        ? (viewport.width - scaledW) / 2
        : viewport.width / 2 - targetX * scale;
    final double dy;
    if (scaledH <= viewport.height - 32) {
      dy = math.max(16.0, (viewport.height - scaledH) * 0.32);
    } else {
      final desired = viewport.height * verticalAnchor - targetY * scale;
      dy = desired.clamp(viewport.height - scaledH - 48.0, 24.0);
    }
    _currentScale = scale;
    _transform.value = Matrix4.translationValues(dx, dy, 0)
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
  }

  void _centerOnTarget(Size viewport) {
    final branchId = widget.branchAnchorMemberId;
    final branch = branchId == null ? null : widget.layout.nodeById(branchId);
    if (branch != null) {
      _centerOnPoint(
        viewport,
        branch.centerX,
        branch.centerY,
        overrideScale: _currentScale,
        verticalAnchor: 0.26,
      );
      return;
    }
    final focus = widget.layout.focusNode;
    if (focus != null) {
      // Frame a small focused graph (e.g. Ancestors / 3-5 people) completely in
      // view if it stays readable; otherwise keep both parents above and
      // children below the focused card visible simultaneously.
      final fitScale = math.min(
        (viewport.width - 24) / math.max(widget.layout.width, 1),
        (viewport.height - 48) / math.max(widget.layout.height, 1),
      );
      final scale = fitScale >= 0.68
          ? math.min(1.0, fitScale)
          : initialTreeScale(
              viewport, widget.layout.width, widget.layout.height);
      final anchor = focus.depth > 0 ? 0.48 : 0.24;
      _centerOnPoint(
        viewport,
        focus.centerX,
        focus.centerY,
        overrideScale: scale,
        verticalAnchor: anchor,
      );
      return;
    }
    final initial = widget.layout.initialTargetCenter;
    if (initial != null) {
      _centerOnPoint(
        viewport,
        initial.x,
        initial.y,
        verticalAnchor: 0.12,
      );
      return;
    }
    if (widget.layout.nodes.isNotEmpty) {
      final first = widget.layout.nodes.first;
      _centerOnPoint(viewport, first.centerX, first.y, verticalAnchor: 0.12);
    }
  }

  void _jumpToFullCard(FamilyGraphNode node) {
    final placed = widget.layout.nodeById(node.id);
    final viewport = _lastViewport;
    if (placed != null && viewport != null) {
      setState(() {
        _centerOnPoint(
          viewport,
          placed.centerX,
          placed.centerY,
          overrideScale: _currentScale.clamp(0.85, 1.4),
          verticalAnchor: placed.depth > 0 ? 0.48 : 0.18,
        );
      });
    }
    widget.onSelectNode(node);
  }

  void _fitAll(Size viewport) {
    final fitScale = math.min(
      viewport.width / math.max(widget.layout.width, 1),
      viewport.height / math.max(widget.layout.height, 1),
    );
    final scale = (fitScale * 0.94).clamp(0.15, 1.0).toDouble();
    final dx = (viewport.width - widget.layout.width * scale) / 2;
    final dy = (viewport.height - widget.layout.height * scale) / 2;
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
    final focalY = (viewport.height * 0.45 - currentTy) / safeScale;
    final scaledW = widget.layout.width * nextScale;
    final scaledH = widget.layout.height * nextScale;
    final nextTx = scaledW <= viewport.width
        ? (viewport.width - scaledW) / 2
        : viewport.width / 2 - focalX * nextScale;
    final nextTy = scaledH <= viewport.height - 32
        ? math.max(16.0, (viewport.height - scaledH) * 0.32)
        : viewport.height * 0.45 - focalY * nextScale;
    setState(() {
      _currentScale = nextScale;
      _transform.value = Matrix4.translationValues(nextTx, nextTy, 0)
        ..multiply(Matrix4.diagonal3Values(nextScale, nextScale, 1));
    });
  }

  @override
  Widget build(BuildContext context) {
    final relatedIds = _relatedToFocus();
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
                boundaryMargin: const EdgeInsets.all(220),
                onInteractionEnd: (_) {
                  _currentScale = _transform.value.getMaxScaleOnAxis();
                },
                child: SizedBox(
                  width: widget.layout.width,
                  height: widget.layout.height,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _TreeBackdropAndConnectorsPainter(
                            layout: widget.layout,
                            focusMemberId: widget.focusMemberId,
                          ),
                        ),
                      ),
                      for (final spouse in widget.layout.spouseConnectors)
                        if (spouse.heart case final LayoutPoint heart)
                          Positioned(
                            left: heart.x - 11,
                            top: heart.y - 10,
                            width: 22,
                            height: 20,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.paper,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Icon(
                                    spouse.isEnded
                                        ? AppAssets.brokenHeartIcon
                                        : AppAssets.heartIcon,
                                    size: 13,
                                    color: spouse.isEnded
                                        ? _endedStroke
                                        : _marriageGold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      for (final cp in widget.layout.coParentConnectors)
                        Positioned(
                          left: cp.ring.x - 5,
                          top: cp.ring.y - 5,
                          width: 10,
                          height: 10,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.paper,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _coParentInk,
                                  width: 1.5,
                                ),
                              ),
                            ),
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
                            focused: placed.node.id ==
                                (widget.focusMemberId ??
                                    widget.branchAnchorMemberId),
                            related: relatedIds.contains(placed.node.id),
                            onTap: () => widget.onSelectNode(placed.node),
                          ),
                        ),
                      for (final placed in widget.layout.nodes)
                        if (widget.branchActions[placed.node.id]
                            case final action?)
                          Positioned(
                            left: placed.x,
                            top: placed.y + placed.height + 2,
                            width: placed.width,
                            height: 40,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.12,
                                child: ActionChip(
                                  avatar: Icon(
                                    action.expanded
                                        ? Icons.keyboard_arrow_down
                                        : Icons.keyboard_arrow_right,
                                    size: 17,
                                  ),
                                  label: Text(
                                    AppStrings.graphBranchAction(
                                      action.name,
                                      action.expanded,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onPressed: action.onPressed,
                                ),
                              ),
                            ),
                          ),
                      for (final reference in widget.layout.references)
                        Positioned(
                          left: reference.x,
                          top: reference.y,
                          width: reference.width,
                          height: reference.height,
                          child: _ReferenceNodeCard(
                            reference: reference,
                            targeted: reference.node.id == widget.focusMemberId,
                            onTap: () => _jumpToFullCard(reference.node),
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
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.heritageShadow,
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: AppStrings.zoomInTooltip,
                      icon: const Icon(
                        AppAssets.zoomInIcon,
                        color: AppColors.green,
                      ),
                      onPressed: () => _zoomBy(1.25),
                    ),
                    const SizedBox(
                      width: 28,
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    IconButton(
                      tooltip: AppStrings.zoomOutTooltip,
                      icon: const Icon(
                        AppAssets.zoomOutIcon,
                        color: AppColors.green,
                      ),
                      onPressed: () => _zoomBy(0.8),
                    ),
                    const SizedBox(
                      width: 28,
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    IconButton(
                      tooltip: AppStrings.resetZoomTooltip,
                      icon: const Icon(
                        Icons.center_focus_strong_outlined,
                        color: AppColors.green,
                      ),
                      onPressed: () {
                        setState(() {
                          _centerOnTarget(viewport);
                        });
                      },
                    ),
                    const SizedBox(
                      width: 28,
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    IconButton(
                      tooltip: AppStrings.graphFitAll,
                      icon: const Icon(
                        AppAssets.fitScreenIcon,
                        color: AppColors.green,
                      ),
                      onPressed: () {
                        setState(() {
                          _fitAll(viewport);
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
    required this.related,
    required this.onTap,
  });

  final LayoutNode placed;
  final bool focused;
  final bool related;
  final VoidCallback onTap;

  String _captionText() {
    final node = placed.node;
    final status = node.lifeStatus;
    final unclear = status == 'UNKNOWN' || status == 'MISSING';
    final gen = placed.numberedGeneration;
    final parts = <String>[
      if (gen != null) AppStrings.generationOrdinal(gen),
      if (gen == null || unclear) AppStrings.lifeStatusDisplay(status),
      if (node.archived) AppStrings.archivedShortBadge,
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final node = placed.node;
    final isFemale = node.gender == 'FEMALE';
    final isAlive = node.lifeStatus == 'ALIVE';
    final isDeceased = node.lifeStatus == 'DECEASED';
    final showStatusDot = isAlive || isDeceased;

    final Color bgColor;
    final Color borderColor;
    final double borderWidth;
    final List<BoxShadow> shadows;

    if (focused) {
      bgColor = AppColors.green;
      borderColor = AppColors.gold;
      borderWidth = 2.0;
      shadows = const [
        BoxShadow(
          color: Color(0x47C6922E),
          blurRadius: 0,
          spreadRadius: 3,
        ),
        BoxShadow(
          color: Color(0x22012D1D),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ];
    } else if (related) {
      bgColor = AppColors.surface;
      borderColor = AppColors.gold;
      borderWidth = 1.4;
      shadows = const [
        BoxShadow(
          color: Color(0x29C6922E),
          blurRadius: 0,
          spreadRadius: 3,
        ),
      ];
    } else {
      bgColor = isDeceased ? const Color(0xFFF7F3EA) : AppColors.surface;
      borderColor = AppColors.border;
      borderWidth = 1.0;
      shadows = const [
        BoxShadow(
          color: Color(0x0F012D1D),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ];
    }

    final avatarBg = focused
        ? AppColors.surface
        : (isFemale ? _femaleAvatarBg : _maleAvatarBg);
    final avatarFg = focused
        ? AppColors.green
        : (isFemale ? _femaleAvatarFg : AppColors.green);
    final nameColor = focused ? Colors.white : AppColors.green;
    final dateColor = focused ? const Color(0xFFE7EFEA) : _metaInk;
    final captionColor = focused ? AppColors.goldLight : AppColors.goldText;
    final dotColor = isDeceased
        ? _deceasedDot
        : (focused ? AppColors.goldLight : AppColors.green);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.12,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: shadows,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: avatarBg,
                      shape: BoxShape.circle,
                      border: focused
                          ? Border.all(color: AppColors.gold, width: 1.8)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      memberInitials(node.fullName),
                      style: TextStyle(
                        color: avatarFg,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          node.fullName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: nameColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            height: 1.25,
                          ),
                        ),
                        if (node.lifespanLabel.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            node.lifespanLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: dateColor,
                              fontSize: 11.5,
                              height: 1.25,
                            ),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            if (showStatusDot) ...[
                              Container(
                                width: 6.5,
                                height: 6.5,
                                decoration: BoxDecoration(
                                  color: dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                            ],
                            Expanded(
                              child: Text(
                                _captionText(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: captionColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReferenceNodeCard extends StatelessWidget {
  const _ReferenceNodeCard({
    required this.reference,
    required this.targeted,
    required this.onTap,
  });

  final LayoutReference reference;
  final bool targeted;
  final VoidCallback onTap;

  String _whereLabel() {
    final via = reference.via;
    if (via == null) return AppStrings.referenceOtherBranch;
    return switch (reference.relation) {
      ReferenceRelation.spouse =>
        AppStrings.referenceSpouseOf(reference.node.gender, via.fullName),
      ReferenceRelation.parent => AppStrings.referenceChildOf(via.fullName),
      ReferenceRelation.coparent ||
      ReferenceRelation.other =>
        AppStrings.referenceBeside(via.fullName),
    };
  }

  @override
  Widget build(BuildContext context) {
    final node = reference.node;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.12,
      child: CustomPaint(
        painter: _DashedRRectPainter(
          color: targeted ? AppColors.gold : _referenceBorder,
          strokeWidth: targeted ? 1.8 : 1.4,
          radius: 8,
        ),
        child: Material(
          color: AppColors.surface.withValues(alpha: 0.76),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFECE5D6),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      memberInitials(node.fullName),
                      style: const TextStyle(
                        color: Color(0xFF6B6455),
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          node.fullName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF3D4A40),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                AppAssets.referenceLinkIcon,
                                size: 12,
                                color: Color(0xFF7A6A4C),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                _whereLabel(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF7A6A4C),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radius != radius;
}

class _TreeBackdropAndConnectorsPainter extends CustomPainter {
  const _TreeBackdropAndConnectorsPainter({
    required this.layout,
    required this.focusMemberId,
  });

  final TreeLayoutResult layout;
  final int? focusMemberId;

  @override
  void paint(Canvas canvas, Size size) {
    _paintDotGrid(canvas, size);

    final lineagePaint = Paint()
      ..color = _lineageInk
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final selectedLineagePaint = Paint()
      ..color = AppColors.green
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final marriagePaint = Paint()
      ..color = _marriageGold
      ..strokeWidth = 1.35
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final endedMarriagePaint = Paint()
      ..color = _endedStroke
      ..strokeWidth = 1.35
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final coParentPaint = Paint()
      ..color = _coParentInk
      ..strokeWidth = 1.35
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // 1. Draw parent -> child family lines (non-selected first, selected on top).
    final orderedLines = [
      for (final line in layout.familyLines)
        if (!_isLineSelected(line)) line,
      for (final line in layout.familyLines)
        if (_isLineSelected(line)) line,
    ];

    for (final line in orderedLines) {
      final paint = _isLineSelected(line) ? selectedLineagePaint : lineagePaint;

      // Vertical stems from heart/parents down to the horizontal sibling bus.
      for (final stem in line.stems) {
        canvas.drawLine(
          Offset(stem.x, stem.y),
          Offset(stem.x, line.busY),
          paint,
        );
      }

      // Single crisp horizontal sibling bus bar.
      if ((line.busToX - line.busFromX).abs() > 0.5) {
        canvas.drawLine(
          Offset(line.busFromX, line.busY),
          Offset(line.busToX, line.busY),
          paint,
        );
      }

      // Vertical drops down into the top-center of each child card.
      for (final drop in line.drops) {
        final from = Offset(drop.x, line.busY);
        final to = Offset(drop.x, drop.topY);
        if (drop.isAdoptive) {
          _drawDashedLine(canvas, from, to, paint, dash: 6, gap: 5);
        } else {
          canvas.drawLine(from, to, paint);
        }
      }
    }

    // 2. Draw marriage lines (double gold lines for adjacent couples, arch if apart).
    for (final spouse in layout.spouseConnectors) {
      final paint = spouse.isEnded ? endedMarriagePaint : marriagePaint;
      if (spouse.heart != null) {
        final topA = Offset(spouse.from.x, spouse.from.y - 2);
        final topB = Offset(spouse.to.x, spouse.to.y - 2);
        final botA = Offset(spouse.from.x, spouse.from.y + 2);
        final botB = Offset(spouse.to.x, spouse.to.y + 2);
        if (spouse.isEnded) {
          _drawDashedLine(canvas, topA, topB, paint, dash: 5, gap: 4);
          _drawDashedLine(canvas, botA, botB, paint, dash: 5, gap: 4);
        } else {
          canvas.drawLine(topA, topB, paint);
          canvas.drawLine(botA, botB, paint);
        }
      } else {
        final topY =
            spouse.archTopY ?? (math.min(spouse.from.y, spouse.to.y) - 22);
        final p1 = Offset(spouse.from.x, spouse.from.y);
        final p2 = Offset(spouse.from.x, topY);
        final p3 = Offset(spouse.to.x, topY);
        final p4 = Offset(spouse.to.x, spouse.to.y);
        if (spouse.isEnded) {
          _drawDashedLine(canvas, p1, p2, paint, dash: 5, gap: 4);
          _drawDashedLine(canvas, p2, p3, paint, dash: 5, gap: 4);
          _drawDashedLine(canvas, p3, p4, paint, dash: 5, gap: 4);
        } else {
          final path = Path()
            ..moveTo(p1.dx, p1.dy)
            ..lineTo(p2.dx, p2.dy)
            ..lineTo(p3.dx, p3.dy)
            ..lineTo(p4.dx, p4.dy);
          canvas.drawPath(path, paint);
        }
      }
    }

    // 3. Draw unmarried co-parent dotted connectors.
    for (final cp in layout.coParentConnectors) {
      _drawDashedLine(
        canvas,
        Offset(cp.from.x, cp.from.y),
        Offset(cp.to.x, cp.to.y),
        coParentPaint,
        dash: 2,
        gap: 4,
      );
    }
  }

  bool _isLineSelected(FamilyLineConnector line) {
    final id = focusMemberId;
    if (id == null) return false;
    return line.parentIds.contains(id) || line.childIds.contains(id);
  }

  void _paintDotGrid(Canvas canvas, Size size) {
    const step = 20.0;
    final dotPaint = Paint()
      ..color = _canvasDot
      ..style = PaintingStyle.fill;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint, {
    double dash = 6.0,
    double gap = 4.0,
  }) {
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    var dist = 0.0;
    while (dist < total) {
      final next = math.min(dist + dash, total);
      canvas.drawLine(a + dir * dist, a + dir * next, paint);
      dist += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _TreeBackdropAndConnectorsPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.focusMemberId != focusMemberId;
}
