---
name: ui-design-review
description: Full visual design pass on a UI (dashboard, app screen, web page) across 10 categories with concrete pass/fail checks, a 1-5 scorecard, and prioritized fixes. Use when the user says a UI looks busy, cluttered, squished, cramped, off, generic or unpolished, asks for a design review, design critique, visual QA or "assess the design", or wants to compare several design directions.
---

# UI design review

Judge the screen the way a senior product designer would: measure first, then opine. Every finding names the element, the rule it breaks, and the concrete fix (a value, not "improve spacing").

## Process

1. **Capture real renders.** Screenshot every state that matters (default, detail/drawer, dialog, empty, error) at desktop (~1280px) and phone (~390px), light and dark if both exist. Use headless Chrome: `"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --hide-scrollbars --window-size=1280,1400 --blink-settings=preferredColorScheme=1 --screenshot=out.png URL` (`=0` for dark). Headless Chrome on macOS won't lay out narrower than 500px, so a 390px window silently renders at 500 and crops; for phone width, load the page inside `<iframe style="width:390px;height:2400px;border:0">` in a wrapper page and screenshot that. If the UI is embedded somewhere (artifact viewer, iframe), test under that host's conditions too.
2. **Read the tokens.** Pull the spacing, type sizes, radii, colors and shadows actually in use from the CSS. Inconsistency shows up in the numbers before it shows up in the screenshot.
3. **Measure contrast** with the script below for every text/background and key UI color pair.
4. **Score each category 1-5** (5 = nothing to fix, 3 = noticeable problems, 1 = broken). Write the scorecard as a table.
5. **List findings by severity**: *Blocker* (unreadable, broken, inaccessible), *Major* (hurts scanning or trust), *Minor* (polish).
6. **Fix, re-render, re-score.** Show before/after scores. Don't stop at the critique when you can change the code.

When comparing several directions, fix the shared problems once (usually layout and spacing) and keep direction-specific fixes separate, so the comparison stays about personality.

## The 10 categories

### 1. Layout and grid
- Content sits on a clear column grid; left edges of sibling blocks line up.
- Gutters between columns are equal everywhere on the screen.
- Paired cards in a row have matching heights or are top-aligned by intent; no large dead areas inside a card because its neighbor is taller.
- Max content width is 1200-1440px on dashboards; prose at 60-75 characters.

### 2. Spacing and density ("squished" lives here)
- One spacing scale (4/8-based: 4, 8, 12, 16, 24, 32, 48, 64). Off-scale values are findings.
- **Proximity:** space between groups must be clearly larger than space within a group (aim for at least 1.5-2x). Equal gaps everywhere is the main cause of "squished".
- Desktop dashboard defaults: card padding 24-32px; gap between cards 20-24px; gap between page sections 32-48px; table rows 44-52px tall.
- Every label sits closer to its own value than to the next item.

### 3. Visual hierarchy
- One primary focal point per screen; you can name it in 2 seconds (squint test: blur the screenshot, the most important thing should still read first).
- At most 3-4 distinct text sizes per screen, and at most 2-3 weights.
- Emphasis is reserved for what needs action; if more than ~3 things are bold, colored or boxed in one view, nothing is emphasized.
- Only one filled primary button per view or per row group; repeated actions use quiet styles.

### 4. Typography
- A real type scale (ratio about 1.2-1.333). Sizes between steps are findings.
- At most 2 families plus a mono for figures. Display faces only for headings and hero figures.
- Body 14-16px, line-height 1.4-1.6; headings tighter (1.1-1.25).
- Numbers that line up use `tabular-nums`; right-aligned in tables.
- ALL CAPS only for short labels, with 0.04-0.08em tracking; never on more than one level of the hierarchy.

### 5. Color
- Roughly 60/30/10: neutral surfaces dominate, a secondary tone supports, the accent is rare.
- The accent means one thing (usually "you can act here"). Semantic colors (good/warning/critical) are separate from the brand accent and always paired with text or an icon.
- Count simultaneous hues in one view; more than 4-5 reads as noise.
- Brand color and "good/on track" color must be distinguishable.

### 6. Contrast and accessibility
- Text: 4.5:1 minimum (3:1 for 24px+ or 19px bold). UI boundaries and chart marks: 3:1 against their background.
- Never color alone for status. Visible focus state on every interactive element. Click/tap targets at least 24x24px (44px on touch).

### 7. Data visualization
- Data ink beats chrome: gridlines faint, axes minimal, no borders around plots.
- The same encoding means the same thing in every chart (e.g. hatched = pending everywhere).
- Labels name values the chart actually shows; units stated once.
- Status text on charts doesn't crowd the marks; each row in a bar list has room to breathe.

### 8. Components and consistency
- One radius scale (e.g. 4/8/16/full) applied by component type, not ad hoc.
- One elevation approach: borders *or* shadows *or* tonal surfaces as the main separator, not all three.
- Buttons, chips, badges and inputs share heights per size (e.g. 32/40px) and horizontal padding.
- The same component looks the same everywhere it appears.

### 9. Noise and decoration
- Count competing devices in one view: borders, boxes, textures, underlines, badges, icons, colors. Remove any that repeat information already shown (a "Pending" badge on every row of a "Pending" tab, a box around something already separated by space).
- Decorative texture (grain, dot grids, ruled lines) at most once per screen and well below text contrast.
- Prefer whitespace over lines to group things.

### 10. Responsiveness
- No horizontal page scroll at 390px; wide tables scroll inside their own container.
- Grids collapse to one column cleanly; nothing clips or overlaps; type stays at least 14px.

## Contrast script

```python
def lum(h):
    h = h.lstrip('#'); r, g, b = (int(h[i:i+2], 16) / 255 for i in (0, 2, 4))
    f = lambda c: c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
def ratio(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)
print(round(ratio('#66755d', '#fbfcf8'), 2))  # 4.5+ for body text
```

## Output

1. Scorecard table: category, score, one-line reason (per direction when comparing).
2. Findings by severity, each with element → rule broken → fix.
3. After fixing: before/after scores and before/after screenshots or links.
