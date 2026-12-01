# BLoC

The bloc's state type is the sealed union. Events are a second sealed type, one subtype per intent. `BlocBuilder` draws the view.

Use a `Cubit` when the intents are method calls and nothing else listens to the event stream. Use a `Bloc` when those intents are worth naming, logging, or sending from more than one place. Not both for one screen.

Do:

- `create:` may add the opening event. A button callback may add. `build` may not.
- After every `await`, return if `emit.isDone`. A Cubit returns if `isClosed`. Then check the generation counter.
- Provide the bloc once, above this screen.

Do not:

- Keep `isLoading` on an `Equatable` state beside a nullable list.
- `mapEventToState` or `yield`. Register `on<Event>`.
- `add` or `emit` while building.
- A root `MultiBlocProvider` that constructs every screen's bloc.
- `context.watch` the bloc and also keep a second copy of the list.
- Another owner (`setState`, GetX, a Notifier) for the same union.
