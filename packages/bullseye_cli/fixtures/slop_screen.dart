import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class SlopScreen extends StatelessWidget {
  bool isLoading = true;
  bool hasError = false;
  final items = <String>[].obs;

  @override
  Widget build(BuildContext context) {
    final controller = TextEditingController();
    Get.put(SlopController());
    print('build');
    final width = MediaQuery.of(context).size.width;
    return FutureBuilder<List<String>>(
      future: Future.delayed(const Duration(seconds: 1), () => ['a']),
      builder: (context, snapshot) {
        try {
          return Text(snapshot.data!.first);
        } catch (_) {
          return Text('Something went wrong');
        }
      },
    );
  }
}

class SlopBody extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Welcome back',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const Text('Hello 👋'),
        const Center(child: CircularProgressIndicator()),
        ListView(shrinkWrap: true, children: const []),
        Container(color: Colors.deepPurple),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: const SizedBox(),
        ),
      ],
    );
  }
}

class SlopState extends State<SlopScreen> {
  Future<void> load() async {
    try {
      await Future.value();
    } catch (_) {}
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class SlopController extends GetxController {}
