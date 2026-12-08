import 'package:flutter/material.dart';

/// Standard window-width breakpoints (never tied to hardware or orientation).
class AppBreakpoints {
  static const double compactMax = 600;
  static const double mediumMax = 1024;
  static const double wideMin = 1360;
  static const double contentMaxWidth = 1320;
  static const double modalDialogMinWidth = 640;
}

enum WindowSizeClass { compact, medium, expanded }

extension ResponsiveContextX on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  WindowSizeClass get windowSize {
    final w = screenWidth;
    if (w < AppBreakpoints.compactMax) return WindowSizeClass.compact;
    if (w < AppBreakpoints.mediumMax) return WindowSizeClass.medium;
    return WindowSizeClass.expanded;
  }

  bool get isCompact => windowSize == WindowSizeClass.compact;
  bool get isMedium => windowSize == WindowSizeClass.medium;
  bool get isExpanded => windowSize == WindowSizeClass.expanded;

  double get horizontalPadding => switch (windowSize) {
    WindowSizeClass.compact => 16,
    WindowSizeClass.medium => 24,
    WindowSizeClass.expanded => 28,
  };

  /// Leaves room for the floating mobile bottom bar on compact screens,
  /// and standard margin on tablet/desktop where rail/sidebar navigation is used.
  double get fabBottomPadding => screenWidth < 640 ? 78 : 16;

  double get listBottomPadding => screenWidth < 640 ? 104 : 36;
}

/// Constrains page content cleanly on large displays while staying full-width on phones.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Renders two form fields side-by-side when space allows and stacks them
/// vertically on narrow phones so Arabic labels never truncate or overflow.
class ResponsiveFormRow extends StatelessWidget {
  final Widget first;
  final Widget second;
  final double breakpoint;
  final double spacing;

  const ResponsiveFormRow({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 380,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              SizedBox(height: spacing),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: spacing),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

/// Virtualized multi-column card list built on [LayoutBuilder] + [ListView.builder].
///
/// Unlike fixed-aspect-ratio grids, cards keep their natural dynamic height
/// (safe for expandable cards, Arabic wrapping, and variable sector counts)
/// while automatically adapting from 1 column (mobile) to 2 (tablet) or 3 (desktop).
class ResponsiveCardList extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final Widget? header;
  final Widget? footer;
  final double minCardWidth;
  final int maxColumns;
  final double spacing;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCardList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.header,
    this.footer,
    this.minCardWidth = 360,
    this.maxColumns = 3,
    this.spacing = 12,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalPadding;
    final effectivePadding =
        padding ?? EdgeInsets.fromLTRB(hPad, 10, hPad, 20);

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = (constraints.maxWidth - hPad * 2).clamp(0.0, double.infinity);
        final rawCols = ((available + spacing) / (minCardWidth + spacing)).floor();
        final columns = rawCols.clamp(1, maxColumns);
        final rowCount = (itemCount / columns).ceil();
        final hasHeader = header != null;
        final hasFooter = footer != null;
        final totalEntries = rowCount + (hasHeader ? 1 : 0) + (hasFooter ? 1 : 0);

        return ListView.separated(
          padding: effectivePadding,
          itemCount: totalEntries,
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (ctx, entryIndex) {
            var idx = entryIndex;
            if (hasHeader) {
              if (idx == 0) return header!;
              idx -= 1;
            }
            if (idx == rowCount && hasFooter) {
              return footer!;
            }

            if (columns == 1) {
              return itemBuilder(ctx, idx);
            }

            final start = idx * columns;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) SizedBox(width: spacing),
                  Expanded(
                    child: start + c < itemCount
                        ? itemBuilder(ctx, start + c)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

/// Adapts a shimmer placeholder to match [ResponsiveCardList] columns on large screens.
class ResponsiveShimmerGrid extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  final double minCardWidth;
  final int maxColumns;
  final Widget Function(double height) boxBuilder;

  const ResponsiveShimmerGrid({
    super.key,
    this.itemCount = 6,
    this.itemHeight = 104,
    this.minCardWidth = 360,
    this.maxColumns = 3,
    required this.boxBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return ResponsiveCardList(
      itemCount: itemCount,
      minCardWidth: minCardWidth,
      maxColumns: maxColumns,
      itemBuilder: (_, _) => boxBuilder(itemHeight),
    );
  }
}
