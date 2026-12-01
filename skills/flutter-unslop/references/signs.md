# Signs

Each line is a sign agents and developers actually ship, then the fix. Walk every group. Training-data tells are first because they are the default voice of generated Flutter.

## Training-data tells

These come from the counter app, tutorial dashboards, and UI kits. Delete them even when the code runs.

- `primarySwatch: Colors.deepPurple`, `seedColor: Colors.deepPurple`, or a purple-to-blue gradient → one accent from the product's world, on one element
- `MyHomePage`, `_counter`, `Your Title Here`, `lorem`, `Item 1` → the product's nouns
- "Hello, User 👋", "Welcome back", "Here's what's happening today" as the title → the page or the period
- Four identical cards, each an icon in a pastel disc, a bold number, and a vague subtitle → one primary figure, the rest quiet, and only the metrics the screen is for
- Emoji as section icons, empty-state art, or button suffixes → one icon family, or none
- `BackdropFilter` blur, glass cards, neumorphic shadows, gradient borders → a raised surface and a hairline
- `GoogleFonts.poppins`, `montserrat`, or `plusJakartaSans` chosen because it looks current → the family from the direction, usually the theme's
- `flutter_screenutil` or a `SizeConfig` that scales every dp from a 375-wide frame → constraints, the 4 px grid, and `textScaler`
- `Get.snackbar` / `Get.dialog` / `Get.bottomSheet` as the default feedback → an arm of the screen state, or a quiet inline message
- `exception.toString()`, `e.toString()`, or "Something went wrong" as the error UI → one sentence a person can act on, plus retry
- `Center(child: CircularProgressIndicator())` replacing the scaffold, including the bar → a region indicator, the bar stays
- Shimmer on a screen that is not waiting on data → nothing
- `print` / `debugPrint` left in the widget → remove
- Comments that narrate the next line → remove
- A bottom nav with Home, Search, Add, Profile, and Settings on an app that has one task → the destinations that exist

## Layout and constraints

Beginners hit these as red errors. Agents "fix" them in the way StackOverflow does, and the fix becomes the design.

- `Vertical viewport was given unbounded height` solved with `shrinkWrap: true` and `NeverScrollableScrollPhysics` → `Expanded`, a sliver, or a builder list that owns the viewport
- `SingleChildScrollView` wrapped around the whole page to hide an overflow, containing an `Expanded` → take the scroll view off, or take the flex child out
- `Spacer` or `Expanded` inside a scroll view → fixed gaps, or a sliver fill
- `ListView(children: [ ...every row... ])` for a long or remote list → `ListView.builder` or `SliverList.builder`
- Nested `ListView`s that scroll on the same axis → one scrollable
- `Container(width: MediaQuery.of(context).size.width * 0.9)` → padding on the page and `double.infinity` only when the child should take the constraint
- `MediaQuery.of(context).size` read for everything, so the keyboard rebuilds the whole tree and a foldable gets a phone layout → `LayoutBuilder` or the constraint you were given. Use `MediaQuery.sizeOf` only when the size is actually the input
- Hardcoded `375`, `812`, `height: 56` copied from a device → the grid, or a min height for a touch target
- A `Row` of text with no `Flexible` → `Expanded` or `Flexible` on the text, ellipsis only if the full string is reachable another way
- `overflow: TextOverflow.ellipsis` on content the person needs → wrap, or a second line, and test at text scale 1.4
- Last list item hidden behind a bottom nav or FAB → padding of nav height plus 24
- Keyboard covering the focused field → `resizeToAvoidBottomInset` and a scroll view that reveals the field. Do not dismiss the keyboard by stealing the button tap with a parent `GestureDetector`
- `SafeArea` around the entire app, so nothing can be edge to edge, or no `SafeArea` at all, so the title sits under the clock → pad the content that needs it, not the decoration that should bleed
- Scaffold app bar on a screen with no title and no actions → remove it

## Theme, color, type

- `Colors.black` / `Colors.white` / `Colors.grey.shade600` on text or surfaces → `colorScheme.onSurface`, `onSurfaceVariant`, the ramp
- A static `AppColors` class used instead of `Theme` → theme extensions or `ColorScheme`. A second hardcoded dark palette always goes stale
- `ThemeData.primaryColor`, `accentColor`, `backgroundColor` → `colorScheme` roles
- `useMaterial3: false` left on, or M3 theme with M2 buttons for no reason → one generation, the project's
- `FontWeight.bold` or `w800` / `w900` on titles → 400 to 500, size for hierarchy
- A different font size on every text widget → the type scale
- `withOpacity(0.5)` on body text → a secondary or muted role that already clears contrast
- Colored `BoxShadow` and wide blurs → no shadow on dark surfaces. On light, a small neutral shadow or a hairline
- `BorderRadius.circular(30)` on cards, fields, and buttons alike → radius by size: 6, 10, 16, 20
- Cards nested in cards, each with elevation → one surface step
- Dark mode implemented as `Brightness.dark` with the light colors still hardcoded → the dark ramp

