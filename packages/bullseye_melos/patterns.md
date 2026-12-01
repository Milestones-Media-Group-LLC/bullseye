# Melos

Bullseye is a Melos workspace so Flutter, Material, Cupertino, and each state tool can change without a single package absorbing them.

A member that does not depend on `sdk: flutter` does not import `package:flutter/`. Widget code lives in a Flutter member. The graph, the scan, and the state rules stay plain Dart, so `dart test` does not need the Flutter SDK.

The binary package depends on the domain packages. It does not reimplement them. The build_runner hook in `bullseye_builder` is what adds a domain to the executable: list it in `lib/bullseye_plugins.yaml`, then `melos run build`.
