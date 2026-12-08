import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ClinicNavigation extends StatelessWidget {
  const ClinicNavigation({
    super.key,
    required this.index,
    required this.onSelect,
    this.mentor = false,
  });
  final int index;
  final ValueChanged<int> onSelect;
  final bool mentor;

  @override
  Widget build(BuildContext context) {
    final labels = [mentor ? 'Lobby' : 'Home', 'History', 'Profile'];
    return NavigationBar(
      backgroundColor: const Color(0xfff1edf5),
      surfaceTintColor: Colors.transparent,
      height: 64,
      indicatorColor: const Color(0xffded1f0),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? const Color(0x305b3f91)
            : null,
      ),
      selectedIndex: index,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      onDestinationSelected: onSelect,
      destinations: [
        for (int i = 0; i < labels.length; i++)
          NavigationDestination(
            label: labels[i],
            tooltip: labels[i],
            icon: SvgPicture.asset(
              'assets/mentee_home/${const ["home", "history", "profile"][i]}.svg',
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                i == index ? const Color(0xff362646) : const Color(0xff655575),
                BlendMode.srcIn,
              ),
            ),
          ),
      ],
    );
  }
}