## Composition

Beginners put the whole page in `build`. Experienced developers replace it with a widget that takes eight booleans. Both are the same bug.

- `build` methods that scroll → one public widget for the screen, private widgets for regions
- `Widget _buildHeader(bool compact, bool showIcon, bool loading)` → a widget, or a sealed variant if the shapes differ. A method is only for a few lines with no mode of their own
- Constructor flags `isPrimary`, `isOutlined`, `isLoading`, `dense`, `compact`, `showIcon`, `expanded` → only the combinations that exist. A loading button is `idle | submitting`, not a bool added to four styles
- `GlobalKey` used to reach into a child and call a method → an intent on the owner
- Keys omitted on a reorderable list, or `Key(index.toString())` / `ValueKey(index)` → a stable id
- `const` abandoned because a controller or a callback is created inline → create the resource outside `build`, keep the child const where it can be
- The same 40-line card copied per screen → one private widget, if the layouts are actually the same. Do not unify different layouts with flags

## State

The full shapes are in [state.md](state.md). These are the smells.

- `bool isLoading`, `bool hasError`, `String? error`, `List<T>? data` on one object → a sealed union
- `FutureBuilder` or `StreamBuilder` as the screen's mode → an owner that writes the union
- `setState` in several children, each with a piece of the screen → one owner
- `AsyncValue` wrapped around a union that already has loading and failed → one machine
- Riverpod, GetX, Provider, and Bloc in the same feature → the package this project already uses
- `Get.put` or `ref.watch` inside `build` in a way that creates or subscribes twice → watch once at the top of `build`. Register a GetX controller once
- `.obs` on each field of the screen → one `update()` after replacing the union, or one `Rx` of the whole union
- Mutating a list in place and expecting the UI to change → assign a new subtype
- A `default` or `_` arm on the screen switch → an arm per subtype
- Stale fetch applied after a newer one, or after dispose → generation counter, `mounted`, `isClosed`, or the provider dispose hook
- Screen mode stored twice, widget field and controller → one owner

## Async UX

- Refresh sets the screen back to full loading and the list vanishes → `refreshing` field, list stays
- No retry on failure, or retry only by pulling a non-scrollable → a retry intent on the failed arm
- Spinner with no end. The request can hang → the failed arm is reachable, including a timeout you already have. Do not add a new timeout framework if the app has none
- A successful save only fires a snackbar and the page still looks unsaved → the union moves, or the button returns to idle with the new value visible
- Double tap creates two records → ignore the intent while submitting
- `catch (_)` → the failed arm, or rethrow if this layer does not own the UI
- `Future.delayed` added so the loading state is visible → remove it
- Race: search results from an old query replace the new query → generation or cancel

## Forms and input

- `TextEditingController()` constructed in `build` → `initState` or a stateful shell, and `dispose`
- `controller` not disposed, `FocusNode` not disposed, `ScrollController` attached twice → dispose in the same state that created them
- Validator runs on the first keystroke (`autovalidateMode: AutovalidateMode.always` from the start) → validate on submit, then on change after the first submit
- Hint repeats the label ("Email" / "Enter your email") → label is the name, hint is an example or absent
- `TextInputType.text` for numbers, email, phone → the matching type and `textInputAction`
- Obscure-text toggle that recreates the controller and wipes the password → toggle a bool, keep the controller
- Submit button far from the field on a phone, or sitting under the keyboard → the action stays reachable
- Error text that says "Invalid" → what is wrong and how to fix it
- Losing the draft on rotation or rebuild → the text lives in a controller owned above the switch, or in the union if it must survive the screen

## Lists and collections

- `Divider()` after every row including the last, with default indent that does not line up → a hairline, or none. Insets match the text column
- `ListTile` with a different height per row in the same list → one height, one padding
- Trailing `Icons.arrow_forward_ios` on rows that are not navigation → remove
- Swipe to delete with no undo and no visible delete → undo, or an obvious control
- `Dismissible` on a row the person did not mean to dismiss, no confirm for destructive → confirm destructive, not ordinary
- Pull to refresh wrapping a column that does not scroll → the scrollable is the child
- Empty list and error list look the same → different arms
- Skeleton whose shape does not match the loaded list → match it, or do not use one
- Filter chips that do not show the active filter → the selected chip is a field on `Ready`, drawn as selected
- `GridView` of equal cards because a tutorial used a grid → use a grid only when the items are peers

## Navigation and overlays

