# Seyrix Cosmic Design Language (SCDL)

**Version:** 1.0  
**Organization:** Seyrix Labs  
**Project:** Seyrix-Linux  
**Status:** Owner-approved design direction — pending team ratification  
**Date:** December 18, 2026

---

## Article 1 — Design philosophy

Seyrix shall deliver a distinctive, refined and responsive desktop experience inspired by the universe.

Its visual identity shall communicate precision, simplicity, elegance and technological sophistication without excessive decorative complexity.

The design language shall remain consistent across the desktop, compositor, shell, native applications, system utilities and authentication interfaces.

## Article 2 — Color system

The foundational palette consists of:

| Token | Color |
|---|---|
| Void | #000000 |
| Dark Matter | #101014 |
| Graphite | #242429 |
| Stardust | #85858D |
| Lunar | #E5E5EA |
| Photon | #FFFFFF |
| Cosmic Blue | #548BD4 |

Cosmic Blue is the default accent color.

The desktop shall use predominantly neutral surfaces, with accent colors reserved for interactive states, selections and meaningful information.

Application icons shall support full color.

Semantic warning, error and success colors must remain distinguishable without relying exclusively on color perception.

Light and dark appearances must receive equal design attention.

Automatic day/night appearance is the default, with manual override available.

## Article 3 — Geometry and spacing

The initial shared design tokens are:

| Element | Logical dimension |
|---|---:|
| Window corner radius | 12 px |
| Dock and floating panel radius | 16 px |
| Button and input radius | 8 px |
| Internal component radius | 6 px |
| Base spacing unit | 4 px |
| Default tiling gaps | 4 px |

Preferred spacing values are 4, 8, 12, 16, 24, 32, 48 and 64 logical pixels.

All interfaces must respect display scaling and fractional scaling.

Borders shall remain subtle. Shadows shall communicate depth without excessive visual weight.

## Article 4 — Typography

Seyrix shall use a neutral, modern sans-serif system typeface.

The initial typography scale is:

| Element | Size | Weight |
|---|---:|---|
| Display heading | 32 px | Semibold |
| Application heading | 24 px | Semibold |
| Section heading | 18 px | Medium |
| Standard text | 14 px | Regular |
| Button text | 14 px | Medium |
| Secondary text | 12 px | Regular |
| Top-bar text | 12 px | Medium |

A dedicated monospace typeface shall be used for terminal and code-oriented interfaces.

Final font selection must consider readability, licensing, language coverage and rendering quality.

## Article 5 — Desktop architecture

The desktop shall support hybrid window management, combining floating and tiled windows.

Workspaces shall be dynamically created and managed.

The default desktop shall contain:

- A full-width integrated top bar.
- A dynamic application dock.
- Intelligent dock hiding when windows overlap.
- A centered universal search launcher.
- A visual window and workspace overview.
- Top-right notifications.
- A Control Center integrated into a top-bar dropdown.

Desktop surfaces shall avoid unnecessary visual clutter.

## Article 6 — Window appearance and behavior

Native windows shall use separate title bars and application toolbars.

Window controls shall be left-aligned colored traffic lights:

- Red: Close.
- Yellow: Minimize.
- Green: Maximize or restore.

Controls must provide accessible labels and recognizable interaction feedback.

Window management shall support edge snapping, corner snapping, maximization, floating placement and tiled arrangements.

Snapping must display a placement preview before committing.

Restoring a floating window must preserve its previous geometry where practical.

Window size constraints must be respected.

## Article 7 — Materials and visual effects

Selective glass and transparency are permitted for appropriate desktop surfaces, including the dock, launcher and system panels.

Application content must remain readable.

Blur, transparency and shadows must be adaptive or disableable when required by performance or accessibility constraints.

Visual effects must never compromise input responsiveness, rendering correctness or system stability.

## Article 8 — Motion language

Animations shall communicate changes in state, position, hierarchy and interaction.

Initial animation timing targets:

| Animation | Duration |
|---|---:|
| Button feedback | 80 ms |
| Menu opening | 120 ms |
| Window opening | 180 ms |
| Window closing | 150 ms |
| Window snapping | 180 ms |
| Window minimization | 280 ms |
| Workspace transition | 220 ms |

Window minimization shall use a fluid Genie-style deformation into the corresponding dock icon.

