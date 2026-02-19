import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:j_station/screens/radio_tab.dart';
import 'package:j_station/screens/podcasts_tab.dart';
import 'package:j_station/widgets/mini_player.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() {
    return _HomePageState();
  }
}

class _HomePageState extends ConsumerState<HomePage> {
  final int _selectedIndex = 0;

  final List _tabs = const [RadioTab(), PodcastsTab()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.grey.shade600,
        title: const Text('J-Station'),
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _tabs[_selectedIndex]),
          const SafeArea(child: MiniPlayer()),
        ],
      ),
      // bottomNavigationBar: Container(

      // bottomNavigationBar: NavigationBar(
      //   selectedIndex: _selectedIndex,
      //   destinations: [
      //     NavigationDestination(icon: Icon(Icons.radio), label: 'Live Radio'),
      //     NavigationDestination(icon: Icon(Icons.podcasts), label: 'Podcasts'),
      //   ],
      //   onDestinationSelected: (index) {
      //     setState(() {
      //       _selectedIndex = index;
      //     });
      //   },
      // ),
    );
  }
}

// Widget _buildNeuItem(
//   BuildContext context, {
//   required IconData icon,
//   required String label,
//   required int index,
//   required int selectedIndex,
//   required Function(int) onTap,
// }) {
//   final isSelected = index == selectedIndex;
//   final neuColor = Colors.grey.shade600;

//   return GestureDetector(
//     onTap: () => onTap(index),
//     child: Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         NeuBox(
//           isPressed: isSelected,
//           radius: 8,
//           child: Padding(
//             padding: const EdgeInsets.all(12.0),
//             child: Icon(icon, size: 24, color: neuColor),
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           label,
//           style: TextStyle(
//             fontSize: 12,
//             fontWeight: FontWeight.w600,
//             color: neuColor,
//           ),
//         ),
//       ],
//     ),
//   );
// }