- `Navigator.push`, `Get.to`, and `go_router` in the same feature → the one the project uses
- `Get.to` from a `switch` arm to mean "we are loading" → that is a mode, not a route
- Dialog on dialog, sheet on sheet → one overlay
- `AlertDialog` to confirm a non-destructive action → do the action
- Destructive action with no confirm → confirm, in a treatment that is not the primary button
- Back from a flow returns to a screen that no longer makes sense, or back does nothing (`PopScope` / `canPop: false` leftover) → the stack matches the task
- Bottom nav index stored apart from the route, so back desyncs the tab → one source
- Snackbar covering the only action, or a queue of snackbars → inline state for things that matter
- `showDialog` with a context that is under the navigator that is about to go away → the navigator's context

## Motion

- `Curves.bounceIn`, `elasticOut`, or a 1–2 s entrance before the person can tap → `UnslopMotion.ease`, under 400 ms, and not on the only path to the task
- `AnimationController` created in `build` or never disposed → `initState` / `dispose`, or an implicit animation
- Hero on every card, colliding tags → hero on the one element that actually flies, unique tags
- Animating width, height, or alignment of a large tree on every keystroke → animate the mode change only
- Ignoring `disableAnimations` → jump

## Accessibility, locale, input devices

- Tap target smaller than 48, especially a 16 px trailing icon with no padding → pad the hit target, not just the graphic
- `IconButton` without a tooltip on a non-obvious action → tooltip
- Status shown only by red or green → also a word
- Contrast of muted text under about 4.5:1 on its surface → the muted role from the ramp, not a lighter grey
- Strings hardcoded in the widget while the project uses l10n → the project's arb / lookup. Do not invent a second i18n system
- Dates and numbers formatted by hand in US order → `intl` or the project's formatter, with the device locale
- A `Row` that only fits English → flexible text, tested with a long string
- No mouse hover and no focus ring on web or desktop → the theme's hover and focus, do not strip `FocusNode` outlines
- Semantics buried by a decorative `Stack` → the meaningful widget is labeled, decorative icons are excluded

## Performance mistakes that become UX bugs

- `Opacity` to hide a control, which still hits tests and still paints → `Visibility` or remove it
- Huge blur or `Clip.antiAliasWithSaveLayer` on scrolling cards → a hairline
- `Image.network` with no error builder and no size, so the list jumps → a known height and an error arm or a quiet fallback
- `watch` of a large app state so one checkbox rebuilds the page → the screen notifier, not the app
- `Obx` around the scaffold so every `.obs` rebuilds the page → `GetBuilder` on the screen union
- `AutomaticKeepAliveClientMixin` on every tab, so off-screen work never stops → keep alive only when losing the scroll position is the bug
- Building a `DateTime.now()` or `Random()` into `build`, so the widget changes identity every frame → compute it in the owner

## Experienced-developer traps

These are common in production code the model has memorized. They look intentional. They are still slop.

- Pixel-perfect Figma scale (`ScreenUtilInit`, `.w`, `.sp` on every value) → breaks text scaling and produces uneven spacing. Use the grid
- A design-system button with a `type` enum, a `size` enum, a `variant` enum, and twelve optional flags → the variants that exist, as separate widgets or a small sealed type
- Validation in the widget and again in the controller, with two messages → one place, the owner, the view only displays the failed field
- Navigation side effects inside the controller and also in the button → the button sends an intent, one place performs the route change
- `Equatable` / `==` on a state that contains a new `List` every time, or a closure, so the UI always rebuilds or never does → equality by value of the data, no functions inside the union
- Index keys, so reordering animates the wrong row and text fields keep the wrong value → id keys
- `PopScope(canPop: false)` copied from a sample, back appears broken → `canPop` reflects whether the draft is clean
- `primary` used for both the main action and the destructive one → destructive is a separate role
- Settings screen that is every flag the developer needed → only choices a person makes
- Onboarding carousel in front of a task the person came to do → the task
- Splash that waits on `Future.delayed` → wait on the real load, or not at all
- Form draft kept in a bloc and a `TextEditingController`, already diverged → one source. The controller is the source while editing
- Repository interface with one implementation, while one widget still calls Firebase directly → the screen calls the owner, the owner calls the one data function. Do not add the interface if the project does not have one
- Stale cache shown as if it were fresh → a visible stale or refreshing field
- Golden tests that lock the purple dashboard in place → do not treat a golden of a sloppy screen as the spec

## Template check

After the passes, look again.

- The screen would still work if you swapped the product name → the copy, the modes, and the signature are still generic
- Every screen is `Loading | Empty | Error | Data` with the same illustration → rename and redesign the arms for this product
- The happy path is designed and the other arms are an afterthought → they are the same pass, not a follow-up
