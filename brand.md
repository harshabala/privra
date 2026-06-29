# Privra — Brand

**Product:** Privra — AI Privacy Operating System for macOS  
**Category:** infra/data · ai/tech  
**Mood:** serious · technical · calm · premium  
**Status:** applied

---

## Palette — Meridian

A cool, considered palette with periwinkle-blue accent on deep dark slate. Calm and trustworthy — the feeling of a tool that has already thought through the problem before you opened it. References: Readout's typographic restraint, Mole's precision-dark surfaces, Arc/Dia's premium cool-blue personality.

### Seeds

| Role | Dark | Light | Hex (dark) |
|------|------|-------|------------|
| bg-base | `oklch(0.13 0.015 250)` | `oklch(0.98 0.008 250)` | `#0B0E18` |
| bg-elevated | `oklch(0.18 0.02 250)` | `oklch(1.00 0 0)` | `#141826` |
| primary | `oklch(0.76 0.16 245)` | `oklch(0.44 0.16 245)` | `#7B9AE8` |
| primary-soft | `oklch(0.86 0.11 245)` | `oklch(0.70 0.11 245)` | `#A8BCE8` |
| fg-base | `oklch(0.96 0.01 250)` | `oklch(0.18 0.02 250)` | `#EFF1F6` |

### Full token set

#### Dark mode
```
--background:          oklch(0.13 0.015 250)   #0B0E18
--foreground:          oklch(0.96 0.01 250)    #EFF1F6
--card:                oklch(0.18 0.02 250)    #141826
--card-foreground:     oklch(0.96 0.01 250)    #EFF1F6
--popover:             oklch(0.20 0.02 250)    #17202F
--popover-foreground:  oklch(0.96 0.01 250)    #EFF1F6
--primary:             oklch(0.76 0.16 245)    #7B9AE8
--primary-foreground:  oklch(0.10 0 0)         #1A1A1A
--secondary:           oklch(0.22 0.02 250)    #192035
--secondary-foreground:oklch(0.96 0.01 250)    #EFF1F6
--muted:               oklch(0.20 0.02 250)    #17202F
--muted-foreground:    oklch(0.66 0.01 250)    #959BAA
--accent:              oklch(0.24 0.03 245)    #1A2240
--accent-foreground:   oklch(0.96 0.01 250)    #EFF1F6
--destructive:         oklch(0.65 0.22 25)     #FF3B30
--destructive-foreground: oklch(0.98 0 0)      #FAFAFA
--border:              oklch(0.26 0.02 250)    #1F2740
--input:               oklch(0.18 0.02 250)    #141826
--ring:                oklch(0.76 0.16 245)    #7B9AE8
--radius:              8px
```

#### Light mode
```
--background:          oklch(0.98 0.008 250)   #F3F4FA
--foreground:          oklch(0.18 0.02 250)    #1A1E2E
--card:                oklch(1.00 0 0)         #FFFFFF
--card-foreground:     oklch(0.18 0.02 250)    #1A1E2E
--popover:             oklch(1.00 0 0)         #FFFFFF
--popover-foreground:  oklch(0.18 0.02 250)    #1A1E2E
--primary:             oklch(0.44 0.16 245)    #2B4DA0
--primary-foreground:  oklch(0.98 0 0)         #FAFAFA
--secondary:           oklch(0.94 0.006 250)   #EDEEF5
--secondary-foreground:oklch(0.18 0.02 250)    #1A1E2E
--muted:               oklch(0.95 0.006 250)   #EEEEF6
--muted-foreground:    oklch(0.48 0.012 250)   #6872A0
--accent:              oklch(0.93 0.015 245)   #E5E9F5
--accent-foreground:   oklch(0.18 0.02 250)    #1A1E2E
--destructive:         oklch(0.55 0.22 25)     #D92B20
--destructive-foreground: oklch(0.98 0 0)      #FAFAFA
--border:              oklch(0.90 0.01 250)    #E0E2EE
--input:               oklch(0.96 0.006 250)   #F0F1F8
--ring:                oklch(0.44 0.16 245)    #2B4DA0
--radius:              8px
```

### SwiftUI token map

Applied in `Privra/Assets.xcassets/Colors/` and `Privra/Design/DesignSystem.swift`:

