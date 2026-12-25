import 'package:flutter/widgets.dart';

import '../../../widgets/operation_backdrop.dart';

class RangeBackdrop extends StatelessWidget {
  const RangeBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      OperationBackdrop(dim: true, child: child);
}
