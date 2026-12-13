import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'clinic_theme.dart';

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
    final c = ClinicColors.of(context);
    final labels = [mentor ? 'Lobby' : 'Home', 'History', 'Profile'];
    return NavigationBar(
      backgroundColor: c.navBackground,
      surfaceTintColor: Colors.transparent,
      height: 64,
      indicatorColor: c.navIndicator,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? c.accent.withValues(alpha: 0.18)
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
                i == index ? c.navActive : c.navInactive,
                BlendMode.srcIn,
              ),
            ),
          ),
      ],
    );
  }
}
