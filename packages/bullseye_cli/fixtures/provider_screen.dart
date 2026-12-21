import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class RouteBoardModel extends ChangeNotifier {
  RouteBoardState _state = const RouteBoardLoading();

  RouteBoardState get state => _state;

  Future<void> load() async {
    _state = const RouteBoardLoading();
    notifyListeners();
  }
}

class RouteBoardLoading {
  const RouteBoardLoading();
}

class RouteBoardState {}

class RouteBoardScreen extends StatelessWidget {
  const RouteBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RouteBoardModel()..load(),
      child: Consumer<RouteBoardModel>(
        builder: (context, model, _) => Text('${model.state}'),
      ),
    );
  }
}
