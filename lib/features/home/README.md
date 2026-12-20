# Home Feature

The main dashboard and circadian rhythm tracking hub of DoomLess.

## Components
- **`DashboardScreen` (`dashboard_screen.dart`):** Orchestrates Tonight, Rhythm, and Settings tabs, handles Accessibility guidance, manual sunset, non-destructive Pause Tonight, and 30-second demo preview.
- **`CircadianArcCard` (`widgets/circadian_arc_card.dart`):** Animated vector twilight arc with phase label and live cognitive mindfulness prompts.
- **`FloatingDock` (`widgets/floating_dock.dart`):** Frosted bottom navigation dock honoring system `SafeArea` insets and using outlined rounded icons.
- **`RhythmView` (`views/rhythm_view.dart`):** Calendar-day 7-day consistency bars, deduplicated nightly stats, expandable science card, and local journal.
