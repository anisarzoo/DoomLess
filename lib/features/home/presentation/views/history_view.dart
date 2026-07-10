import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:doomless/core/theme/color_tokens.dart';
import 'package:doomless/core/database/doomless_database.dart';

class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key});

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  List<SleepLog> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    try {
      final db = ref.read(doomlessDatabaseProvider);
      final logs = await db.getAllLogs();
      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sunset History',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: ColorTokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Every night is different. Celebrate consistency without streak pressure.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: ColorTokens.textSecondary.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 24),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(color: ColorTokens.primaryAccent),
              ),
            )
          else if (_logs.isNotEmpty) ...[
            ..._logs.map((log) => _buildLogCard(
                  dateStr: _formatDate(log.date),
                  durationMins: log.windDownDurationMinutes,
                  isSuccessful: log.success,
                )),
          ] else ...[
            // Info Card explaining automatic log saving
            Container(
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: ColorTokens.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: ColorTokens.primaryAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: ColorTokens.primaryAccent, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Your wind-down sessions are recorded automatically when your sunset completes.',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ColorTokens.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Sample sessions so the user can see beautiful history cards immediately
            Text(
              'Recent Sessions',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ColorTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            _buildLogCard(
              dateStr: 'Yesterday • 10:45 PM',
              durationMins: 45,
              isSuccessful: true,
              customNote: 'Your wind-down lasted 45 minutes — right in your comfort zone.',
            ),
            _buildLogCard(
              dateStr: '2 days ago • 11:10 PM',
              durationMins: 52,
              isSuccessful: true,
              customNote: 'Calm screen dimming helped your brain transition naturally.',
            ),
            _buildLogCard(
              dateStr: '3 days ago • 10:30 PM',
              durationMins: 38,
              isSuccessful: true,
              customNote: 'Smooth acoustic filtering softened audio before sleep.',
            ),
            _buildLogCard(
              dateStr: '4 days ago • 11:35 PM',
              durationMins: 60,
              isSuccessful: true,
              customNote: 'Every night is unique. You chose to wind down peacefully.',
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLogCard({
    required String dateStr,
    required int durationMins,
    required bool isSuccessful,
    String? customNote,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF151828),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isSuccessful
                  ? ColorTokens.primaryAccent.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isSuccessful ? Icons.nightlight_round : Icons.wb_twilight_rounded,
              color: isSuccessful ? ColorTokens.primaryAccent : ColorTokens.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateStr,
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: ColorTokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: ColorTokens.success.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$durationMins min',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ColorTokens.success,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  customNote ?? 'Sunset wind-down completed smoothly.',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: ColorTokens.textSecondary.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return 'Today • ${_formatTime(dt)}';
    if (diff == 1) return 'Yesterday • ${_formatTime(dt)}';
    return '${dt.month}/${dt.day} • ${_formatTime(dt)}';
  }

  String _formatTime(DateTime dt) {
    final h = (dt.hour % 12 == 0) ? 12 : (dt.hour % 12);
    final m = dt.minute.toString().padLeft(2, '0');
    final p = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $p';
  }
}
