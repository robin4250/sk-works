import '../branding/company_logo_text113.dart';
import 'package:flutter/material.dart';

import '../international/language_controller.dart';

/// Adaptive keeps ordinary form content scrollable. Bounded is for opaque
/// custom bodies that manage their own ScrollView/Flex/Scaffold viewport.
/// Never guess a StatefulWidget's internal layout by its outer widget type.
enum TaskPageBodyLayout { adaptive, bounded }

/// A typed page route for editors that must track/remove their route on logout
/// or await its completed transition before disposing private controllers.
class TaskPageRoute<T> extends MaterialPageRoute<T> {
  TaskPageRoute({
    required BuildContext context,
    required WidgetBuilder builder,
    String? pageTitle,
    bool useSafeArea = true,
    CapturedThemes? themes,
    super.settings,
    super.requestFocus,
  }) : super(
         allowSnapshotting: false,
         builder: _capturePage(
           context,
           builder,
           pageTitle,
           useSafeArea,
           themes,
         ),
       );
}

WidgetBuilder _capturePage(
  BuildContext context,
  WidgetBuilder builder,
  String? title,
  bool safeArea,
  CapturedThemes? captured,
) {
  final themes = captured ?? InheritedTheme.capture(from: context, to: null);
  return (_) => themes.wrap(
    _TaskPageScope(
      title: title,
      useSafeArea: safeArea,
      child: Builder(builder: builder),
    ),
  );
}

/// A normal push route for work that needs space. Confirmation dialogs keep
/// using Flutter's showDialog. No authentication or persistence belongs here.
Future<T?> showTaskPage<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? pageTitle,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  bool? requestFocus,
  bool useSafeArea = true,
  // Compatible presentation-only arguments at migrated call sites.
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  Offset? anchorPoint,
  TraversalEdgeBehavior? traversalEdgeBehavior,
  bool fullscreenDialog = false,
  AnimationStyle? animationStyle,
}) async {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final route = MaterialPageRoute<T>(
    settings: routeSettings,
    requestFocus: requestFocus,
    allowSnapshotting: false,
    builder: (routeContext) => themes.wrap(
      _TaskPageScope(
        title: pageTitle,
        useSafeArea: useSafeArea,
        child: Builder(builder: builder),
      ),
    ),
  );
  final result = await navigator.push<T>(route);
  // Existing editors dispose controllers after awaiting this helper. A page
  // can rebuild while its reverse transition runs; keep the result pending
  // until its widgets have actually left the tree.
  await route.completed;
  return result;
}

/// Full-page counterpart for former detail/list bottom sheets. Keeps the
/// original navigator choice, builder context and typed result.
Future<T?> showTaskSheetPage<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required String pageTitle,
  TaskPageBodyLayout bodyLayout = TaskPageBodyLayout.adaptive,
  bool useRootNavigator = false,
  RouteSettings? routeSettings,
  bool? requestFocus,
  Color? backgroundColor,
  String? barrierLabel,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  Color? barrierColor,
  bool isScrollControlled = false,
  double scrollControlDisabledMaxHeightRatio = 9 / 16,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  AnimationController? transitionAnimationController,
  Offset? anchorPoint,
  AnimationStyle? sheetAnimationStyle,
}) => showTaskPage<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  routeSettings: routeSettings,
  requestFocus: requestFocus,
  pageTitle: pageTitle,
  builder: (context) =>
      TaskPageFrame(bodyLayout: bodyLayout, child: builder(context)),
);

class _TaskPageScope extends InheritedWidget {
  const _TaskPageScope({
    required this.title,
    required this.useSafeArea,
    required super.child,
  });
  final String? title;
  final bool useSafeArea;
  static _TaskPageScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TaskPageScope>();
  @override
  bool updateShouldNotify(_TaskPageScope oldWidget) =>
      oldWidget.title != title || oldWidget.useSafeArea != useSafeArea;
}

/// AlertDialog's existing fields, actions and stateful content on a full page.
/// A shared editor still used by a short dialog retains its original rendering.
class TaskPage extends AlertDialog {
  const TaskPage({
    this.bodyLayout = TaskPageBodyLayout.adaptive,
    super.key,
    super.icon,
    super.iconPadding,
    super.iconColor,
    super.title,
    super.titlePadding,
    super.titleTextStyle,
    super.content,
    super.contentPadding,
    super.contentTextStyle,
    super.actions,
    super.actionsPadding,
    super.actionsAlignment,
    super.actionsOverflowAlignment,
    super.actionsOverflowDirection,
    super.actionsOverflowButtonSpacing,
    super.buttonPadding,
    super.backgroundColor,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.semanticLabel,
    super.insetPadding,
    super.clipBehavior,
    super.shape,
    super.alignment,
    super.constraints,
    super.scrollable,
  });
  final TaskPageBodyLayout bodyLayout;

