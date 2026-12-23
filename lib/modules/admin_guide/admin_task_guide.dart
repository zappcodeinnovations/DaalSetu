import 'package:daalsetu/modules/admin_catalog/controller/drawer_controller.dart' as admin;
import 'package:daalsetu/modules/dashboard/view/admin_dashboard_sections.dart' show DashPalette;
import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/utils/app_preferences.dart';
import 'package:daalsetu/widgets/app_tour_overlay.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

/// A job the admin can learn on its real screen, in the order the work is done. [id] is what the guide remembers
/// it by, [menuKey] the side menu item whose permission also decides who sees it here.
enum AdminTask {
  createOffer(
    id: 'create_offer',
    menuKey: 'create_offer',
    route: AppRoutes.adminCreateOffer,
    icon: Icons.add_business_rounded,
    title: 'How to create an offer', // l10n-ignore: shown via task.title.tr
    question: 'Do you want to learn to create an offer?',
    note: 'We will only show you what to fill where. No offer will be created by this.',
  ),
  approveDeal(
    id: 'approve_deal',
    menuKey: 'offers',
    route: '/admin/offers',
    icon: Icons.handshake_outlined,
    title: 'How to approve a deal', // l10n-ignore: shown via task.title.tr
  ),
  acceptBid(
    id: 'accept_bid',
    menuKey: 'contracts',
    route: AppRoutes.adminContracts,
    icon: Icons.gavel_outlined,
    title: "How to accept a transporter's bid", // l10n-ignore: shown via task.title.tr
  ),
  createChallan(
    id: 'create_challan',
    menuKey: 'create_challan',
    route: AppRoutes.adminCreateManualDC,
    icon: Icons.local_shipping_outlined,
    title: 'How to create a challan', // l10n-ignore: shown via task.title.tr
    question: 'Do you want to learn to create a challan?',
    note: 'We will only show you what to fill where. No challan will be created by this.',
  ),
  dispatchGoods(
    id: 'dispatch_goods',
    menuKey: 'delivery_challans',
    route: AppRoutes.adminDeliveryChallans,
    icon: Icons.task_alt_rounded,
    title: 'How to dispatch and deliver goods', // l10n-ignore: shown via task.title.tr
  );

  const AdminTask({
    required this.id,
    required this.menuKey,
    required this.route,
    required this.icon,
    required this.title,
    this.question,
    this.note,
  });

  final String id;
  final String menuKey;
  final String route;
  final IconData icon;
  final String title;

  /// Asked once on the first visit; null = the screen never asks (a list opened many times a day).
  final String? question;
  final String? note;
}

/// What the guide remembers for each user, and what it says on each screen.
class AdminTaskGuide {
  AdminTaskGuide._();

  static const _cardHidden = 'card_hidden';

  /// Goes up when something the card shows has changed.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Chosen on the card: its screen starts the tour without asking again.
  static AdminTask? requested;

  /// The jobs to go on to, one after the other, when the tour of [requested] is finished.
  static List<AdminTask> _then = const [];

  /// The jobs this role may do. A Sub Admin's permissions are the side menu's; an Admin and Super Admin may do all.
  static List<AdminTask> tasksFor(String role, admin.DrawerController? menu) {
    if (role == 'admin' || role == 'super_admin') return AdminTask.values;
    if (role != 'sub_admin' || menu == null) return const [];
    final allowed = {
      for (final section in menu.menuSections)
        for (final item in section.items)
          if (menu.canSee(item)) item.key,
    };
    return [
      for (final task in AdminTask.values)
        if (allowed.contains(task.menuKey)) task,
    ];
  }

  /// Shows the whole work, screen after screen, in the order it is done.
  static Future<void> openAll() async {
    final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
    final menu = Get.isRegistered<admin.DrawerController>() ? Get.find<admin.DrawerController>() : null;
    final tasks = tasksFor(role, menu);
    if (tasks.isNotEmpty) open(tasks.first, then: tasks.sublist(1));
  }

  /// Completes when a list that shows [loading] has loaded.
  static Future<void> loaded(RxBool loading) async {
    if (loading.value) await loading.stream.firstWhere((value) => !value, orElse: () => false);
  }

