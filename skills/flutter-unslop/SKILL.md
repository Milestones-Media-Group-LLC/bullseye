---
name: unslop-flutter
description: Turns vibecoded Flutter UI into a designed interface and a state model that can only represent screens a person can see. Use when a Dart or Flutter screen looks like a tutorial, a dashboard template, or a pile of flags, or when the user asks to unslop, polish, or redesign Flutter UI. Covers StatelessWidget, StatefulWidget, Riverpod, GetX, BLoC, and Provider. Uses the Bullseye MCP suite to map the repo first. Does not add a second state package.
license: CC-BY-4.0
metadata:
  adapted-from: heydamir/unslop
  author-of-original: Damir Sokolovsky
---

# Unslop Flutter

Adapted from unslop by Damir Sokolovsky (@heydamir) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Keep that credit.

Agents write the Flutter they were trained on. That corpus is the counter app, StackOverflow constraint hacks, GetX snackbars, `flutter_screenutil` Figma ports, and purple `ColorScheme.fromSeed` dashboards. Beginners ship that. Experienced apps ship a more abstract version of it. The skill exists to refuse both.

The reference pair is [examples/before](../../examples/before) and [examples/after](../../examples/after). Same route board, same `flutter_riverpod` dependency. Read them when the shape of a finished screen is unclear. Do not copy the route domain into another product.

The features, copy facts, and order of sections stay. What changes is that every screen mode is a sealed subtype, and every size, color, word, and motion is deliberate.

## Run

0. **Map first.** Two servers, one job each. The official Dart server is `dart mcp-server`. Bullseye is the other. Read [references/harness.md](references/harness.md) before calling either. Call `bullseye_map` and read that brief. Call `bullseye_query` before opening a second file. Open only paths under Read, at the listed lines. Do not paste raw analyzer or test logs.
1. **Detect the owner.** Prefer the stack line in the brief. It was read from `pubspec.yaml`. Never add Riverpod to a GetX app or GetX to a Riverpod app. Never introduce either package if the screen can be a `StatefulWidget`. If both packages are already dependencies, match the nearest screen. If that is ambiguous, ask. Do not migrate packages as part of a visual pass.
2. **Audit from the brief.** The slop list is the audit. Do not re-read [references/signs.md](references/signs.md) unless a hit needs a judgment the scanner cannot make (copy that names the wrong product, a layout that only shows up on screen, a template that is technically clean).
3. **How much.**
   - Many hits across state, layout, color, and copy: full run.
   - A few hits on a screen that already has a sealed state and a real theme: fix the hits only.
   - No hits: say so. Offer at most three small refinements. Do not restyle a good screen.
4. **Direction, then stop.** Five lines, from the product, not from a template. Show the audit, the direction, and the proposed sealed subtypes. Wait. Skip the wait only when the user already said to just do it.
   - **Product.** What it does and for whom, in one sentence.
   - **Character.** Two or three concrete words. Not clean, modern, sleek, minimal, premium.
   - **World.** The material the neutrals and the accent come from.
   - **Modes.** The mutually exclusive screens a person can see. Name them as subtypes.
   - **Signature.** One small detail only this product would have.
5. **State pass.** Implement the union and the owner from [references/state.md](references/state.md) before moving pixels. If the brief names Riverpod, GetX, BLoC, or Provider, also follow that package's `patterns.md` under `bullseye/packages/`. The view is a `StatelessWidget` with an exhaustive `switch`. Illegal combinations must not compile.
6. **Visual passes, in order.** Finish each one across the screen before the next. Spacing, color, icons, copy, type, layout, details, motion. Tokens live in `lib/theme/unslop_tokens.dart` and `lib/theme/unslop_theme.dart`. Use them. Do not invent a parallel `AppColors` static class.
7. **Check** against the list at the end of this file.

## Pass rules

### Spacing

- 4 px grid. Use `UnslopSpacing`. Replace 10, 13, 15, 18.
- Space inside a group is smaller than space between groups.
- Same list, same row height, same gap.
- Page padding 24 to 32. Cards 20 to 24. Compact rows 32 to 44 tall.
- No `flutter_screenutil`, no `SizeConfig`, no `width * 0.083`. Scale type with `MediaQuery.textScalerOf`, not with the screen width.

### Color

- Surfaces from one neutral ramp. Accent on the primary action, the selection, or one figure. Nowhere else.
- No purple seed, no hue-to-hue gradient, no glow, no colored icon disc behind every icon.
- Read colors from `Theme` / `ColorScheme`. `Colors.white` and `Colors.black` as text or page colors are a bug unless the direction says the ink is actually that.
- Dark and light both come from the ramp. Do not invert the light theme and call it dark.

### Icons

- One family, one size (20 or 24), one weight. `lucide_icons` unless the project already chose another set.
- Icon color is a text role, usually muted. Not a new hue per icon.
- Emoji is not an icon.

### Copy

- The title is the page or the period, not a greeting.
- No exclamation marks, no emoji, no hype words, no "Something went wrong", no `exception.toString()` in the UI.
- Empty and failed are written per mode, and they say what to do next.
- A button names the result. "Save shift", not "Submit" and not "OK".

### Type

- Weights 400 and 500. Hierarchy by size and color, not by w800.
- At most the sizes in the theme. Numbers that update use tabular figures.
- Do not set a global font size scale to match a Figma frame.

### Layout

- The scaffold is not decoration. Skip the app bar when the screen has nothing to put in it.
- One primary action. The rest are quiet.
- Long lists are `ListView.builder` or a sliver list. Never `shrinkWrap: true` to silence an overflow.
- Overflow is a constraint bug. Fix the constraint. Do not wrap the page in `SingleChildScrollView` unless the content is actually a short document.
- The last item clears the bottom nav and the home indicator.
- Keyboard inset is handled. The focused field stays visible.

### Details

- Touch targets at least 48.
- Status is never color alone. Pair it with a word or an icon.
- Destructive actions are not the same treatment as the primary action, and they confirm. Ordinary actions do not confirm.
- Loading a region does not blank the whole scaffold. Refresh keeps the list.
- A submitting button keeps its width.
- Disabled controls say why, or they are not shown.

### Motion

- One curve: `UnslopMotion.ease`. Press 140 ms. Mode change 360 ms.
- Animate the change of sealed subtype (`AnimatedSwitcher` or an implicit size/fade on the region). Do not bounce. Do not delay the task.
- If `MediaQuery.disableAnimationsOf(context)` is true, cut to the end state.
- Dispose every `AnimationController`, `ScrollController`, `FocusNode`, `TabController`, and `TextEditingController` you create. Create them in `initState`, never in `build`.

## Check

- [ ] One state owner, and it matches the project. No second package.
- [ ] Screen mode is a sealed type. No `isLoading` beside nullable data.
- [ ] Every `switch` on that type is exhaustive. No `default`, no `_`.
- [ ] The view is a `StatelessWidget`. Local resources, if any, sit in a thin stateful shell and are disposed.
- [ ] No purple seed, glow, gradient text, emoji icon, or greeting headline.
- [ ] No `shrinkWrap` list used as a layout fix. No `Expanded` inside a scroll view. No controller created in `build`.
- [ ] Colors come from the theme. Spacing is on the 4 px grid.
- [ ] Empty, failed, and loading each have a layout. Refresh does not clear the page.
- [ ] Text at 1.4 scale does not overflow.
- [ ] If the product name were swapped, would the screen still fit another product? If yes, the direction is still a template.
