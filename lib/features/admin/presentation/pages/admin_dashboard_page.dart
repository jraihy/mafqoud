import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/admin_dashboard_models.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/providers/online_member_count_provider.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/admin/application/admin_providers.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  final _searchController = TextEditingController();
  String _search = '';
  String _reportFilter = 'pending';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final profile = ref.watch(currentUserProfileProvider).value;
    final signedInEmail = ref
        .watch(supabaseUserStreamProvider)
        .value
        ?.email
        .trim()
        .toLowerCase();
    if (profile?.isPlatformAdmin != true &&
        signedInEmail != 'mahmoudeljraihy@gmail.com') {
      return Scaffold(
        body: Center(
          child: Text(
            isAr ? 'ليس لديك صلاحية لفتح لوحة الإدارة.' : 'You are not allowed to access the admin dashboard.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.danger),
          ),
        ),
      );
    }
    final canManageAdmins = profile?.isSuperUser ?? false;
    final reportsAsync = ref.watch(adminReportsProvider(_reportFilter));
    final membersAsync = ref.watch(adminMembersProvider);
    final searchAsync = ref.watch(adminMemberSearchProvider(_search));
    final registeredCountAsync = ref.watch(adminRegisteredMemberCountProvider);
    final onlineCountAsync = ref.watch(onlineMemberCountProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: t.surfaceBase,
          appBar: AppBar(
            toolbarHeight: 68,
            backgroundColor: t.brandPrimary,
            foregroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              isAr ? 'لوحة الإدارة' : 'Admin Dashboard',
              style: GoogleFonts.tajawal(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            leading: IconButton(
              tooltip: isAr ? 'رجوع' : 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(
                isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                color: Colors.white,
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: TabBar(
                indicatorColor: Colors.white,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                labelStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
                tabs: [
                  Tab(
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    text: isAr ? 'بلاغات المراجعة' : 'Reports',
                  ),
                  Tab(
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                    text: isAr ? 'الأدمنز' : 'Administrators',
                  ),
                ],
              ),
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: _AnnouncementAction(isAr: isAr),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _MemberCountCard(
                        isAr: isAr,
                        icon: Icons.groups_rounded,
                        title: isAr ? 'الأعضاء المسجلون' : 'Registered members',
                        count: registeredCountAsync.asData?.value,
                        color: t.brandPrimary,
                        loading: registeredCountAsync.isLoading,
                        hasError: registeredCountAsync.hasError,
                        onRetry: () => ref.invalidate(adminRegisteredMemberCountProvider),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MemberCountCard(
                        isAr: isAr,
                        icon: Icons.circle,
                        title: isAr ? 'المتصلون الآن' : 'Online now',
                        count: onlineCountAsync.asData?.value,
                        color: const Color(0xFF16A34A),
                        loading: onlineCountAsync.isLoading,
                        hasError: onlineCountAsync.hasError,
                        onRetry: () => ref.invalidate(onlineMemberCountProvider),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _ReportsTab(
                      isAr: isAr,
                      filter: _reportFilter,
                      onFilterChanged: (value) =>
                          setState(() => _reportFilter = value),
                      reportsAsync: reportsAsync,
                    ),
                    _AdminsTab(
                      isAr: isAr,
                      canManageAdmins: canManageAdmins,
                      searchController: _searchController,
                      search: _search,
                      onSearchChanged: (value) => setState(() => _search = value),
                      membersAsync: membersAsync,
                      searchAsync: searchAsync,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberCountCard extends StatelessWidget {
  const _MemberCountCard({
    required this.isAr,
    required this.icon,
    required this.title,
    required this.count,
    required this.color,
    required this.loading,
    required this.hasError,
    required this.onRetry,
  });

  final bool isAr;
  final IconData icon;
  final String title;
  final int? count;
  final Color color;
  final bool loading;
  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: t.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  loading ? '…' : hasError ? '--' : '${count ?? 0}',
                  style: GoogleFonts.tajawal(
                    fontSize: 20,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: hasError ? t.danger : t.textPrimary,
                  ),
                ),
              ),
              if (hasError)
                IconButton(
                  tooltip: isAr ? 'إعادة المحاولة' : 'Retry',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  onPressed: onRetry,
                  icon: Icon(Icons.refresh_rounded, color: color, size: 18),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnnouncementAction extends StatelessWidget {
  const _AnnouncementAction({required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.brandPrimary,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const CreatePostPage(
              postStatus: PostStatus.announcement,
              category: PostCategory.people,
              isAdminAnnouncement: true,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.campaign_rounded, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'نشر منشور إداري' : 'Publish an admin post',
                      style: GoogleFonts.tajawal(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'انشر تنبيهًا أو معلومة عامة دون تصنيف مفقود أو موجود'
                          : 'Share an announcement without a lost/found status',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab({
    required this.isAr,
    required this.filter,
    required this.onFilterChanged,
    required this.reportsAsync,
  });

  final bool isAr;
  final String filter;
  final ValueChanged<String> onFilterChanged;
  final AsyncValue<List<AdminReportItem>> reportsAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(adminActionsControllerProvider).isLoading;
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              _FilterChip(
                label: isAr ? 'قيد المراجعة' : 'Pending',
                selected: filter == 'pending',
                onTap: () => onFilterChanged('pending'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: isAr ? 'تمت مراجعتها' : 'Reviewed',
                selected: filter == 'reviewed',
                onTap: () => onFilterChanged('reviewed'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: isAr ? 'الكل' : 'All',
                selected: filter == 'all',
                onTap: () => onFilterChanged('all'),
              ),
            ],
          ),
        ),
        Expanded(
          child: reportsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _LoadError(
              isAr: isAr,
              onRetry: () => ref.invalidate(adminReportsProvider(filter)),
            ),
            data: (reports) {
              if (reports.isEmpty) {
                return _EmptyPanel(
                  icon: Icons.verified_outlined,
                  title: isAr ? 'لا توجد بلاغات هنا' : 'Nothing to review',
                  subtitle: isAr
                      ? 'ستظهر هنا بلاغات الأعضاء والمنشورات عند إرسالها.'
                      : 'Reports about members and posts will appear here.',
                );
              }
              return RefreshIndicator(
                onRefresh: () async =>
                    ref.invalidate(adminReportsProvider(filter)),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: reports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _ReportCard(
                    report: reports[index],
                    isAr: isAr,
                    busy: actions,
                    onAction: (action) =>
                        _handleReportAction(context, ref, reports[index], action, isAr),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _handleReportAction(
    BuildContext context,
    WidgetRef ref,
    AdminReportItem report,
    String action,
    bool isAr,
  ) async {
    final destructive = action == 'ban_user' || action == 'delete_post';
    if (destructive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(isAr ? 'تأكيد إجراء الإدارة' : 'Confirm moderation action'),
          content: Text(
            action == 'ban_user'
                ? (isAr
                    ? 'سيتم إيقاف الحساب وجدولة حذفه بعد فترة السماح.'
                    : 'This account will be suspended and scheduled for deletion after the grace period.')
                : (isAr
                    ? 'سيتم حذف المنشور المخالف نهائيًا.'
                    : 'This violating post will be permanently deleted.'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.tokens.danger,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(isAr ? 'تأكيد' : 'Confirm'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    final success = await ref
        .read(adminActionsControllerProvider.notifier)
        .moderate(
          report: report,
          action: action,
          reason: report.reason,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isAr ? 'تم تحديث البلاغ.' : 'Report updated.')
              : (isAr ? 'تعذر تنفيذ الإجراء.' : 'Couldn\'t complete the action.'),
        ),
        backgroundColor:
            success ? context.tokens.success : context.tokens.danger,
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.isAr,
    required this.busy,
    required this.onAction,
  });

  final AdminReportItem report;
  final bool isAr;
  final bool busy;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isUser = report.targetType.name == 'user';
    return Container(
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.statusWarning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isUser ? Icons.person_off_outlined : Icons.article_outlined,
                    color: t.statusWarning,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isUser
                            ? (isAr ? 'بلاغ عن عضو' : 'Member report')
                            : (isAr ? 'بلاغ عن منشور' : 'Post report'),
                        style: GoogleFonts.tajawal(
                          fontWeight: FontWeight.w900,
                          color: t.textPrimary,
                        ),
                      ),
                      Text(
                        timeAgoLabel(report.createdAt, isArabic: isAr),
                        style: TextStyle(fontSize: 11, color: t.textMuted),
                      ),
                    ],
                  ),
                ),
                if (report.status == 'pending')
                  PopupMenuButton<String>(
                    enabled: !busy,
                    onSelected: onAction,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'reviewed',
                        child: Text(isAr ? 'تمت المراجعة' : 'Mark reviewed'),
                      ),
                      PopupMenuItem(
                        value: 'dismissed',
                        child: Text(isAr ? 'رفض البلاغ' : 'Dismiss report'),
                      ),
                      if (isUser)
                        PopupMenuItem(
                          value: 'ban_user',
                          child: Text(isAr ? 'إيقاف العضو' : 'Suspend member'),
                        ),
                      if (!isUser)
                        PopupMenuItem(
                          value: 'delete_post',
                          child: Text(
                            isAr ? 'حذف المنشور المخالف' : 'Delete violating post',
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              report.targetTitle,
              style: GoogleFonts.tajawal(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: t.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              isAr ? 'سبب البلاغ: ${report.reason}' : 'Reason: ${report.reason}',
              style: TextStyle(
                fontSize: 12,
                color: t.statusWarning,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (report.details.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                report.details,
                style: TextStyle(fontSize: 12, color: t.textSecondary),
              ),
            ],
            const SizedBox(height: 7),
            Text(
              isAr
                  ? 'المبلّغ: ${report.reporterName.isEmpty ? 'عضو' : report.reporterName}'
                  : 'Reported by: ${report.reporterName.isEmpty ? 'Member' : report.reporterName}',
              style: TextStyle(fontSize: 11, color: t.textMuted),
            ),
            if (busy && report.status == 'pending')
              const LinearProgressIndicator(minHeight: 2),
          ],
        ),
      ),
    );
  }
}

class _AdminsTab extends ConsumerWidget {
  const _AdminsTab({
    required this.isAr,
    required this.canManageAdmins,
    required this.searchController,
    required this.search,
    required this.onSearchChanged,
    required this.membersAsync,
    required this.searchAsync,
  });

  final bool isAr;
  final bool canManageAdmins;
  final TextEditingController searchController;
  final String search;
  final ValueChanged<String> onSearchChanged;
  final AsyncValue<List<AdminMember>> membersAsync;
  final AsyncValue<List<AdminMember>> searchAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        if (canManageAdmins) ...[
          Text(
            isAr ? 'إضافة عضو كأدمن' : 'Add a member as admin',
            style: GoogleFonts.tajawal(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isAr
                ? 'ابحث بالبريد أو الاسم. يجب أن يكون العضو مسجلًا في التطبيق.'
                : 'Search by email or name. The member must already have an account.',
            style: TextStyle(fontSize: 12, color: t.textMuted),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: isAr ? 'البريد الإلكتروني أو الاسم' : 'Email address or name',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: t.surfaceCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: t.borderSubtle),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: t.borderSubtle),
              ),
            ),
          ),
          if (search.trim().length >= 3) ...[
            const SizedBox(height: 8),
            searchAsync.when(
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (_, _) => Text(
                isAr ? 'تعذر البحث عن الأعضاء.' : 'Could not search members.',
                style: TextStyle(color: t.danger),
              ),
              data: (members) => Column(
                children: members
                    .map(
                      (member) => _MemberTile(
                        member: member,
                        isAr: isAr,
                        canManageAdmins: true,
                        onChanged: (ctx, value, enabled) =>
                            _changeAdminStatus(ctx, ref, value, enabled),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 22),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                isAr ? 'الأدمنز الحاليون' : 'Current administrators',
                style: GoogleFonts.tajawal(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: t.textPrimary,
                ),
              ),
            ),
            IconButton(
              onPressed: () => ref.invalidate(adminMembersProvider),
              icon: Icon(Icons.refresh_rounded, color: t.brandPrimary),
            ),
          ],
        ),
        membersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Text(
            isAr ? 'تعذر تحميل قائمة الأدمنز.' : 'Could not load administrators.',
            style: TextStyle(color: t.danger),
          ),
          data: (members) => members.isEmpty
              ? Text(
                  isAr ? 'لا يوجد أدمنز إضافيون.' : 'No additional administrators.',
                  style: TextStyle(color: t.textMuted),
                )
              : Column(
                  children: members
                      .map(
                        (member) => _MemberTile(
                          member: member,
                          isAr: isAr,
                          canManageAdmins: canManageAdmins,
                          onChanged: (ctx, value, enabled) =>
                              _changeAdminStatus(ctx, ref, value, enabled),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }

  Future<void> _changeAdminStatus(
    BuildContext context,
    WidgetRef ref,
    AdminMember member,
    bool enable,
  ) async {
    final success = await ref
        .read(adminActionsControllerProvider.notifier)
        .setMemberAdmin(email: member.email, enabled: enable);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isAr
                  ? (enable ? 'تمت إضافة الأدمن.' : 'تمت إزالة الأدمن.')
                  : (enable ? 'Administrator added.' : 'Administrator removed.'))
              : (isAr ? 'تعذر تحديث الصلاحية.' : 'Could not update role.'),
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.isAr,
    required this.canManageAdmins,
    required this.onChanged,
  });

  final AdminMember member;
  final bool isAr;
  final bool canManageAdmins;
  final Future<void> Function(BuildContext, AdminMember, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isAr = this.isAr;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: t.brandPrimary.withValues(alpha: 0.12),
        backgroundImage:
            member.photoUrl == null ? null : NetworkImage(member.photoUrl!),
        child: member.photoUrl == null
            ? Icon(Icons.person_outline_rounded, color: t.brandPrimary)
            : null,
      ),
      title: Text(
        member.fullName.isEmpty ? member.email : member.fullName,
        style: GoogleFonts.tajawal(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: t.textPrimary,
        ),
      ),
      subtitle: Text(
        '${member.email} • ${member.accountStatus}',
        style: TextStyle(fontSize: 11, color: t.textMuted),
      ),
      trailing: canManageAdmins && !member.isSuperAdmin
          ? TextButton(
              onPressed: () => onChanged(context, member, !member.isAdmin),
              child: Text(
                member.isAdmin
                    ? (isAr ? 'إزالة' : 'Remove')
                    : (isAr ? 'إضافة' : 'Add'),
              ),
            )
          : member.isSuperAdmin
              ? const Icon(Icons.verified_user_rounded, color: Colors.amber)
              : null,
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: t.brandPrimary,
      backgroundColor: t.surfaceCard,
      checkmarkColor: t.brandOnPrimary,
      side: BorderSide(
        color: selected ? t.brandPrimary : t.borderSubtle,
      ),
      labelStyle: TextStyle(
        color: selected ? t.brandOnPrimary : t.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: t.brandPrimary.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.tajawal(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: t.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: t.textMuted, height: 1.5),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.isAr, required this.onRetry});

  final bool isAr;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _EmptyPanel(
      icon: Icons.cloud_off_rounded,
      title: isAr ? 'تعذر تحميل البيانات' : 'Could not load data',
      subtitle: isAr
          ? 'تحقق من اتصالك وحاول مرة أخرى.'
          : 'Check your connection and try again.',
      action: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
      ),
    );
  }
}
