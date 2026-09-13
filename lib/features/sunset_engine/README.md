# Sunset Engine

The core orchestrator of DoomLess that translates circadian time curves into multi-sensory wind-down interventions.

## Overview
The Sunset Engine calculates real-time progression ($0.0 \to 1.0$) across an adjustable window (30–120 minutes, default 90 minutes) leading up to the user's scheduled bedtime. It supports:
- **Bedtime-Relative Sunset:** Automatically begins at $T - \text{duration}$.
- **Manual Sunset:** On-demand wind-down triggered by the user with real-time countdown.
- **30-Second Demo Mode:** High-speed preview allowing users to experience visual, interaction, audio, and haptic transitions instantly.

## Mathematical Formulation
Interventions follow a normalized sigmoid curve:
$$S_{\text{norm}}(t) = \frac{s(t) - s(0)}{s(T) - s(0)}$$
where $s(t) = \frac{1}{1 + e^{-k(t - t_0)}}$, $t_0 = T/2$, and $k = 9.0 / T$.

### Scientific References
- Czeisler, C. A., et al. (1999). Stability, precision, and near-24-hour period of the human circadian pacemaker. *Science*, 284(5423), 2177-2181.
- Gooley, J. J., et al. (2011). Exposure to room light before bedtime suppresses melatonin onset. *J Clin Endocrinol Metab*, 96(3), E463-E472.
- Cajochen, C., et al. (2005). High sensitivity of human melatonin to short wavelength light. *J Clin Endocrinol Metab*, 90(3), 1311-1316.

## Architecture
- `domain/sunset_state.dart`: Value-equal sealed states (`SunsetIdle`, `SunsetActive`, `SunsetComplete`).
- `domain/sunset_intervention_bundle.dart`: Aggregate model encapsulating visual, interaction, audio, haptic, and cognitive parameters.
- `presentation/sunset_provider.dart`: Riverpod state notifier emitting engine states and throttling IPC dispatches.