| Swift token | Dark hex | Notes |
|-------------|----------|-------|
| `PrivraBackground` | `#0B0E18` | Dark slate base |
| `PrivraSurface` | `#141826` | Elevated card/sidebar |
| `PrivraAccent` | `#7B9AE8` | Periwinkle primary |
| `PrivraHighRisk` | `#FF3B30` | Semantic — unchanged |
| `PrivraMediumRisk` | `#FF9500` | Semantic — unchanged |
| `PrivraLowRisk` | `#30D158` | Semantic — unchanged |
| `privraText` | `#EFF1F6` | Near-white with cool tint |
| `privraSecondaryText` | `#959BAA` | Muted cool-grey |

---

## Typography

System fonts (SF Pro / SF Rounded via SwiftUI `.system()`) — no external fonts needed for a macOS app. The design system uses:

- **Headings:** SF Rounded (`.rounded` design) — warm, readable, native macOS
- **Body:** SF Pro (system default) — precise, technical
- **Mono:** SF Mono (system monospace) — for scores, addresses, code

Typography is defined in `Privra/Design/DesignSystem.swift` as `Font` extensions (`privraLargeTitle`, `privraTitle`, `privraHeadline`, `privraBody`, `privraSubbody`, `privraCaption`, `privraFootnote`).

---

## Tone & Voice

**Clear without being cold.** Privra monitors sensitive data — the copy should feel like a calm expert, not an alarm system. Report facts ("Zoom has camera access") rather than escalating ("DANGER: camera breach detected").

**Technical but accessible.** Users are macOS power users, not security researchers. Explain TCC permissions in one sentence. Show risk scores as numbers with context ("38 / 100 — high risk" not just "38").

**Confident brevity.** The UI is data-dense. Every label earns its space. No marketing copy inside the app. "Run scan" not "Start your privacy analysis journey."

---

## Gradients

Two gradients, both in `PrivraGradient` struct in `DesignSystem.swift`.

### `PrivraGradient.background`

Subtle depth — dark slate drifts diagonally toward a cooler violet-tinged dark (135°). The start and end are only 0.03 L apart, so this reads as "almost flat." Use on large empty areas (hero sections, sidebar background, window chrome) to prevent the pure-dark feeling hollow.

```
start: oklch(0.13 0.015 250)  #0B0E18  periwinkle-dark-slate
end:   oklch(0.16 0.018 265)  #0E1021  slightly cooler violet-dark
angle: 135° (top-leading → bottom-trailing)
```

### `PrivraGradient.accent`

Brand gradient — periwinkle blue fades toward blue-teal via a calm -30° hue shift. This is the identity color you reach for when a flat `PrivraAccent` button isn't enough. Use sparingly — one per screen maximum.

```
start: oklch(0.76 0.16 245)   #7B9AE8  periwinkle
end:   oklch(0.78 0.17 215)   #5AA8E1  blue-teal
angle: 135° (top-leading → bottom-trailing)
```

### `PrivraGradient.accentBorder(opacity:)`

Accent at reduced opacity fading to clear — designed for card border strokes. Default opacity 0.45. Already wired to `DashboardView`'s AI Insights card overlay.

**Anti-patterns:**
- Never put body text directly on `PrivraGradient.accent` — contrast fails at the blue-teal end
- Don't use both gradients on the same screen — pick one
- Don't animate gradients on hover — change shadow depth instead

---

## Usage

**Do:**
- Use `PrivraAccent` (#7B9AE8) for primary actions, focus rings, and active states
- Use `PrivraSurface` for all card backgrounds — not raw `PrivraBackground`
- Let the three risk colors (red/amber/green) carry meaning independently — don't use them decoratively
- Use `.privraCard()` view modifier for consistent card elevation

**Don't:**
- Mix periwinkle accent with warm amber/orange — they fight in close proximity
- Use `PrivraAccent` as a background fill — it's a foreground/emphasis color
- Apply teal (#00D4AA) anywhere — that was the previous palette, now replaced
- Use more than 2 semantic colors in the same visual cluster

---

## Cleanup

The brand preview can be deleted once you're satisfied:
```bash
rm -rf .brand-preview/
```

Or add to `.gitignore`:
```
.brand-preview/
```
