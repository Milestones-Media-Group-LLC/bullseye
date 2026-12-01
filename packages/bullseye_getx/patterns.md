# GetX

The controller holds one field, the sealed union. Replace the whole value, then `update()`. `GetBuilder` draws the switch.

Do:

- Register once. A binding with `Get.lazyPut`, or `GetBuilder(init:)`, not both.
- `onClose` bumps the generation. Check `isClosed` after `await`.
- Keep text controllers in a small `StatefulWidget` under the `GetBuilder`.

Do not:

- `.obs` on `isLoading`, the list, and the error. That is the flag soup, with extra rebuilds.
- Mutate `state.routes.add(...)`. Assign a new subtype, then `update()`.
- `Get.put` inside `build`.
- `Get.to` from a `switch` arm to mean loading or failure. Those are modes, not routes.
- `Get.snackbar`, `Get.dialog`, or `Get.context!` as the way the screen talks.
- `permanent: true` across logout.
- `Obx` around the scaffold.
