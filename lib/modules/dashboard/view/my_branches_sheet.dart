import 'package:daalsetu/routes/app_routes.dart';
import 'package:daalsetu/services/seller_services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

/// The signed-in user's own branches (primary first), opened from the dashboard's Branches card.
class MyBranchesSheet extends StatefulWidget {
  const MyBranchesSheet({super.key, this.load});

  /// The branch list call; the live one when not given.
  final Future<Map<String, dynamic>> Function()? load;

  /// Primary branch first, then the others, from the branch list answer.
  static List<Map<String, dynamic>> rows(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map) return const [];
    return [
      if (data['primary_branch'] is Map) {...Map<String, dynamic>.from(data['primary_branch'] as Map), 'is_primary': true},
      for (final b in (data['my_branches'] is List ? data['my_branches'] as List : const []).whereType<Map>())
        Map<String, dynamic>.from(b),
    ];
  }

  @override
  State<MyBranchesSheet> createState() => _MyBranchesSheetState();
}

class _MyBranchesSheetState extends State<MyBranchesSheet> {
  late final Future<Map<String, dynamic>> _response = (widget.load ?? SellerServices.getSellerBranches)();

  static String _text(dynamic value) => '${value ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('My Branches'.tr, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Flexible(
                  child: FutureBuilder<Map<String, dynamic>>(
                    future: _response,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                      }
                      if (snapshot.hasError) {
                        return Padding(padding: const EdgeInsets.all(24), child: Text('Could not load your branches.'.tr, textAlign: TextAlign.center));
                      }
                      final rows = MyBranchesSheet.rows(snapshot.data ?? const {});
                      if (rows.isEmpty) {
                        return Padding(padding: const EdgeInsets.all(24), child: Text('No branches found'.tr, textAlign: TextAlign.center));
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final b = rows[i];
                          final place = [_text(b['city']), _text(b['state'])].where((v) => v.isNotEmpty).join(', ');
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.store_mall_directory_outlined, color: Color(0xFFF57C00)),
                            title: Text(_text(b['location_name']).isEmpty ? _text(b['branch_code']) : _text(b['location_name'])),
                            subtitle: Text([_text(b['branch_code']), place].where((v) => v.isNotEmpty).join('  |  ')),
                            trailing: b['is_primary'] == true ? Text('Primary'.tr, style: TextStyle(fontWeight: FontWeight.w700)) : null,
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Get.back();
                    Get.toNamed(AppRoutes.adminModule('branch_requests'));
                  },
                  child: Text('Branch Requests'.tr),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
