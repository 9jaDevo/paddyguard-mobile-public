import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Which bottom-navigation tab is showing (0 Home, 2 Soil, 3 Help).
/// Scan (1) is not a tab: it opens the camera on top.
class ShellController extends ChangeNotifier {
  static const home = 0;
  static const scan = 1;
  static const soil = 2;
  static const help = 3;

  int _index = home;
  int get index => _index;

  void go(int index) {
    if (index == scan || index == _index) return;
    _index = index;
    notifyListeners();
  }
}

/// From any pushed screen: close everything above the main shell and
/// show one of its tabs.
void goToTab(BuildContext context, int tab) {
  context.read<ShellController>().go(tab);
  Navigator.of(context).popUntil((route) => route.isFirst);
}