Animations must be:

- Interruptible.
- Refresh-rate independent.
- Non-blocking.
- Consistent across components.
- Compatible with reduced-motion preferences.

The reference display refresh rate is 144 Hz, corresponding to a 6.944 ms frame interval.

Animation durations are initial tuning values, not immutable timing requirements.

## Article 9 — Iconography

Native application icons shall use full-color squircle silhouettes with consistent optical proportions.

Icons must remain recognizable at small sizes and across supported display scales.

System status and interface icons shall generally remain monochromatic, except where color communicates meaningful information.

Third-party application icons must not be forcibly redesigned.

## Article 10 — Native applications

Native applications shall share consistent:

- Navigation patterns.
- Title bars and toolbars.
- Buttons and input controls.
- Menus and dialogs.
- Keyboard shortcuts.
- Loading indicators.
- Empty states.
- Error states.
- Accessibility behavior.

Orbit is the native file manager and shall follow the shared design language.

Expensive file, network and computation operations must not block the interface.

Third-party application compatibility must not be sacrificed to enforce native visual conventions.

## Article 11 — Wallpaper and branding

The default wallpaper direction is abstract cosmic geometry.

Cosmic inspiration shall be expressed through orbital structures, astronomical geometry, restrained lighting and spatial composition.

The default visual identity shall avoid excessive decorative effects, gaming aesthetics and unnecessary science-fiction interface elements.

The system identity shall remain recognizable without depending on a specific wallpaper.

## Article 12 — Boot experience

The official boot animation is Singularity.

Its visual direction is a monochromatic ASCII-inspired black hole and accretion disk transitioning into the Seyrix identity.

The animation must respond to actual boot progress where practical.

It must never introduce artificial boot delays.

A minimal fallback must remain available on unsupported hardware.

## Article 13 — Lock screen

The lock screen shall support:

- Clock and date.
- Authentication.
- Configurable widgets.
- Notifications subject to privacy settings.

Sensitive notification content must remain hidden by default until authentication.

Lock-screen widgets must not bypass authentication or expose privileged operations.

Visual effects must not delay authentication.

## Article 14 — Sound identity

Seyrix shall be silent by default.

Optional system sounds may be enabled by the user.

Ordinary system events must not produce unexpected audio.

Accessibility-related audio feedback shall remain independently configurable.

## Article 15 — Accessibility

All native interfaces must support:

- Keyboard navigation.
- Visible focus indicators.
- Reduced motion.
- Readable contrast.
- Display scaling.
- Accessible control labels.
- Non-color-dependent status indicators.

Transparency and animation must be independently configurable.

Accessibility requirements take precedence over decorative preferences.

## Article 16 — Visual performance

All desktop components must comply with the Seyrix Engineering Constitution.

| Metric | Target |
|---|---:|
| Total idle system memory | ≤256 MiB |
| Total idle CPU utilization | ≤0.5% |
| Boot to usable desktop | ≤10 seconds |
| Idle compositor memory | ≤100 MiB |
| Idle shell memory | ≤30 MiB |
| Reference refresh rate | 144 Hz |
| Reference frame interval | 6.944 ms |

Visual effects shall not be accepted at the expense of correctness, security, accessibility or responsiveness.

Performance claims require reproducible measurements.

## Article 17 — Shared design infrastructure

Native components shall consume shared design tokens rather than independently defining colors, geometry, spacing and typography.

Reusable UI components should be preferred over duplicated implementations.

Existing UI libraries must be evaluated before committing to a custom toolkit.

The design language must remain independent of unnecessary implementation-specific restrictions.

## Article 18 — Customization

Users shall be permitted to customize supported aspects of the desktop, including:

- Light and dark appearance.
- Accent colors.
- Wallpapers.
- Window gaps.
- Dock visibility.
- Animation preferences.
- Transparency.
- System sounds.
- Lock-screen widgets.

Customization must preserve system stability and accessibility.

## Article 19 — Governance

This constitution applies to the compositor, desktop shell, native applications and future system interfaces.

Design changes must preserve consistency with the approved identity.

Substantial deviations require documented justification and approval from project leadership and affected component owners.

The design constitution does not authorize premature feature implementation or bypass existing engineering acceptance gates.

---

**Seyrix Labs**

*Inspired by the universe. Engineered for the desktop.*
