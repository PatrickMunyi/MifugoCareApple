# MifugoCare — Button Design Guidelines

Source: Apple [Human Interface Guidelines — Buttons](https://developer.apple.com/design/human-interface-guidelines/buttons), [Layout](https://developer.apple.com/design/human-interface-guidelines/layout) and [Color](https://developer.apple.com/design/human-interface-guidelines/color). All platform guidance below follows iOS/iPadOS.

---

## 1. Core rules

1. **44 × 44 pt minimum touch target** for every button, link, toggle and custom control. Larger targets for primary actions.
2. **Primary action lives at the bottom** of the screen, inside the thumb zone; **secondary actions and navigation live at the top**.
3. **Keep the primary action outside the scroll.** A persistent button never moves while the content above it scrolls.
4. **Never place interactive content under** the status bar, Dynamic Island or the home indicator — respect safe areas.
5. **A button must communicate its state without relying on colour alone** (size, label, icon and shape change too).

---

## 2. Placement

| Control | Placement | Behaviour |
|---|---|---|
| Primary action ("Feed now", "Save baseline", "Record restock") | Pinned bottom bar, full width, within the safe area | Fixed; content scrolls behind it |
| Secondary action ("Cancel", "Back", "Not yet") | Toolbar top-leading, or as a text link directly under the primary button | Always visible |
| Destructive action ("Delete") | Never next to the primary action; separate row or a confirmation dialog | Requires confirmation |
| Filter / settings | Toolbar top-trailing | — |

**Implementation rule:** use `safeAreaInset(edge: .bottom)` (or a `ToolbarItem(placement: .bottomBar)`) for the pinned button. Do **not** put the button as the last row of a `ScrollView`.

Use the shared `MainActionButton` + `MainActionBar` components for every primary action (complete task, feed, baseline, welfare, vaccination, restock, save supply). They render green/white when enabled, gray when disabled, stay pinned above the home indicator and move with the keyboard.

---

## 3. Behaviour

A single primary button moves through four states:

1. **Disabled** — field is incomplete. Grey fill, no action. Button still visible and in place.
2. **Enabled** — inputs are valid. Button turns **green** (`Theme.green`) with white text and a matching icon/checkmark.
3. **In progress** — tapped. Show a progress spinner and disable taps until the save completes.
4. **Done** — action succeeded. Brief confirmation (checkmark + label swap) then dismiss.

- **Enable timing:** green appears the moment the form becomes valid — e.g. the supply quantity is entered or a weight is valid — so the user sees feedback before scrolling or tapping.
- **Task completion buttons** use a verb + object label: "Feed Daisy", "Save baseline", "Save welfare record", "Confirm vaccination".
- **Reorder buttons** use "Record restock" and turn green once quantity > 0 and a cost is present.

---

## 4. Colours

| State / action | Fill | Text | Notes |
|---|---|---|---|
| Disabled | `Color.gray.opacity(0.35)` | `.white.opacity(0.7)` | Never uses green |
| Enabled / primary | `Theme.green` | `.white` | Green means "go", not "warning" |
| In progress | `Theme.green.opacity(0.6)` | `.white` | Spinner instead of static label |
| Destructive | `Theme.red` | `.white` | Confirmation dialog before acting |
| Reorder primary | `Theme.green` | `.white` | Same as any primary CTA |
| Low-stock warning | `Theme.amber` | dark text | Used on cards, never on the CTA |

- Practice-task completion and reorders both use **green for the enabled primary action** — one colour language across the app.
- Never use red for a normal "finish" action; red is reserved for destructive actions.
- Pair colour with a shape/icon change (e.g. add a checkmark) for people who cannot distinguish colours.

---

## 5. Accessibility

- Respect `Reduce Motion` and `High Contrast Mode` from `AccessibilityManager`.
- Buttons grow with `Dynamic Type`; minimum target is 44 pt regardless of font size.
- Add a clear `accessibilityLabel` and `accessibilityHint` (e.g. "Feed Daisy", "Deducts 2 kg of Dairy Meal").
- When disabled, announce why ("Disabled — enter a quantity to continue").

---

## 6. Do / Don't

**Do**

- Pin the primary action in a bottom `safeAreaInset`.
- Show green the instant the form is valid.
- Use one primary action per screen.
- Keep the button in the thumb zone on iPhone.

**Don't**

- Put the complete/confirm button as the last item in a scrollable list.
- Use grey-green ambiguity for disabled vs enabled.
- Stack two strong buttons on top of each other without a clear hierarchy.
- Use colour as the only signal that a button is now tappable.

---

## 7. Corner radii — golden scale

All rounded rectangles use `Theme.Radius` and `.continuous` (squircle) corners. The scale follows Fibonacci numbers, whose consecutive ratios approach φ (1.618):

| Token | Value | Use |
|---|---:|---|
| `xs` | 5 | progress bars, tiny indicators |
| `sm` | 8 | badges, inner chips |
| `md` | 13 | buttons, fields, small cards |
| `lg` | 21 | dashboard tiles, cards, sheets |
| `xl` | 34 | large surfaces |
| `pill` | 999 | capsules |

**Concentric nesting:** an inner surface inset by `p` inside an outer radius `R` uses `R − p`:

```swift
let inner = Theme.Radius.concentric(outer: Theme.Radius.lg, inset: Theme.Spacing.lg)
```

Never mix arbitrary radii; use the closest token. Compact buttons use `md`; **sticky main actions are pill-shaped (`Capsule`)** so they read as the single primary action. Nested icon wells use the concentric helper with a minimum of `sm`.