  static Future<bool> isDone(AdminTask task) => AppPreferences.getAdminGuideFlag('${task.id}_done');

  static Future<void> setDone(AdminTask task) async {
    await AppPreferences.setAdminGuideFlag('${task.id}_done');
    changes.value++;
  }

  static Future<bool> isCardHidden() => AppPreferences.getAdminGuideFlag(_cardHidden);

  static Future<void> hideCard() async {
    await AppPreferences.setAdminGuideFlag(_cardHidden);
    changes.value++;
  }

  static Future<void> showCard() async {
    await AppPreferences.setAdminGuideFlag(_cardHidden, false);
    changes.value++;
  }

  /// [replace]: in place of the screen on top, so Back from any screen of the whole work leads to the dashboard.
  static void open(AdminTask task, {List<AdminTask> then = const [], bool replace = false}) {
    requested = task;
    _then = then;
    replace ? Get.offNamed(task.route) : Get.toNamed(task.route);
  }

  /// The steps on the task's screen. [nothingToWorkOn]: there is nothing on it yet, so only what to do first.
  static List<AppTourStep> steps(AdminTask task, GlobalKey Function(String id) key, {bool nothingToWorkOn = false}) {
    switch (task) {
      case AdminTask.createOffer:
        return [
          AppTourStep(
            targetKey: key('goods'),
            titleKey: 'Which goods, and whose',
            descriptionKey:
                'First choose the category and brand of the goods. Then choose the seller whose goods they are, and their company.',
          ),
          AppTourStep(
            targetKey: key('branches'),
            titleKey: 'Who will see this offer',
            descriptionKey:
                'Only buyers of the branch you choose here will see this offer. If no branch shows even after choosing the seller, first add that seller to a branch.',
          ),
          AppTourStep(
            targetKey: key('quantity'),
            titleKey: 'How much goods, at what price',
            descriptionKey:
                'Fill in how much goods there is and its price. The app counts the bags by itself.',
          ),
          AppTourStep(
            targetKey: key('loading'),
            titleKey: 'When, and from where',
            descriptionKey:
                'Choose the loading and delivery dates, and until when this offer stays open. Then write where the goods will be loaded.',
          ),
          AppTourStep(
            targetKey: key('submit'),
            titleKey: 'Now create the offer',
            descriptionKey:
                'Check everything once, then press this button. The offer is created only when you press it.',
          ),
        ];
      case AdminTask.approveDeal:
        if (nothingToWorkOn) {
          return [
            AppTourStep(
              targetKey: key('empty'),
              titleKey: 'No offer yet',
              descriptionKey:
                  'First create an offer. It will show here, and so will the bids buyers make on it. You approve the deal from here.',
            ),
          ];
        }
        return [
          AppTourStep(
            targetKey: key('interests'),
            titleKey: 'How many buyers want it',
            descriptionKey: 'This number shows how many buyers have made a bid on this offer.',
          ),
          AppTourStep(
            targetKey: key('bids'),
            titleKey: 'See the bids and approve the deal',
            descriptionKey:
                'Press this button to see the bids. If the price and quantity are right, press "Accept" or "Approve" and choose a Sub Admin. Once the deal is approved, the contract is made.',
          ),
        ];
      case AdminTask.acceptBid:
        if (nothingToWorkOn) {
          return [
            AppTourStep(
              targetKey: key('empty'),
              titleKey: 'No contract yet',
              descriptionKey:
                  "When you approve a deal, its contract shows here. Then you accept a transporter's bid from here.",
            ),
          ];
        }
        return [
          AppTourStep(
            targetKey: key('contract'),
            titleKey: 'This is the contract',
            descriptionKey:
                'Every approved deal shows here as a contract. When a transporter makes a bid, the number of new bids shows on it.',
          ),
          // The card has this button for a Super Admin only; the others open the contract.
          AppTourStep(
            targetKey: key('bids'),
            titleKey: "Accept a transporter's bid",
            descriptionKey:
                'Press this button to see what each transporter asks. Press "Accept" on the bid that suits you. After that the challan can be made.',
          ),
          AppTourStep(
            targetKey: key('details'),
            titleKey: "Accept a transporter's bid",
            descriptionKey:
                'Open the contract from here and go to "Transporter Bids". Press "Accept" on the bid that suits you. After that the challan can be made.',
          ),
        ];
      case AdminTask.dispatchGoods:
        if (nothingToWorkOn) {
          return [
            AppTourStep(
              targetKey: key('empty'),
              titleKey: 'No challan yet',
              descriptionKey:
                  'When you create a challan, it shows here. From here you mark when the goods leave and when they reach.',
            ),
          ];
        }
        return [
          AppTourStep(
            targetKey: key('summary'),
            titleKey: 'Where the goods are',
            descriptionKey: 'See here how many challans are pending, how many are on the way and how many have reached.',
          ),
          AppTourStep(
            targetKey: key('challan'),
            titleKey: 'When the goods leave',
            descriptionKey: 'Press the challan to open it. When the vehicle leaves, press "MARK AS DISPATCHED" there.',
          ),
          AppTourStep(
            targetKey: key('challan'),
            titleKey: 'When the goods reach',
            descriptionKey:
                'When the goods have reached the buyer, open the same challan and press "MARK AS DELIVERED". The work is then complete.',
          ),
        ];
      case AdminTask.createChallan:
        return [
          AppTourStep(
            targetKey: key('bid'),
            titleKey: 'Start from the accepted bid',
            descriptionKey:
                "Press this button and choose the contract whose transporter bid is accepted. The form below fills in by itself. If nothing shows, first accept a transporter's bid.",
          ),
          AppTourStep(
            targetKey: key('parties'),
            titleKey: 'Seller and buyer',
            descriptionKey: 'Check whose goods they are and who is buying. Without a bid, choose both here yourself.',
          ),
          AppTourStep(
            targetKey: key('goods'),
            titleKey: 'Check the goods',
            descriptionKey: 'Check the offer, bags, quantity and rate. If something is wrong, correct it here.',
          ),
          AppTourStep(
            targetKey: key('transport'),
            titleKey: 'Vehicle and driver',
            descriptionKey:
                'Check the transporter, vehicle number and driver. A challan is not created without a vehicle number.',
          ),
          AppTourStep(
            targetKey: key('submit'),
            titleKey: 'Now save the challan',
            descriptionKey:
                'Check everything once, then press this button. The challan is created only when you press it.',
          ),
        ];
    }
  }

