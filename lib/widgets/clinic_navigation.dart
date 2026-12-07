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
      backgroundColor: const Color(0xff53179c),
      surfaceTintColor: Colors.transparent,
      height: 64,
      indicatorColor: Colors.transparent,
      selectedIndex: index,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      onDestinationSelected: onSelect,
      destinations: [
        for (int i = 0; i < labels.length; i++)
          NavigationDestination(
            label: labels[i],
            tooltip: labels[i],
            icon: SizedBox(
              width: 50,
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (mentor)
                    Icon(
                      [
                        Icons.home_outlined,
                        Icons.history,
                        Icons.person_outline,
                      ][i],
                      size: 24,
                      color: i == index
                          ? const Color(0xffffde59)
                          : Colors.white,
                    )
                  else
                    SvgPicture.asset(
                      'assets/mentee_home/${labels[i].toLowerCase()}.svg',
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                        i == index ? const Color(0xffffde59) : Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                  if (i == index)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 12,
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xffffde59),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
