import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/theme/editorial_widgets.dart';
import 'package:doomless/core/theme/text_styles.dart';
import 'package:doomless/features/settings/data/preferences_repository.dart';
import 'package:doomless/features/sunset_engine/presentation/sunset_provider.dart';
import 'package:doomless/platform/android/accessibility_channel.dart';

/// Searchable modal picker letting users exempt essential apps (e.g., Phone,
/// Camera, Maps, Banking) from dimming, scroll friction, and volume capping.
Future<void> showExemptAppsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ColorTokens.surface,
    barrierColor: ColorTokens.backgroundDeep.withValues(alpha: 0.72),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (_) => const _ExemptAppsSheetBody(),
  );
}

class _ExemptAppsSheetBody extends ConsumerStatefulWidget {
  const _ExemptAppsSheetBody();

  @override
  ConsumerState<_ExemptAppsSheetBody> createState() =>
      _ExemptAppsSheetBodyState();
}

class _ExemptAppsSheetBodyState extends ConsumerState<_ExemptAppsSheetBody> {
  List<InstalledAppInfo> _apps = const [];
  Set<String> _selected = {};
  String _query = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selected = {...ref.read(preferencesRepositoryProvider).exemptPackages};
    _loadApps();
  }

  Future<void> _loadApps() async {
    final apps = await AccessibilityChannel.getLaunchableApps();
    if (mounted) {
      setState(() {
        _apps = apps;
        _isLoading = false;
      });
    }
  }

  Future<void> _togglePkg(String pkg) async {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.contains(pkg)) {
        _selected.remove(pkg);
      } else {
        _selected.add(pkg);
      }
    });
    await ref.read(preferencesRepositoryProvider).setExemptPackages(_selected);
    ref.read(preferencesRevisionProvider.notifier).bump();
    await ref.read(sunsetEngineProvider.notifier).refreshSchedule();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.trim().isEmpty
        ? _apps
        : _apps
              .where(
                (a) =>
                    a.label.toLowerCase().contains(_query.toLowerCase()) ||
                    a.packageName.toLowerCase().contains(_query.toLowerCase()),
              )
              .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 3.5,
                    decoration: BoxDecoration(
                      color: ColorTokens.textPrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Exempt Apps',
                  style: TextStyles.fraunces(
                    fontSize: 24,
                    fontWeight: FontWeight.w400,
                    color: ColorTokens.champagne,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Overlay dimming, scroll friction, and volume caps fade out smoothly inside selected apps.',
                  style: TextStyles.dmSans(
                    fontSize: 13,
                    color: ColorTokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  style: TextStyles.dmSans(
                    fontSize: 14,
                    color: ColorTokens.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search apps…',
                    hintStyle: TextStyles.dmSans(
                      fontSize: 14,
                      color: ColorTokens.textTertiary,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: ColorTokens.textTertiary,
                    ),
                    filled: true,
                    fillColor: ColorTokens.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ColorTokens.primaryAccent,
                          ),
                        )
                      : filtered.isEmpty
                      ? Center(
                          child: Text(
                            _apps.isEmpty
                                ? 'No installed apps found on this platform.'
                                : 'No matching apps.',
                            style: TextStyles.dmSans(
                              fontSize: 13,
                              color: ColorTokens.textTertiary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          controller: scrollController,
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const HairlineDivider(),
                          itemBuilder: (_, idx) {
                            final app = filtered[idx];
                            final isExempt = _selected.contains(
                              app.packageName,
                            );
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              title: Text(
                                app.label,
                                style: TextStyles.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: ColorTokens.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                app.packageName,
                                style: TextStyles.dmSans(
                                  fontSize: 11,
                                  color: ColorTokens.textTertiary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: QuietSwitch(
                                value: isExempt,
                                onChanged: (_) => _togglePkg(app.packageName),
                              ),
                              onTap: () => _togglePkg(app.packageName),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