  /// The steps on the challan screen opened from a contract, whose form is another one.
  static List<AppTourStep> contractChallanSteps(GlobalKey Function(String id) key, {bool nothingToWorkOn = false}) {
    if (nothingToWorkOn) {
      return [
        AppTourStep(
          targetKey: key('contract'),
          titleKey: 'No contract is ready yet',
          descriptionKey:
              "To create a challan, first create an offer, approve the deal, then accept a transporter's bid. After that the contract will show here.",
        ),
      ];
    }
    return [
      AppTourStep(
        targetKey: key('contract'),
        titleKey: 'First choose the contract',
        descriptionKey:
            "Press here to choose a contract. Only contracts whose transporter bid is accepted show here. If the vehicle is not decided yet, first ask the transporter to decide it.",
      ),
      AppTourStep(
        targetKey: key('goods'),
        titleKey: 'Check the goods',
        descriptionKey:
            'When you choose a contract, how much goods and how many bags fill in by themselves. Check once; if something is wrong, correct it here.',
      ),
      AppTourStep(
        targetKey: key('transport'),
        titleKey: 'Vehicle and driver',
        descriptionKey:
            'The vehicle number and driver name also come by themselves. If anything is empty, fill it in here.',
      ),
      AppTourStep(
        targetKey: key('submit'),
        titleKey: 'Now create the challan',
        descriptionKey:
            'The challan is created when you press this button. When the goods leave, open that challan and press "MARK AS DISPATCHED"; when they reach, press "MARK AS DELIVERED".',
      ),
    ];
  }
}

/// What a guided screen uses: a key for each part a step points at, the "?" button, and [running], true
/// while the tour is on.
abstract interface class AdminTaskTour {
  bool get running;
  GlobalKey key(String id);
  Widget helpButton({Color? color});
}

