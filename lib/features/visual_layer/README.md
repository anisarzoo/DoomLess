# Visual Layer

Manages visual interventions of the Sunset Engine:
- System-wide warm amber tint and dimming `TYPE_ACCESSIBILITY_OVERLAY` in `SunsetAccessibilityService.kt` (capped to preserve emergency legibility).
- Respects the Visual Layer toggle (`flutter.moduleVisual`) independently in real time.