  @override
  Widget build(BuildContext context) {
    final scope = _TaskPageScope.of(context);
    if (scope == null) return super.build(context);
    return _TaskScaffold(
      title: title ?? CompanyLogoText113(scope.title ?? _fallbackTitle),
      actions: actions,
      actionsAlignment: actionsAlignment,
      body: DefaultTextStyle.merge(
        style: contentTextStyle ?? Theme.of(context).textTheme.bodyMedium,
        child: Padding(
          padding: contentPadding ?? const EdgeInsets.all(16),
          child: bodyLayout == TaskPageBodyLayout.bounded
              ? content ?? const SizedBox.shrink()
              : _viewport(content ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}

/// Gives existing custom editors a page without moving their form state,
/// validation, busy guards, privacy gates or submit callbacks.
class TaskPageFrame extends Dialog {
  const TaskPageFrame({
    this.bodyLayout = TaskPageBodyLayout.adaptive,
    super.key,
    super.backgroundColor,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.insetAnimationDuration,
    super.insetAnimationCurve,
    super.insetPadding,
    super.clipBehavior,
    super.shape,
    super.alignment,
    super.child,
    super.semanticsRole,
    super.constraints,
  });
  final TaskPageBodyLayout bodyLayout;

  @override
  Widget build(BuildContext context) {
    final scope = _TaskPageScope.of(context);
    if (scope == null) return super.build(context);
    return _TaskScaffold(
      title: CompanyLogoText113(scope.title ?? _fallbackTitle),
      body: bodyLayout == TaskPageBodyLayout.bounded
          ? child ?? const SizedBox.shrink()
          : _viewport(child ?? const SizedBox.shrink()),
    );
  }
}

String get _fallbackTitle =>
    SkoLanguageController.isEnglish ? 'Details' : '設定・詳細';

class _TaskScaffold extends StatelessWidget {
  const _TaskScaffold({
    required this.title,
    required this.body,
    this.actions,
    this.actionsAlignment,
  });
  final Widget title, body;
  final List<Widget>? actions;
  final MainAxisAlignment? actionsAlignment;
  @override
  Widget build(BuildContext context) {
    SkoLanguageController.watch(context);
    final back = SkoLanguageController.isEnglish ? 'Back' : '戻る';
    return Scaffold(
      appBar: AppBar(
        title: title,
        leading: IconButton(
          tooltip: back,
          icon: const BackButtonIcon(),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        bottom: actions?.isNotEmpty != true,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: SizedBox.expand(child: body),
          ),
        ),
      ),
      bottomNavigationBar: actions?.isNotEmpty != true
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: OverflowBar(
                    alignment: actionsAlignment ?? MainAxisAlignment.end,
                    spacing: 8,
                    overflowSpacing: 8,
                    children: actions!,
                  ),
                ),
              ),
            ),
    );
  }
}

/// Drop only the outer popup's size constraint, preserving scrollables and
/// bounded flex layouts. Form-only columns gain keyboard-safe scrolling.
Widget _viewport(Widget child) {
  if (child is SizedBox && child.child != null) {
    return SizedBox(width: double.infinity, child: _viewport(child.child!));
  }
  if (child is FractionallySizedBox && child.child != null) {
    return _viewport(child.child!);
  }
  if (child is ConstrainedBox) {
    return _viewport(child.child ?? const SizedBox.shrink());
  }
  if (child is Padding) {
    return Padding(
      padding: child.padding,
      child: _viewport(child.child ?? const SizedBox.shrink()),
    );
  }
  if (child is SafeArea) {
    return SafeArea(
      top: child.top,
      bottom: child.bottom,
      left: child.left,
      right: child.right,
      minimum: child.minimum,
      maintainBottomViewPadding: child.maintainBottomViewPadding,
      child: _viewport(child.child),
    );
  }
  if (child is ScrollView ||
      child is SingleChildScrollView ||
      child is Stack ||
      child is Scaffold ||
      child is LayoutBuilder ||
      child is Flex && child.children.any((c) => c is Flexible)) {
    return child;
  }
  return SingleChildScrollView(child: child);
}