/// Wraps a work screen with its guide: asks once on the first visit, starts at once when the task was chosen
/// on the dashboard card, and again from the "?" button. It only explains; it never fills or submits.
class AdminTaskTourHost extends StatefulWidget {
  const AdminTaskTourHost({
    super.key,
    required this.task,
    required this.whenReady,
    required this.builder,
    this.nothingToWorkOn,
    this.steps,
  });

  final AdminTask task;

  /// Completes when the page has loaded what it shows.
  final Future<void> Function() whenReady;

  /// True when the work cannot start yet; the guide then says what comes first and does not count as done.
  final bool Function()? nothingToWorkOn;

  /// In place of [AdminTaskGuide.steps], for a second screen of the same task.
  final List<AppTourStep> Function(GlobalKey Function(String id) key, {bool nothingToWorkOn})? steps;
  final Widget Function(BuildContext context, AdminTaskTour tour) builder;

  @override
  State<AdminTaskTourHost> createState() => _AdminTaskTourHostState();
}

class _AdminTaskTourHostState extends State<AdminTaskTourHost> implements AdminTaskTour {
  final Map<String, GlobalKey> _keys = {};
  bool _starting = false;

  /// The jobs that follow this one; empty when only this one was asked for.
  List<AdminTask> _then = const [];

  @override
  bool running = false;

  @override
  GlobalKey key(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  @override
  Widget helpButton({Color? color}) => IconButton(
        key: const Key('admin-task-help'),
        tooltip: 'See how to do this work'.tr,
        icon: Icon(Icons.help_outline_rounded, color: color),
        onPressed: () => _run(ask: false),
      );

  @override
  void initState() {
    super.initState();
    final chosen = AdminTaskGuide.requested == widget.task;
    if (chosen) _then = AdminTaskGuide._then;
    AdminTaskGuide.requested = null;
    AdminTaskGuide._then = const [];
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstVisit(chosen));
  }

  bool get _onTop => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _firstVisit(bool chosen) async {
    await widget.whenReady();
    // What has loaded is on the screen only after the next frame.
    await WidgetsBinding.instance.endOfFrame;
    await _pageSettled();
    if (mounted && (chosen || widget.task.question != null)) await _run(ask: !chosen);
  }

