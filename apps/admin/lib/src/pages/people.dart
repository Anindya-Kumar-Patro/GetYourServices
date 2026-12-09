import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:gys_admin/src/admin_data.dart';
import 'package:gys_admin/src/common.dart';
import 'package:gys_admin/src/pages/shops.dart' show AdminShopScreen, editFields;
import 'package:gys_core/gys_core.dart';
import 'package:gys_design_system/gys_design_system.dart';
import 'package:gys_l10n/gys_l10n.dart';
import 'package:material_ui/material_ui.dart';

final FutureProviderFamily<Result<List<AdminPerson>>, (String, String)> adminPeopleProvider = FutureProvider.autoDispose
    .family<Result<List<AdminPerson>>, (String, String)>(
      (ref, key) => ref.watch(adminRepositoryProvider).people(key.$1, query: key.$2.isEmpty ? null : key.$2),
    );

/// Customers (`customers`) or owners and workers (`shop`): search, see
/// their numbers, orders and shops; fix a name with a reason.
class PeoplePage extends ConsumerStatefulWidget {
  const new({required this.kind, super.key});

  final String kind;

  @override
  ConsumerState<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends ConsumerState<PeoplePage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _rename(AdminPerson p, (String, String) key) async {
    final l = context.l10n;
    final changes = await editFields(context, l.editPersonTitle, [
      ('display_name', l.fieldPersonName, p.name ?? '', 1),
    ]);
    final name = changes?['display_name'] as String?;
    if (name == null || name.isEmpty || name == p.name || !mounted) return;
    await runAdminAction(
      context,
      (why) => ref.read(adminRepositoryProvider).updateProfile(p.userId, {'display_name': name}, why),
      after: () => ref.invalidate(adminPeopleProvider(key)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = AppColors.of(context);
    final t = AppTypography.of(context);
    final f = GysFormat(l);
    final key = (widget.kind, _query);
    return AdminPage(
      title: widget.kind == 'customers' ? l.navCustomers : l.navShopPeople,
      children: [
        AppTextField(
          label: l.adminSearchPeople,
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) => setState(() => _query = v.trim()),
        ),
        const SizedBox(height: AppSpacing.s16),
        asyncBody(
          context,
          ref.watch(adminPeopleProvider(key)),
          () => ref.invalidate(adminPeopleProvider(key)),
          (people) => people.isEmpty
              ? Text(l.adminNothingHere)
              : SettingsGroup(
                  children: [
                    for (final p in people)
                      Padding(
                        key: ValueKey(p.userId),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    [p.name ?? l.noName, ?p.phone].join(' · '),
                                    style: t.title.copyWith(color: c.ink),
                                  ),
                                ),
                                AppIconButton(
                                  icon: AppIcons.edit,
                                  tooltip: l.editPersonTitle,
                                  variant: AppIconButtonVariant.plain,
                                  onPressed: () => _rename(p, key),
                                ),
                              ],
                            ),
                            Text(
                              [
                                ?p.area,
                                l.joinedOn(f.day(p.createdAt)),
                                if (widget.kind == 'customers') l.ordersCount(p.orders),
                              ].join(' · '),
                              style: t.bodySm.copyWith(color: c.ink2),
                            ),
                            for (final s in p.shops)
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${s['shop_name']} · ${l.memberLineAdmin(s['employee_code'] as String, adminRoleLabel(l, s['role'] as String), memberStatusLabel(l, switch (s['status']) {
                                        'paused' => MemberStatus.paused,
                                        'removed' => MemberStatus.removed,
                                        _ => MemberStatus.active,
                                      }))}',
                                      style: t.bodySm.copyWith(color: c.ink),
                                    ),
                                  ),
                                  AppButton(
                                    label: l.openShop,
                                    variant: AppButtonVariant.ghost,
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AdminShopScreen(partnerId: s['partner_id'] as String),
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
      ],
    );
  }
}