  /// The page has slid in: before that its parts are not where they will stay.
  Future<void> _pageSettled() async {
    final animation = mounted ? ModalRoute.of(context)?.animation : null;
    while (mounted && animation != null && animation.isAnimating) {
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  Future<void> _run({required bool ask}) async {
    // Another page, sheet or dialog is open: the user is busy with something else.
    if (_starting || running || !_onTop) return;
    _starting = true;
    try {
      final waiting = widget.nothingToWorkOn?.call() ?? false;
      final steps = widget.steps?.call(key, nothingToWorkOn: waiting) ??
          AdminTaskGuide.steps(widget.task, key, nothingToWorkOn: waiting);
      // The page shows an error instead of its form: there is nothing to explain.
      if (steps.every((step) => step.targetKey.currentContext == null)) return;
      if (ask) {
        // Kept apart, so the real tour is still offered once there is a contract to work on.
        final asked = '${widget.task.id}${waiting ? '_waiting' : ''}_asked';
        if (await AppPreferences.getAdminGuideFlag(asked) || !mounted || !_onTop) return;
        final yes = await AppTourController.ask(
          context: context,
          titleKey: widget.task.question!,
          subtitleKey: widget.task.note!,
          startKey: 'Yes, show me',
          skipKey: 'Not now',
          showLanguageSwitcher: true,
        );
        await AppPreferences.setAdminGuideFlag(asked);
        if (!yes) return;
      }
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => running = true);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (_then.isNotEmpty) {
        // The last step on the screen, not of the list: some depend on the role.
        final last = steps.lastIndexWhere((step) => step.targetKey.currentContext != null);
        if (last >= 0) steps[last] = steps[last].leadingTo('Next work'); // l10n-ignore: shown via leadsToKey.tr
      }
      AppTourController.start(
        context: context,
        steps: steps,
        showLanguageSwitcher: true,
        skipKey: 'Close',
        onEnd: (end) => _ended(end, steps.first.targetKey, learned: !waiting && end == TourEnd.finished),
      );
    } finally {
      _starting = false;
    }
  }

  Future<void> _ended(TourEnd end, GlobalKey first, {required bool learned}) async {
    final next = end == TourEnd.finished ? _then : const <AdminTask>[];
    _then = const [];
    if (learned) await AdminTaskGuide.setDone(widget.task);
    if (next.isNotEmpty && _onTop) {
      setState(() => running = false);
      AdminTaskGuide.open(next.first, then: next.sublist(1), replace: true);
      return;
    }
    final top = first.currentContext;
    if (end != TourEnd.interrupted && top != null && top.mounted) {
      // Back to the start of the form, where the work begins.
      await Scrollable.ensureVisible(top, duration: const Duration(milliseconds: 250));
    }
    if (mounted) setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}

/// "Learn the work" on the dashboard: the jobs this admin may do, with a tick on those learned.
class LearnTasksCard extends StatefulWidget {
  const LearnTasksCard({super.key, this.targetKey});

  /// On the card itself, so the dashboard tour points at it only while it is shown.
  final GlobalKey? targetKey;

  @override
  State<LearnTasksCard> createState() => _LearnTasksCardState();
}

class _LearnTasksCardState extends State<LearnTasksCard> {
  String _role = '';
  bool _hidden = true;
  Set<AdminTask> _done = {};
  admin.DrawerController? _menu;

  @override
  void initState() {
    super.initState();
    AdminTaskGuide.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AdminTaskGuide.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final role = (await AppPreferences.getRole() ?? '').trim().toLowerCase();
    final hidden = await AdminTaskGuide.isCardHidden();
    final done = {
      for (final task in AdminTask.values)
        if (await AdminTaskGuide.isDone(task)) task,
    };
    if (!mounted) return;
    if (role == 'sub_admin' && !hidden && _menu == null) {
      final menu = Get.isRegistered<admin.DrawerController>()
          ? Get.find<admin.DrawerController>()
          : Get.put(admin.DrawerController());
      if (menu.isStale) menu.refreshMenu();
      _menu = menu;
    }
    setState(() {
      _role = role;
      _hidden = hidden;
      _done = done;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    final menu = _menu;
    if (_role != 'sub_admin' || menu == null) return _card(context, AdminTaskGuide.tasksFor(_role, null));
    return Obx(() => _card(context, AdminTaskGuide.tasksFor(_role, menu)));
  }

  Widget _card(BuildContext context, List<AdminTask> tasks) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final p = DashPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        key: widget.targetKey,
        color: p.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.line, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Learn the work'.tr,
                      style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink),
                    ),
                  ),
                  IconButton(
                    key: const Key('learn-card-hide'),
                    tooltip: 'Hide this card'.tr,
                    icon: Icon(Icons.close_rounded, size: 20, color: p.muted),
                    onPressed: AdminTaskGuide.hideCard,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                'Press any work below. The app will show each step on that same screen.'.tr,
                style: GoogleFonts.inter(fontSize: 13, height: 1.4, color: p.muted),
              ),
            ),
            if (tasks.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: OutlinedButton.icon(
                  key: const Key('learn-all'),
                  style: OutlinedButton.styleFrom(foregroundColor: p.accent, side: BorderSide(color: p.accent)),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Show all the work, one by one'.tr),
                  onPressed: AdminTaskGuide.openAll,
                ),
              ),
            for (final task in tasks)
              ListTile(
                key: Key('learn-${task.id}'),
                visualDensity: VisualDensity.compact,
                leading: Icon(task.icon, color: p.accent),
                title: Text(
                  task.title.tr,
                  style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink),
                ),
                trailing: _done.contains(task)
                    ? Icon(Icons.check_circle_rounded, color: const Color(0xFF16A34A), semanticLabel: 'Learned'.tr)
                    : Icon(Icons.chevron_right_rounded, color: p.muted),
                onTap: () => AdminTaskGuide.open(task),
              ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}
